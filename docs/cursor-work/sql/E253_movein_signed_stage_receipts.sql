
-- E253 MOVE-IN M4: EVERY STAGE CHANGE OF A MOVE-IN DEAL BECOMES ONE LINE ON ITS OWN SHA-256 AND SHA-512 CHAIN, AND THE HEAD OF THAT CHAIN (AND OF THE M3 ANSWERS CHAIN)
--   IS SIGNED WITH Ed25519 AND ML-DSA-65 BY THE ENGINE AND KEPT HERE, SO THE CUSTOMER GETS A SIGNED RECEIPT OF EVERY STEP THAT THE BROWSER CHECKS ON ITS OWN DEVICE
--   (awam, rows 10 and 11, order 2 line 33, step M4; 21 Dec 2026; no new phase number; his blueprint line "M4: Har stage badalne par customer ko Ed25519 aur ML-DSA-65
--   se sign ki hui raseed"; his 04:01 word "NEXT SHURU KERO M4").
-- SIDE: AWAM ONLY. Nothing of the Resolution Hub is in this file (Hub freeze; the Hub card M5 comes after M3 and M4 on his word with its own install).
-- CHECK-FILE: docs/cursor-work/sql/CHECK_E253.sql
-- DECISION-READ: docs/claude/MOVE-IN-SYSTEM-PLAN-24NOV.md (read line by line: the customer page shows the stage, the team works the deal; M4 = the customer's signed receipt of every step, awam side only)
-- STEPS-READ: docs/claude/MOVE-IN-11-STEPS-21DEC.md (the 11 steps and step 0; the step of a state comes ONLY from movein_stage_map251).
-- SCHEMA-FIRST: read before writing: public.movein_deals (id, user_id, state movein_state, created_at), public.movein_stage_map251 (state, step, title, next_text,
--   waiting_on), public.movein_stage251(uuid), public.movein_m3_ledger252 and public.movein_m3_root252 (the M3 answers chain; its head is signed by this file too),
--   public.calendar_record_mth249, calendar_record_path249, calendar_record_incl_ok249, calendar_record_sig_shape249 (E249: RFC 9162 and the signature shape, REUSED).
-- E-SERIES-READ: E252 (the chain pattern of the customer's answers: one writer, a guard that recomputes SHA-256 AND SHA-512 when a line is written, ENABLE ALWAYS walls,
--   forced RLS with a RESTRICTIVE deny, the owner re-checked in the database, the same answer for a missing and a foreign deal, DDL guard with an install switch, the
--   selftest that makes its people in auth.users first), E251 (movein_stage_map251 and movein_stage251 are the only source of the step; movein_intake_head_store251 = the
--   head store pattern: the database recomputes size, root and SHA-512 before it keeps a head, heads only grow), E249 (calendar_record_heads249: a head kept ONLY when
--   BOTH signatures are in shape, append-only, stored only through its door; the head text and the statement nonce = first 32 hex of the root; the RFC 9162 functions
--   are REUSED, never copied), E225 (org_ledger_append225: the install line with SHA-256 AND SHA-512), E246 (pure rule first, then the wall, then the census).
--   OLD NON-E SQL READ: sql/phase37_movein_ops.sql (movein_deals, its states), sql/editor/phase38_movein_hardening.sql (movein_transition: every state change goes
--   through it; this file only WATCHES the change, it never blocks it).
-- ADVANCE-RESEARCH: [BL-AWAM-MOVEIN M4] pages read and kept in front, own words: RFC 9162 Certificate Transparency 2.0 (a signed tree head, inclusion proof of one
--   entry), C2SP tlog-checkpoint (a signed note: origin, size, root; the signer never signs a smaller tree), NIST FIPS 204 (ML-DSA-65) and RFC 8032 (Ed25519): a hybrid
--   signature is only trusted when BOTH verify. NOT APPLIED, TOLD: an outside witness of the head (vendor ban; the org heads of E225 already have own-server witnesses).
-- RULE 52: S = every stage change is a line on its own SHA-256 AND SHA-512 chain checked by the database when written; the head of the chain (size, RFC 9162 root, last
--   SHA-512) is signed by the engine with Ed25519 AND ML-DSA-65 and kept here only after the database recomputed size, root and SHA-512; a receipt carries the line, its
--   RFC 9162 inclusion proof and the signed head; the browser checks the line hashes, the proof and BOTH signatures with the Rust WASM kernel; M = not applicable;
--   L = walls ENABLE ALWAYS, forced RLS with RESTRICTIVE deny, advisory lock, the watcher never blocks a move (a failed line is a gap row, never a lost step), drift census,
--   self-audit, DDL guard, rolled-back selftest with refusals, a property sweep, a parity proof that movein_transition, movein_stage251 and the E252 doors are untouched.
-- WHAT IS NEW (additive; NO existing function body, row, constraint or policy is changed):
--   (1) movein_stage_ledger253 (the chain of stage changes) + movein_stage_gaps253 (a watcher fault, never a blocked move) + the watcher trigger on movein_deals.
--   (2) movein_heads253 (signed heads of the two Move-In customer chains: 'stage' and 'm3'), movein_head_now253, movein_head_store253.
--   (3) THE DOORS for the customer: movein_stage_lines253 (the steps of his own deal) and movein_stage_receipt253 (one line, its proof, the signed head).
--   (4) census, drift census, self-audit, DDL guard, selftest, install line.

set search_path = public, extensions, pg_temp;
select set_config('anexo.e253_install', 'on', false);

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 0. what this file needs (stops with one plain line, nothing changed)
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
do $pre$
begin
  if to_regclass('public.movein_deals') is null then raise exception 'E253: the Move-In tables of phase37 are missing; nothing was changed'; end if;
  if to_regprocedure('public.movein_transition(uuid,public.movein_state,text,text,text,uuid)') is null then
    raise exception 'E253: movein_transition of phase38 is missing; nothing was changed';
  end if;
  if to_regclass('public.movein_stage_map251') is null or to_regprocedure('public.movein_stage251(uuid)') is null then
    raise exception 'E253: E251 is missing (the 11 steps); run sql-run.sh, it runs the files in number order; nothing was changed';
  end if;
  if to_regclass('public.movein_m3_ledger252') is null or to_regprocedure('public.movein_m3_root252(bigint)') is null then
    raise exception 'E253: E252 is missing (the M3 answers chain); run sql-run.sh, it runs the files in number order; nothing was changed';
  end if;
  if to_regprocedure('public.calendar_record_mth249(text[])') is null or to_regprocedure('public.calendar_record_path249(text[],integer)') is null
     or to_regprocedure('public.calendar_record_sig_shape249(text)') is null then
    raise exception 'E253: E249 is missing (its RFC 9162 functions and the signature shape are reused here); nothing was changed';
  end if;
  if to_regprocedure('public.org_ledger_append225(text,text,jsonb)') is null then raise exception 'E253: E225 is missing (org_ledger_append225); nothing was changed'; end if;
end $pre$;

-- PARITY baseline: the bodies this file leans on, before this file
create temp table if not exists e253_parity (fn text primary key, body256 text);
insert into e253_parity (fn, body256)
select f, encode(sha256(convert_to(pg_get_functiondef(to_regprocedure(f)), 'UTF8')), 'hex')
  from unnest(array['public.movein_transition(uuid,public.movein_state,text,text,text,uuid)', 'public.movein_stage251(uuid)',
                    'public.movein_answers_set252(uuid,uuid,text,integer,date,date,text)', 'public.movein_plan_reply252(uuid,uuid,text,text)',
                    'public.movein_m3_receipt252(uuid,uuid,bigint)']) f
 where to_regprocedure(f) is not null
on conflict (fn) do nothing;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 1. THE PURE RULES (no table read)
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- the canonical text of one stage line (the browser rebuilds it: src/lib/movein-receipt.ts stageText)
create or replace function public.movein_stage_text253(_seq bigint, _deal uuid, _kind text, _step integer, _from text, _to text, _at timestamptz)
returns text language sql immutable parallel safe set search_path = public, pg_temp as $$
  select concat_ws(E'\n', 'anexo-movein-stage-v1', 'seq=' || _seq::text, 'deal=' || _deal::text, 'kind=' || _kind, 'step=' || _step::text,
                   'from=' || coalesce(_from, '-'), 'to=' || _to, 'at=' || to_char(_at at time zone 'UTC', 'YYYY-MM-DD"T"HH24:MI:SS.MS"Z"'))
$$;
-- the text the engine signs for a head (the same text in Rust: b5_core movein_head_text, and in the browser: movein-receipt.ts headText)
create or replace function public.movein_head_text253(_chain text, _size bigint, _root text, _last512 text)
returns text language sql immutable parallel safe set search_path = pg_catalog as $$
  select concat_ws(E'\n', 'anexo-movein-head-v1', _chain, _size::text, _root, _last512)
$$;
create or replace function public.movein_chain_ok253(_chain text) returns boolean
language sql immutable parallel safe set search_path = pg_catalog as $$ select coalesce(_chain in ('stage', 'm3'), false) $$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 2. THE STAGE CHAIN (SHA-256 AND SHA-512, checked by the database when written)
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create table if not exists public.movein_stage_ledger253 (
  seq         bigint primary key check (seq >= 1),
  deal_id     uuid not null,
  kind        text not null check (kind in ('opened', 'changed', 'snapshot')),
  step        integer not null check (step between 0 and 11),
  from_state  text,
  to_state    text not null check (char_length(to_state) between 2 and 40),
  at          timestamptz not null,
  prev256     text not null check (prev256 ~ '^[0-9a-f]{64}$'),
  h256        text not null check (h256 ~ '^[0-9a-f]{64}$'),
  prev512     text not null check (prev512 ~ '^[0-9a-f]{128}$'),
  h512        text not null check (h512 ~ '^[0-9a-f]{128}$')
);
create index if not exists movein_stage_ledger253_deal on public.movein_stage_ledger253 (deal_id, seq);
alter table public.movein_stage_ledger253 enable row level security;
alter table public.movein_stage_ledger253 force row level security;

create or replace function public.movein_stage_ledger_guard253() returns trigger
language plpgsql security definer set search_path = public, pg_temp as $$
declare l record; t text;
begin
  if tg_op = 'TRUNCATE' then raise exception 'E253: the Move-In stage chain is never truncated' using errcode = 'P0E53'; end if;
  if tg_op in ('UPDATE', 'DELETE') then raise exception 'E253: a stage line is never changed or removed' using errcode = 'P0E53'; end if;
  if coalesce(current_setting('anexo.e253_door', true), '') <> 'stage' then raise exception 'E253: a stage line is written only by movein_stage_append253' using errcode = 'P0E53'; end if;
  perform pg_advisory_xact_lock(hashtextextended('movein_stage_ledger253', 0));
  select e.seq, e.h256, e.h512 into l from public.movein_stage_ledger253 e order by e.seq desc limit 1;
  if new.seq is distinct from coalesce(l.seq, 0) + 1 then raise exception 'E253: stage line out of order' using errcode = 'P0E53'; end if;
  if new.prev256 is distinct from coalesce(l.h256, repeat('0', 64)) or new.prev512 is distinct from coalesce(l.h512, repeat('0', 128)) then
    raise exception 'E253: stage line does not follow the line before' using errcode = 'P0E53';
  end if;
  if new.step is distinct from (select m.step::int from public.movein_stage_map251 m where m.state::text = new.to_state) then
    raise exception 'E253: the step of a stage line must be the step of its state in movein_stage_map251' using errcode = 'P0E53';
  end if;
  t := public.movein_stage_text253(new.seq, new.deal_id, new.kind, new.step, new.from_state, new.to_state, new.at);
  if new.h256 is distinct from encode(sha256(convert_to(new.prev256 || E'\n' || t, 'UTF8')), 'hex')
     or new.h512 is distinct from encode(sha512(convert_to(new.prev512 || E'\n' || t, 'UTF8')), 'hex') then
    raise exception 'E253: stage line hash is wrong (SHA-256 or SHA-512)' using errcode = 'P0E53';
  end if;
  return new;
end $$;
drop trigger if exists movein_stage_ledger_guard253 on public.movein_stage_ledger253;
create trigger movein_stage_ledger_guard253 before insert or update or delete on public.movein_stage_ledger253 for each row execute function public.movein_stage_ledger_guard253();
drop trigger if exists movein_stage_ledger_trunc253 on public.movein_stage_ledger253;
create trigger movein_stage_ledger_trunc253 before truncate on public.movein_stage_ledger253 for each statement execute function public.movein_stage_ledger_guard253();
alter table public.movein_stage_ledger253 enable always trigger movein_stage_ledger_guard253;
alter table public.movein_stage_ledger253 enable always trigger movein_stage_ledger_trunc253;

-- THE ONE WRITER of the stage chain (inner; no role may call it from outside)
create or replace function public.movein_stage_append253(_deal uuid, _kind text, _from text, _to text)
returns bigint language plpgsql security definer set search_path = public, pg_temp as $$
declare l record; s bigint; at timestamptz := date_trunc('milliseconds', clock_timestamp()); t text; p256 text; p512 text; st integer;
begin
  select m.step::int into st from public.movein_stage_map251 m where m.state::text = _to;
  if st is null then raise exception 'E253: state % has no step in movein_stage_map251', _to using errcode = 'P0E53'; end if;
  perform pg_advisory_xact_lock(hashtextextended('movein_stage_ledger253', 0));
  select e.seq, e.h256, e.h512 into l from public.movein_stage_ledger253 e order by e.seq desc limit 1;
  s := coalesce(l.seq, 0) + 1;
  p256 := coalesce(l.h256, repeat('0', 64));
  p512 := coalesce(l.h512, repeat('0', 128));
  t := public.movein_stage_text253(s, _deal, _kind, st, _from, _to, at);
  perform set_config('anexo.e253_door', 'stage', true);
  insert into public.movein_stage_ledger253 (seq, deal_id, kind, step, from_state, to_state, at, prev256, h256, prev512, h512)
  values (s, _deal, _kind, st, _from, _to, at, p256,
          encode(sha256(convert_to(p256 || E'\n' || t, 'UTF8')), 'hex'), p512, encode(sha512(convert_to(p512 || E'\n' || t, 'UTF8')), 'hex'));
  perform set_config('anexo.e253_door', '', true);
  return s;
end $$;

-- a watcher fault is kept here (append-only); a move of the deal is NEVER blocked by the receipt chain
create table if not exists public.movein_stage_gaps253 (
  id        bigint generated always as identity primary key,
  deal_id   uuid,
  to_state  text,
  sqlstate  text,
  at        timestamptz not null default clock_timestamp()
);
alter table public.movein_stage_gaps253 enable row level security;
alter table public.movein_stage_gaps253 force row level security;

create or replace function public.movein_stage_watch253() returns trigger
language plpgsql security definer set search_path = public, pg_temp as $$
declare st text;
begin
  if coalesce(current_setting('anexo.movein_m4', true), '') = 'off' then return null; end if;
  if tg_op = 'INSERT' or new.state is distinct from old.state then
    begin
      perform public.movein_stage_append253(new.id, case when tg_op = 'INSERT' then 'opened' else 'changed' end,
                                            case when tg_op = 'INSERT' then null else old.state::text end, new.state::text);
    exception when others then
      get stacked diagnostics st = returned_sqlstate;
      begin
        insert into public.movein_stage_gaps253 (deal_id, to_state, sqlstate) values (new.id, new.state::text, st);
      exception when others then raise warning 'E253: a stage line and its gap row could not be written (%); the move itself went through', st;
      end;
    end;
  end if;
  return null;
end $$;
drop trigger if exists movein_stage_watch253 on public.movein_deals;
create trigger movein_stage_watch253 after insert or update of state on public.movein_deals for each row execute function public.movein_stage_watch253();
alter table public.movein_deals enable always trigger movein_stage_watch253;

create or replace function public.movein_stage_gaps_guard253() returns trigger
language plpgsql security definer set search_path = public, pg_temp as $$
begin
  if tg_op in ('UPDATE', 'DELETE', 'TRUNCATE') then raise exception 'E253: a gap row is evidence and is never changed or removed' using errcode = 'P0E53'; end if;
  return new;
end $$;
drop trigger if exists movein_stage_gaps_guard253 on public.movein_stage_gaps253;
create trigger movein_stage_gaps_guard253 before update or delete on public.movein_stage_gaps253 for each row execute function public.movein_stage_gaps_guard253();
drop trigger if exists movein_stage_gaps_trunc253 on public.movein_stage_gaps253;
create trigger movein_stage_gaps_trunc253 before truncate on public.movein_stage_gaps253 for each statement execute function public.movein_stage_gaps_guard253();
alter table public.movein_stage_gaps253 enable always trigger movein_stage_gaps_guard253;
alter table public.movein_stage_gaps253 enable always trigger movein_stage_gaps_trunc253;

create or replace function public.movein_stage_verify253(_upto bigint default null)
returns jsonb language plpgsql stable security definer set search_path = public, pg_temp as $$
declare r record; p256 text := repeat('0', 64); p512 text := repeat('0', 128); n bigint := 0; t text;
begin
  for r in select * from public.movein_stage_ledger253 e where _upto is null or e.seq <= _upto order by e.seq loop
    n := n + 1;
    if r.seq <> n then return jsonb_build_object('ok', false, 'error', 'gap', 'seq', r.seq); end if;
    if r.prev256 <> p256 or r.prev512 <> p512 then return jsonb_build_object('ok', false, 'error', 'link_broken', 'seq', r.seq); end if;
    t := public.movein_stage_text253(r.seq, r.deal_id, r.kind, r.step, r.from_state, r.to_state, r.at);
    if r.h256 <> encode(sha256(convert_to(p256 || E'\n' || t, 'UTF8')), 'hex') then return jsonb_build_object('ok', false, 'error', 'sha256_mismatch', 'seq', r.seq); end if;
    if r.h512 <> encode(sha512(convert_to(p512 || E'\n' || t, 'UTF8')), 'hex') then return jsonb_build_object('ok', false, 'error', 'sha512_mismatch', 'seq', r.seq); end if;
    p256 := r.h256; p512 := r.h512;
  end loop;
  return jsonb_build_object('ok', true, 'lines', n, 'last256', p256, 'last512', p512);
end $$;

create or replace function public.movein_stage_leaves253(_size bigint default null) returns text[]
language sql stable security definer set search_path = public, pg_temp as $$
  select coalesce((select array_agg(e.h256 order by e.seq) from public.movein_stage_ledger253 e where _size is null or e.seq <= _size), '{}'::text[])
$$;
create or replace function public.movein_stage_root253(_size bigint default null) returns text
language sql stable security definer set search_path = public, pg_temp as $$
  select public.calendar_record_mth249(public.movein_stage_leaves253(_size))
$$;

-- the snapshot (also the REPAIR on every run): a deal with no line, or whose newest line does not name its state now (a move that was not watched), gets ONE line of
-- its state now, kind snapshot (honest: the earlier moves were not watched; nothing is invented about them)
do $snap$
declare d record;
begin
  for d in select x.id, x.state,
                  (select e.to_state from public.movein_stage_ledger253 e where e.deal_id = x.id order by e.seq desc limit 1) as last_to
             from public.movein_deals x
            where exists (select 1 from public.movein_stage_map251 m where m.state = x.state)
            order by x.created_at, x.id loop
    if d.last_to is distinct from d.state::text then
      perform public.movein_stage_append253(d.id, 'snapshot', d.last_to, d.state::text);
    end if;
  end loop;
end $snap$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 3. THE SIGNED HEADS of the two customer chains ('stage' = this file, 'm3' = E252): append-only, heads only grow, size / root / SHA-512 recomputed, BOTH signatures
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create table if not exists public.movein_heads253 (
  chain      text not null check (public.movein_chain_ok253(chain)),
  tree_size  bigint not null check (tree_size >= 1),
  root       text not null check (root ~ '^[0-9a-f]{64}$'),
  last512    text not null check (last512 ~ '^[0-9a-f]{128}$'),
  sig        text not null check (public.calendar_record_sig_shape249(sig)),
  at         timestamptz not null default clock_timestamp(),
  primary key (chain, tree_size)
);
alter table public.movein_heads253 enable row level security;
alter table public.movein_heads253 force row level security;

create or replace function public.movein_heads_guard253() returns trigger
language plpgsql security definer set search_path = public, pg_temp as $$
begin
  if tg_op = 'TRUNCATE' then raise exception 'E253: the signed heads are never truncated' using errcode = 'P0E53'; end if;
  if tg_op in ('UPDATE', 'DELETE') then raise exception 'E253: a signed head is never changed or removed' using errcode = 'P0E53'; end if;
  if coalesce(current_setting('anexo.e253_door', true), '') <> 'head' then raise exception 'E253: a signed head is stored only through movein_head_store253' using errcode = 'P0E53'; end if;
  return new;
end $$;
drop trigger if exists movein_heads_guard253 on public.movein_heads253;
create trigger movein_heads_guard253 before insert or update or delete on public.movein_heads253 for each row execute function public.movein_heads_guard253();
drop trigger if exists movein_heads_trunc253 on public.movein_heads253;
create trigger movein_heads_trunc253 before truncate on public.movein_heads253 for each statement execute function public.movein_heads_guard253();
alter table public.movein_heads253 enable always trigger movein_heads_guard253;
alter table public.movein_heads253 enable always trigger movein_heads_trunc253;

-- the last line of a chain (size and SHA-512) and its root at that size
create or replace function public.movein_chain_top253(_chain text, _size bigint default null)
returns table (tree_size bigint, last512 text, root text) language plpgsql stable security definer set search_path = public, pg_temp as $$
begin
  if _chain = 'stage' then
    return query select e.seq, e.h512, public.movein_stage_root253(e.seq) from public.movein_stage_ledger253 e
                  where (_size is null and e.seq = (select max(x.seq) from public.movein_stage_ledger253 x)) or e.seq = _size;
  elsif _chain = 'm3' then
    return query select e.seq, e.h512, public.movein_m3_root252(e.seq) from public.movein_m3_ledger252 e
                  where (_size is null and e.seq = (select max(x.seq) from public.movein_m3_ledger252 x)) or e.seq = _size;
  end if;
end $$;

-- what the engine must sign now (and the head already kept for that size, so nothing is signed twice)
create or replace function public.movein_head_now253(_chain text)
returns jsonb language plpgsql stable security definer set search_path = public, pg_temp as $$
declare t record; h record;
begin
  if not public.movein_chain_ok253(_chain) then return jsonb_build_object('ok', false, 'error', 'chain_unknown'); end if;
  select * into t from public.movein_chain_top253(_chain, null);
  if t.tree_size is null then return jsonb_build_object('ok', true, 'chain', _chain, 'tree_size', 0); end if;
  if t.tree_size > 100000 then return jsonb_build_object('ok', false, 'error', 'too_large'); end if;
  select x.sig, x.at into h from public.movein_heads253 x where x.chain = _chain and x.tree_size = t.tree_size;
  return jsonb_build_object('ok', true, 'chain', _chain, 'tree_size', t.tree_size, 'root', t.root, 'last512', t.last512,
                            'text', public.movein_head_text253(_chain, t.tree_size, t.root, t.last512), 'sig', h.sig,
                            'signed_at', case when h.at is null then null else to_char(h.at at time zone 'UTC', 'YYYY-MM-DD"T"HH24:MI:SS"Z"') end);
end $$;

-- keep a head the engine signed (service role only): size, root and SHA-512 must be the real ones; heads only grow; BOTH signatures in shape
create or replace function public.movein_head_store253(_chain text, _size bigint, _root text, _last512 text, _sig text)
returns jsonb language plpgsql security definer set search_path = public, pg_temp as $$
declare t record; top bigint;
begin
  if not public.movein_chain_ok253(_chain) then return jsonb_build_object('ok', false, 'error', 'chain_unknown'); end if;
  if _size is null or _size < 1 then return jsonb_build_object('ok', false, 'error', 'bad_head'); end if;
  if not public.calendar_record_sig_shape249(_sig) then return jsonb_build_object('ok', false, 'error', 'bad_signature_shape'); end if;
  perform pg_advisory_xact_lock(hashtextextended('movein_heads253:' || _chain, 0));
  select * into t from public.movein_chain_top253(_chain, _size);
  if t.tree_size is null then return jsonb_build_object('ok', false, 'error', 'size_not_real'); end if;
  if _root is distinct from t.root then return jsonb_build_object('ok', false, 'error', 'root_differs'); end if;
  if _last512 is distinct from t.last512 then return jsonb_build_object('ok', false, 'error', 'sha512_differs'); end if;
  select max(h.tree_size) into top from public.movein_heads253 h where h.chain = _chain;
  if top is not null and _size < top then return jsonb_build_object('ok', false, 'error', 'head_goes_back'); end if;
  if top is not null and _size = top then return jsonb_build_object('ok', true, 'unchanged', true); end if;
  perform set_config('anexo.e253_door', 'head', true);
  insert into public.movein_heads253 (chain, tree_size, root, last512, sig) values (_chain, _size, _root, _last512, _sig);
  perform set_config('anexo.e253_door', '', true);
  return jsonb_build_object('ok', true, 'chain', _chain, 'tree_size', _size, 'root', _root);
end $$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 4. THE DOORS for the customer (service role only; the deal must be the caller's own; a foreign deal answers like a missing one)
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.movein_stage_lines253(_deal uuid, _user uuid)
returns jsonb language plpgsql stable security definer set search_path = public, pg_temp as $$
begin
  if _deal is null or _user is null or not exists (select 1 from public.movein_deals d where d.id = _deal and d.user_id = _user) then
    return jsonb_build_object('ok', false, 'error', 'not_found');
  end if;
  return jsonb_build_object('ok', true, 'lines', coalesce((
    select jsonb_agg(jsonb_build_object('seq', e.seq, 'kind', e.kind, 'step', e.step, 'title', m.title, 'from', e.from_state, 'to', e.to_state,
                                        'at', to_char(e.at at time zone 'UTC', 'YYYY-MM-DD"T"HH24:MI:SS.MS"Z"'),
                                        'text', public.movein_stage_text253(e.seq, e.deal_id, e.kind, e.step, e.from_state, e.to_state, e.at),
                                        'prev256', e.prev256, 'h256', e.h256, 'prev512', e.prev512, 'h512', e.h512) order by e.seq)
      from public.movein_stage_ledger253 e left join public.movein_stage_map251 m on m.state::text = e.to_state
     where e.deal_id = _deal), '[]'::jsonb),
    'gaps', (select count(*) from public.movein_stage_gaps253 g where g.deal_id = _deal));
end $$;

-- one stage line of the customer's own deal: the line, its RFC 9162 inclusion proof at the newest SIGNED size (so the proof and the head always agree)
create or replace function public.movein_stage_receipt253(_deal uuid, _user uuid, _seq bigint)
returns jsonb language plpgsql stable security definer set search_path = public, pg_temp as $$
declare l public.movein_stage_ledger253; h public.movein_heads253;
begin
  if _deal is null or _user is null or _seq is null or not exists (select 1 from public.movein_deals d where d.id = _deal and d.user_id = _user) then
    return jsonb_build_object('ok', false, 'error', 'not_found');
  end if;
  select * into l from public.movein_stage_ledger253 e where e.seq = _seq and e.deal_id = _deal;
  if l.seq is null then return jsonb_build_object('ok', false, 'error', 'not_found'); end if;
  select * into h from public.movein_heads253 x where x.chain = 'stage' and x.tree_size >= l.seq order by x.tree_size desc limit 1;
  if h.tree_size is null then return jsonb_build_object('ok', false, 'error', 'not_signed_yet'); end if;
  return jsonb_build_object('ok', true, 'seq', l.seq, 'leaf', l.h256, 'index', l.seq - 1, 'tree_size', h.tree_size, 'root', h.root,
    'path', to_jsonb(public.calendar_record_path249(public.movein_stage_leaves253(h.tree_size), (l.seq - 1)::int)),
    'head', jsonb_build_object('chain', 'stage', 'tree_size', h.tree_size, 'root', h.root, 'last512', h.last512,
                               'text', public.movein_head_text253('stage', h.tree_size, h.root, h.last512), 'sig', h.sig));
end $$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 5. CENSUS, DRIFT CENSUS, SELF-AUDIT (numbers only; the drift census must be EMPTY)
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.movein_m4_counts253()
returns table (item text, n bigint) language sql stable security definer set search_path = public, pg_temp as $$
  select 'stage lines', count(*) from public.movein_stage_ledger253
  union all select 'deals with stage lines', count(distinct e.deal_id) from public.movein_stage_ledger253 e
  union all select 'signed heads (stage)', count(*) from public.movein_heads253 h where h.chain = 'stage'
  union all select 'signed heads (answers)', count(*) from public.movein_heads253 h where h.chain = 'm3'
  union all select 'watcher gaps', count(*) from public.movein_stage_gaps253
$$;

create or replace function public.movein_m4_drift253()
returns table (kind text, ref text, detail text) language sql stable security definer set search_path = public, pg_temp as $$
  -- a deal whose newest stage line does not name its state now (a move that was not watched)
  select 'state_without_line', d.id::text, d.state::text from public.movein_deals d
   where exists (select 1 from public.movein_stage_map251 m where m.state = d.state)
     and coalesce((select e.to_state from public.movein_stage_ledger253 e where e.deal_id = d.id order by e.seq desc limit 1), '') <> d.state::text
  union all
  -- a kept head that no longer fits its chain
  select 'head_' || h.chain, h.tree_size::text, 'root or SHA-512 differs' from public.movein_heads253 h
   where not exists (select 1 from public.movein_chain_top253(h.chain, h.tree_size) t where t.root = h.root and t.last512 = h.last512)
  union all
  select 'stage_chain', '-', (public.movein_stage_verify253(null)) ->> 'error' where not ((public.movein_stage_verify253(null)) ->> 'ok')::boolean
$$;

create or replace function public.movein_m4_audit253()
returns table (item text, ok boolean) language sql stable security definer set search_path = public, pg_temp as $$
  select 'head text rule', public.movein_head_text253('stage', 3, repeat('a', 64), repeat('b', 128)) = E'anexo-movein-head-v1\nstage\n3\n' || repeat('a', 64) || E'\n' || repeat('b', 128)
  union all select 'chain list rule', public.movein_chain_ok253('stage') and public.movein_chain_ok253('m3') and not public.movein_chain_ok253('x') and not public.movein_chain_ok253(null)
  union all select 'walls ENABLE ALWAYS', (select count(*) = 7 from pg_trigger t where t.tgname in ('movein_stage_ledger_guard253', 'movein_stage_ledger_trunc253', 'movein_heads_guard253',
                                                 'movein_heads_trunc253', 'movein_stage_gaps_guard253', 'movein_stage_gaps_trunc253', 'movein_stage_watch253') and t.tgenabled = 'A')
  union all select 'forced row level security', (select bool_and(c.relforcerowsecurity) from pg_class c where c.oid in ('public.movein_stage_ledger253'::regclass,
                                                 'public.movein_heads253'::regclass, 'public.movein_stage_gaps253'::regclass))
  union all select 'stage chain verifies', ((public.movein_stage_verify253(null)) ->> 'ok')::boolean
  union all select 'no drift', not exists (select 1 from public.movein_m4_drift253())
$$;

-- row level security: RESTRICTIVE deny for clients, read for the service role and the owner of the doors; no client right at all
do $pol$
declare t text;
begin
  foreach t in array array['movein_stage_ledger253', 'movein_heads253', 'movein_stage_gaps253'] loop
    if not exists (select 1 from pg_policy p where p.polrelid = ('public.' || t)::regclass and p.polname = t || '_deny_client') then
      execute format('create policy %I on public.%I as restrictive for all to anon, authenticated using (false) with check (false)', t || '_deny_client', t);
    end if;
    if not exists (select 1 from pg_policy p where p.polrelid = ('public.' || t)::regclass and p.polname = t || '_service_read') then
      execute format('create policy %I on public.%I for select to service_role using (true)', t || '_service_read', t);
    end if;
    if not exists (select 1 from pg_policy p where p.polrelid = ('public.' || t)::regclass and p.polname = t || '_owner_all') then
      execute format('create policy %I on public.%I for all to %I using (true) with check (true)', t || '_owner_all', t, current_user);
    end if;
    execute format('revoke all on public.%I from public, anon, authenticated', t);
    if exists (select 1 from pg_roles where rolname = 'service_role') then
      execute format('revoke insert, update, delete, truncate, references, trigger on public.%I from service_role', t);
      execute format('grant select on public.%I to service_role', t);
    end if;
  end loop;
end $pol$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 6. RIGHTS: no client role runs any E253 function; the doors and readers are for the service role; the inner writers for nobody
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
do $grants$
declare r record;
begin
  for r in select p.oid::regprocedure as f, p.proname from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname like 'movein\_%253' loop
    execute format('revoke all on function %s from public, anon, authenticated', r.f);
    if exists (select 1 from pg_roles where rolname = 'service_role') then
      if r.proname in ('movein_stage_append253', 'movein_stage_watch253', 'movein_stage_ledger_guard253', 'movein_heads_guard253', 'movein_stage_gaps_guard253', 'movein_m4_guard253_ddl') then
        execute format('revoke all on function %s from service_role', r.f);
      else
        execute format('grant execute on function %s to service_role', r.f);
      end if;
    end if;
  end loop;
end $grants$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 7. THE DDL GUARD: the walls, the watcher and the rules stay (install switch anexo.e253_install opens it only for this file)
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.movein_m4_guard253_ddl()
returns event_trigger language plpgsql security definer set search_path = pg_catalog, public as $$
declare r record;
begin
  if current_setting('anexo.e253_install', true) = 'on' then return; end if;
  if tg_event = 'sql_drop' then
    for r in select * from pg_event_trigger_dropped_objects() loop
      if r.object_identity ~ '(movein_stage_ledger253|movein_heads253|movein_stage_gaps253|movein_stage_watch253|movein_stage_ledger_guard253|movein_heads_guard253|movein_head_store253|movein_stage_text253|movein_head_text253)' then
        raise exception 'E253 guard: % may not be dropped (the customers'' signed receipts are held by it); disable the event trigger movein_m4_guard253 on purpose first', r.object_identity;
      end if;
    end loop;
    return;
  end if;
  if to_regclass('public.movein_stage_ledger253') is not null and (
       (select count(*) from pg_trigger t where t.tgrelid = 'public.movein_stage_ledger253'::regclass and t.tgname in ('movein_stage_ledger_guard253', 'movein_stage_ledger_trunc253') and t.tgenabled = 'A') <> 2
    or not (select c.relforcerowsecurity from pg_class c where c.oid = 'public.movein_stage_ledger253'::regclass)) then
    raise exception 'E253 guard: the stage chain walls must stay ENABLE ALWAYS with row level security forced';
  end if;
  if to_regclass('public.movein_heads253') is not null and
     (select count(*) from pg_trigger t where t.tgrelid = 'public.movein_heads253'::regclass and t.tgname in ('movein_heads_guard253', 'movein_heads_trunc253') and t.tgenabled = 'A') <> 2 then
    raise exception 'E253 guard: the walls on the signed heads must stay ENABLE ALWAYS';
  end if;
  if to_regclass('public.movein_stage_ledger253') is not null
     and not exists (select 1 from pg_trigger t where t.tgrelid = 'public.movein_deals'::regclass and t.tgname = 'movein_stage_watch253' and t.tgenabled = 'A') then
    raise exception 'E253 guard: the watcher of the deal steps must stay ENABLE ALWAYS (a step without its line has no receipt)';
  end if;
  if to_regprocedure('public.movein_head_text253(text,bigint,text,text)') is not null
     and public.movein_head_text253('stage', 3, 'r', 'l') <> E'anexo-movein-head-v1\nstage\n3\nr\nl' then
    raise exception 'E253 guard: the head text may not change (every signed head would stop checking); a new text is a new E-file';
  end if;
end $$;
revoke all on function public.movein_m4_guard253_ddl() from public, anon, authenticated;

do $evt$
begin
  if not exists (select 1 from pg_event_trigger where evtname = 'movein_m4_guard253') then
    begin
      create event trigger movein_m4_guard253 on ddl_command_end when tag in ('ALTER TABLE', 'CREATE TRIGGER', 'CREATE FUNCTION', 'ALTER POLICY', 'DROP POLICY')
        execute function public.movein_m4_guard253_ddl();
    exception when insufficient_privilege then raise notice 'E253: the event trigger movein_m4_guard253 needs the database owner; the rest of the file stands';
    end;
  end if;
  if not exists (select 1 from pg_event_trigger where evtname = 'movein_m4_guard253_drop') then
    begin
      create event trigger movein_m4_guard253_drop on sql_drop execute function public.movein_m4_guard253_ddl();
    exception when insufficient_privilege then raise notice 'E253: the event trigger movein_m4_guard253_drop needs the database owner; the rest of the file stands';
    end;
  end if;
  if exists (select 1 from pg_event_trigger where evtname = 'movein_m4_guard253' and evtenabled = 'D') then execute 'alter event trigger movein_m4_guard253 enable'; end if;
  if exists (select 1 from pg_event_trigger where evtname = 'movein_m4_guard253_drop' and evtenabled = 'D') then execute 'alter event trigger movein_m4_guard253_drop enable'; end if;
end $evt$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 8. SELFTEST: pure rules, property sweep, the watcher end to end, the heads with refusals, the walls, the receipt, parity; all rolled back (P0E5Y)
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function pg_temp.e253_ok(_c boolean, _what text) returns void language plpgsql as $$
begin if _c is not true then raise exception 'E253 selftest failed: %', _what; end if; end $$;
create or replace function pg_temp.e253_refused(_sql text, _state text) returns boolean language plpgsql as $$
declare st text;
begin
  execute _sql;
  return false;
exception when others then
  get stacked diagnostics st = returned_sqlstate;
  return st = _state;
end $$;

do $selftest$
declare u uuid := gen_random_uuid(); o uuid := gen_random_uuid(); d1 uuid; v jsonb; n0 bigint; h0 bigint; s1 bigint; top record;
        fake_sig text := 'v1.' || repeat('a', 16) || '.1797800000.' || repeat('E', 86) || '.' || repeat('Q', 4412);
begin
  -- pure rules
  perform pg_temp.e253_ok(public.movein_chain_ok253('stage') and public.movein_chain_ok253('m3') and not public.movein_chain_ok253('stage2') and not public.movein_chain_ok253(null),
                          'REFUSAL: only the two customer chains have heads');
  perform pg_temp.e253_ok(public.movein_head_text253('m3', 1, 'r', 'l') = E'anexo-movein-head-v1\nm3\n1\nr\nl', 'the head text');
  perform pg_temp.e253_ok(public.movein_stage_text253(7, '00000000-0000-4000-8000-000000000001', 'changed', 4, 'WRITTEN_PLAN_SENT', 'PLAN_ACCEPTED', '2027-01-02 03:04:05.678+00')
                          = E'anexo-movein-stage-v1\nseq=7\ndeal=00000000-0000-4000-8000-000000000001\nkind=changed\nstep=4\nfrom=WRITTEN_PLAN_SENT\nto=PLAN_ACCEPTED\nat=2027-01-02T03:04:05.678Z',
                          'the stage line text (the browser rebuilds the same)');
  perform pg_temp.e253_ok(not public.calendar_record_sig_shape249('v1.' || repeat('a', 16) || '.1797800000.' || repeat('E', 86) || '.')
                          and public.calendar_record_sig_shape249(fake_sig), 'REFUSAL: a head with only one signature has no shape');
  -- PROPERTY: every state of the 11 steps maps to exactly one step, and the step is between 0 and 11
  perform pg_temp.e253_ok(not exists (select 1 from public.movein_stage_map251 m where m.step not between 0 and 11), 'PROPERTY: every state has a step 0..11');

  select count(*) into n0 from public.movein_stage_ledger253;
  select count(*) into h0 from public.movein_heads253;
  begin
    if to_regclass('auth.users') is not null then
      begin
        insert into auth.users (id, email) values (u, 'selftest.e253@example.invalid'), (o, 'other.e253@example.invalid');
      exception when others then
        raise notice 'E253 selftest: auth.users refused a made-up person (%), the data part is skipped; the pure rules above passed', sqlerrm;
        raise exception using errcode = 'P0E5Y', message = 'E253 selftest rollback';
      end;
    end if;
    begin
      insert into public.movein_deals (reference, user_id, company, contact_email, mailbox_count, band, price_gbp, state)
      values ('MOVE-IN-E253-SELFTEST', u, 'E253 Selftest Ltd', 'selftest.e253@example.invalid', 6, '6-15', 1670, 'QUALIFIED') returning id into d1;
    exception when others then
      raise notice 'E253 selftest: the live movein_deals refused a made-up deal (%), the data part is skipped; the pure rules above passed', sqlerrm;
      raise exception using errcode = 'P0E5Y', message = 'E253 selftest rollback';
    end;
    -- 1) the watcher: opening the deal wrote ONE line, a move through the phase38 road writes ONE more, a write that does not move the state writes nothing
    perform pg_temp.e253_ok((select count(*) = 1 from public.movein_stage_ledger253 e where e.deal_id = d1 and e.kind = 'opened' and e.to_state = 'QUALIFIED'), 'the watcher: opened');
    perform public.movein_transition(d1, 'SCOPE_REQUESTED'::public.movein_state, 'founder', 'selftest', null, null);
    perform pg_temp.e253_ok((select count(*) = 1 from public.movein_stage_ledger253 e where e.deal_id = d1 and e.kind = 'changed' and e.from_state = 'QUALIFIED' and e.to_state = 'SCOPE_REQUESTED'
                               and e.step = (select m.step from public.movein_stage_map251 m where m.state = 'SCOPE_REQUESTED')), 'the watcher: one line per move, with the step of the map');
    update public.movein_deals set notes = 'selftest note' where id = d1;
    perform pg_temp.e253_ok((select count(*) = 2 from public.movein_stage_ledger253 e where e.deal_id = d1), 'a write that does not move the state writes no line');
    -- 2) the doors: own deal only, the same answer for a missing one
    v := public.movein_stage_lines253(d1, u);
    perform pg_temp.e253_ok((v ->> 'ok')::boolean and jsonb_array_length(v -> 'lines') = 2 and (v -> 'lines' -> 1 ->> 'to') = 'SCOPE_REQUESTED', 'the customer sees his two steps');
    perform pg_temp.e253_ok(public.movein_stage_lines253(d1, o) ->> 'error' = 'not_found' and public.movein_stage_lines253(gen_random_uuid(), u) ->> 'error' = 'not_found',
                            'REFUSAL: another person and a missing deal get the same answer');
    select max(e.seq) into s1 from public.movein_stage_ledger253 e where e.deal_id = d1;
    perform pg_temp.e253_ok(public.movein_stage_receipt253(d1, u, s1) ->> 'error' = 'not_signed_yet', 'REFUSAL: no receipt before the head is signed');
    -- 3) the heads: refusals as data, then a good head, heads only grow
    select * into top from public.movein_chain_top253('stage', null);
    perform pg_temp.e253_ok(public.movein_head_store253('x', top.tree_size, top.root, top.last512, fake_sig) ->> 'error' = 'chain_unknown', 'REFUSAL: an unknown chain');
    perform pg_temp.e253_ok(public.movein_head_store253('stage', top.tree_size, top.root, top.last512, 'v1.short') ->> 'error' = 'bad_signature_shape', 'REFUSAL: a signature out of shape');
    perform pg_temp.e253_ok(public.movein_head_store253('stage', top.tree_size, repeat('0', 64), top.last512, fake_sig) ->> 'error' = 'root_differs', 'REFUSAL: a root that is not the real root');
    perform pg_temp.e253_ok(public.movein_head_store253('stage', top.tree_size, top.root, repeat('0', 128), fake_sig) ->> 'error' = 'sha512_differs', 'REFUSAL: a SHA-512 that is not the real one');
    perform pg_temp.e253_ok(public.movein_head_store253('stage', top.tree_size + 5, top.root, top.last512, fake_sig) ->> 'error' = 'size_not_real', 'REFUSAL: a size that does not exist');
    perform pg_temp.e253_ok((public.movein_head_store253('stage', top.tree_size, top.root, top.last512, fake_sig) ->> 'ok')::boolean, 'a real head is kept');
    perform pg_temp.e253_ok((public.movein_head_store253('stage', top.tree_size, top.root, top.last512, fake_sig) ->> 'unchanged')::boolean, 'the same head again changes nothing');
    perform pg_temp.e253_ok(public.movein_head_now253('stage') ->> 'sig' = fake_sig, 'the head of now carries the kept signature (nothing is signed twice)');
    if top.tree_size > 1 then
      select * into top from public.movein_chain_top253('stage', top.tree_size - 1);
      perform pg_temp.e253_ok(public.movein_head_store253('stage', top.tree_size, top.root, top.last512, fake_sig) ->> 'error' = 'head_goes_back', 'REFUSAL: a head never goes back');
    end if;
    -- 4) the receipt: RFC 9162 inclusion proof against the signed head
    v := public.movein_stage_receipt253(d1, u, s1);
    perform pg_temp.e253_ok((v ->> 'ok')::boolean and public.calendar_record_incl_ok249(v ->> 'leaf', (v ->> 'index')::int, (v ->> 'tree_size')::int, v ->> 'root',
                              array(select jsonb_array_elements_text(v -> 'path'))) and v -> 'head' ->> 'sig' = fake_sig, 'RFC 9162: the receipt proves the step is in the signed tree');
    perform pg_temp.e253_ok(public.movein_stage_receipt253(d1, o, s1) ->> 'error' = 'not_found', 'REFUSAL: a receipt only for the owner of the deal');
    -- 5) the walls
    perform pg_temp.e253_ok(pg_temp.e253_refused('update public.movein_stage_ledger253 set step = 1', 'P0E53'), 'REFUSAL: a stage line is never changed');
    perform pg_temp.e253_ok(pg_temp.e253_refused('delete from public.movein_stage_ledger253', 'P0E53'), 'REFUSAL: a stage line is never removed');
    perform pg_temp.e253_ok(pg_temp.e253_refused('truncate public.movein_stage_ledger253', 'P0E53'), 'REFUSAL: the stage chain is never truncated');
    perform pg_temp.e253_ok(pg_temp.e253_refused(format('insert into public.movein_stage_ledger253 (seq, deal_id, kind, step, to_state, at, prev256, h256, prev512, h512) values ((select max(seq) + 1 from public.movein_stage_ledger253), %L, %L, 1, %L, now(), %L, %L, %L, %L)',
                              d1, 'changed', 'QUALIFIED', repeat('0', 64), repeat('a', 64), repeat('0', 128), repeat('b', 128)), 'P0E53'), 'REFUSAL: a forged stage line');
    perform pg_temp.e253_ok(pg_temp.e253_refused('delete from public.movein_heads253', 'P0E53'), 'REFUSAL: a signed head is never removed');
    perform pg_temp.e253_ok(pg_temp.e253_refused(format('insert into public.movein_heads253 (chain, tree_size, root, last512, sig) values (%L, 1, %L, %L, %L)', 'stage', repeat('a', 64), repeat('b', 128), fake_sig), 'P0E53'),
                            'REFUSAL: a head outside its door');
    -- 6) a watcher fault never blocks a move: with the chain turned off for this transaction the move goes through and leaves no line (and the drift census names it)
    perform set_config('anexo.movein_m4', 'off', true);
    perform public.movein_transition(d1, 'SCOPE_CONFIRMED'::public.movein_state, 'founder', 'selftest', null, null);
    perform set_config('anexo.movein_m4', '', true);
    perform pg_temp.e253_ok((select d.state = 'SCOPE_CONFIRMED' from public.movein_deals d where d.id = d1), 'the move went through');
    perform pg_temp.e253_ok(exists (select 1 from public.movein_m4_drift253() x where x.kind = 'state_without_line' and x.ref = d1::text), 'REVERSE: the drift census names the step without its line');
    -- 7) the chain verifies; the census counts
    perform pg_temp.e253_ok(((public.movein_stage_verify253(null)) ->> 'ok')::boolean, 'the stage chain verifies with SHA-256 AND SHA-512');
    perform pg_temp.e253_ok((select c.n from public.movein_m4_counts253() c where c.item = 'signed heads (stage)') >= 1, 'the census counts');
    raise exception using errcode = 'P0E5Y', message = 'E253 selftest rollback';
  exception when sqlstate 'P0E5Y' then null;
  end;
  perform pg_temp.e253_ok((select count(*) from public.movein_stage_ledger253) = n0 and (select count(*) from public.movein_heads253) = h0, 'nothing of the selftest is left behind');
  perform pg_temp.e253_ok(not exists (select 1 from e253_parity p where to_regprocedure(p.fn) is null
                                        or p.body256 <> encode(sha256(convert_to(pg_get_functiondef(to_regprocedure(p.fn)), 'UTF8')), 'hex')),
                          'PARITY: movein_transition, movein_stage251 and the E252 doors are untouched');
  perform pg_temp.e253_ok((select bool_and(a.ok) from public.movein_m4_audit253() a where a.item <> 'no drift'), 'the self-audit holds (rules, walls, forced RLS, chain)');
end $selftest$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 9. the install line on the E225 ledger (once per content), with the SHA-256 AND SHA-512 of the bodies
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
do $install$
declare body text;
begin
  select string_agg(pg_get_functiondef(p.oid), E'\n' order by p.proname) into body from pg_proc p
   where p.pronamespace = 'public'::regnamespace and p.proname like 'movein\_%253' and p.proname <> 'movein_m4_guard253_ddl';
  if not exists (select 1 from public.org_system_ledger225 l where l.kind = 'sql.install' and l.subject = 'E253'
                 and l.payload->>'sha256' = encode(extensions.digest(body, 'sha256'), 'hex')) then
    perform public.org_ledger_append225('sql.install', 'E253', jsonb_build_object('what', 'Move-In M4: every stage change on a chain, signed heads (Ed25519 AND ML-DSA-65) of the stage and answers chains',
      'sha256', encode(extensions.digest(body, 'sha256'), 'hex'), 'sha512', encode(extensions.digest(body, 'sha512'), 'hex')));
  end if;
end $install$;

select set_config('anexo.e253_install', 'off', false);
