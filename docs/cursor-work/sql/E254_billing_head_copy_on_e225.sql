
-- E254 P4: EVERY SIGNED HEAD OF THE PAYMENT JOURNAL (E250) IS COPIED, THE MOMENT IT IS KEPT, ONTO THE E225 SYSTEM LEDGER AS ONE LINE ON ITS OWN SHA-256 AND SHA-512 CHAIN
--   (awam, rows 10 and 11, P8 AW-BILL, line 18 of the order, step P4 "Baad mein E225 par copy"; 21 Dec 2026; no new phase number; his 08:34 word "NEXT PE CHALO ...
--   CODES CONTINOUE KERO" and his 08:46 order "CODES CONTINOUE KERO RULES READ KERO PURA REPO READ KERO").
-- SIDE: AWAM ONLY. Nothing of the Resolution Hub is in this file (Hub freeze). No Rust file changes: the copy happens inside the database in the same transaction as the head.
-- CHECK-FILE: docs/cursor-work/sql/CHECK_E254.sql
-- DECISION-READ: docs/claude/AWAM-IMPLEMENTATION-ORDER-SOURCE-OF-TRUTH-13DEC.md (line 18: "P4 head copy onto E225 = the signed head of the payment journal onto the E225 system ledger";
--   P4 itself: SHA-256 AND SHA-512 chain, Ed25519 AND ML-DSA-65 head signed with the engine's own keys off the answer path, an alert when signing stops, and LATER the copy on E225).
-- SCHEMA-FIRST: read before writing: public.billing_paid_heads250 (tree_size pk, root, last512, sig, at; append-only, written only by billing_paid_head_store250, the door that
--   recomputes root and SHA-512 and needs a registered, not retired key), public.billing_paid_ledger250 (seq, h256, h512), public.billing_paid_keys250 (kid, retired_at),
--   public.org_system_ledger225 (seq, kind, subject, payload, prev_hash, hash, prev_hash512, hash512, created_at) and org_ledger_append225(text,text,jsonb), org_ledger_verify225().
-- E-SERIES-READ: E250 (the head table, its guard and its door; the key registry and its refusal to take a second key; selftest that makes its own intents and a rolled-back test key),
--   E253 (the pattern of an append-only side table with a door flag, ENABLE ALWAYS walls, forced RLS with a RESTRICTIVE deny, a watcher that never blocks the main move but leaves a
--   gap row, the drift census, the self-audit, the DDL guard with an install switch, the selftest that skips its data part with a plain notice when the live database refuses made-up rows),
--   E225 (org_ledger_append225: one writer, advisory lock, SHA-256 AND SHA-512 of the same text; the install line), E249 (calendar_record_sig_shape249: the shape of a hybrid signature, reused).
--   OLD NON-E SQL READ: sql/phase50 (polar_inbox_apply and the outbox: the Polar side of the same payments; this file does not touch it).
-- ADVANCE-RESEARCH: [BL-AWAM-BILL P4] pages read and kept in front, own words: C2SP tlog-witness and tlog-checkpoint (a signed tree head is only as strong as the places it is
--   ALSO written down: a witness copy makes a rolled-back or rewritten log visible, the signer never signs a smaller tree), RFC 9162 Certificate Transparency 2.0 (consistency
--   between two tree heads), Sigstore Rekor v2 (a log head is cross-recorded so the log operator cannot quietly fork it), NIST FIPS 204 (ML-DSA-65) with RFC 8032 (Ed25519):
--   a hybrid signature counts only when BOTH verify. APPLIED: the copy carries the head's size, RFC 9162 root, last SHA-512, key id and the SHA-256 AND SHA-512 of the whole
--   hybrid signature text. NOT APPLIED, TOLD: an outside witness on another server (vendor ban; the E225 head signer and witness of E225 already sign the E225 chain on own servers).
-- RULE 52: S = a signed head becomes one line of the E225 chain (SHA-256 AND SHA-512, chained, checked when written) and one row of a copy table that holds the hashes of that line;
--   the database recomputes the copy text from the real head row before it keeps the copy; M = not applicable; L = ENABLE ALWAYS walls, forced RLS with RESTRICTIVE deny, advisory lock,
--   the copy never blocks a head (a failed copy is a gap row, healed by the next head or by the catch-up door), drift census, self-audit, DDL guard, rolled-back selftest with refusals,
--   a reverse test (the copy switched off makes the census name the head), a parity proof that the E250 head door and head guard are untouched.
-- WHAT IS NEW (additive; NO existing function body, row, constraint or policy of E250 or E225 is changed):
--   (1) billing_head_copies254 (one row per head: the E225 line number and the hashes of the copy text) and billing_head_copy_gaps254 (a copy that could not be written, never a lost head).
--   (2) billing_head_copy_text254 (the one text both hashes cover), billing_head_copy254 (the writer), billing_head_copy_catchup254 (owner only: copies every head that has no copy).
--   (3) an AFTER INSERT trigger on billing_paid_heads250 (ENABLE ALWAYS) that copies older missing heads first, then this one, and never lets a fault block the head.
--   (4) census, drift census, verify, self-audit, DDL guard, selftest, install line, and a one-time catch-up for the heads kept before this file.

set search_path = public, extensions, pg_temp;
select set_config('anexo.e254_install', 'on', false);

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 0. what this file needs (stops with one plain line, nothing changed)
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
do $pre$
begin
  if to_regclass('public.billing_paid_heads250') is null or to_regprocedure('public.billing_paid_head_store250(bigint,text,text,text)') is null then
    raise exception 'E254: E250 (the signed heads of the payment journal) is missing; run sql-run.sh, it runs the files in number order; nothing was changed';
  end if;
  if to_regclass('public.billing_paid_keys250') is null or to_regprocedure('public.billing_paid_key_retire250(text,text)') is null then
    raise exception 'E254: the key registry of E250 is missing; nothing was changed';
  end if;
  if to_regprocedure('public.org_ledger_append225(text,text,jsonb)') is null or to_regprocedure('public.org_ledger_verify225()') is null
     or to_regclass('public.org_system_ledger225') is null then
    raise exception 'E254: E225 (the system ledger) is missing; nothing was changed';
  end if;
  if to_regprocedure('public.calendar_record_sig_shape249(text)') is null then
    raise exception 'E254: E249 is missing (the shape of a hybrid signature is reused here); nothing was changed';
  end if;
end $pre$;

-- PARITY baseline: the bodies this file leans on, before this file (the E250 head door and head guard, the E225 writer)
create temp table if not exists e254_parity (fn text primary key, body256 text);
insert into e254_parity (fn, body256)
select f, encode(sha256(convert_to(pg_get_functiondef(to_regprocedure(f)), 'UTF8')), 'hex')
  from unnest(array['public.billing_paid_head_store250(bigint,text,text,text)', 'public.billing_paid_heads_guard250()', 'public.billing_paid_head_due250()',
                    'public.org_ledger_append225(text,text,jsonb)']) f
 where to_regprocedure(f) is not null
on conflict (fn) do nothing;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 1. THE PURE RULES (no table read)
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- the one text both hashes cover; the whole hybrid signature text is hashed with both families, so one changed byte of either signature is seen
create or replace function public.billing_head_copy_text254(_size bigint, _root text, _last512 text, _sig text)
returns text language sql immutable parallel safe set search_path = pg_catalog as $$
  select concat_ws(E'\n', 'anexo-billing-head-copy-v1', _size::text, _root, _last512, split_part(_sig, '.', 2),
                   encode(sha256(convert_to(_sig, 'UTF8')), 'hex'), encode(sha512(convert_to(_sig, 'UTF8')), 'hex'))
$$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 2. THE COPY TABLE AND THE GAP LIST (append-only, written only through their doors)
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create table if not exists public.billing_head_copies254 (
  tree_size bigint primary key references public.billing_paid_heads250 (tree_size),
  e225_seq  bigint not null unique check (e225_seq >= 1),
  text256   text not null check (text256 ~ '^[0-9a-f]{64}$'),
  text512   text not null check (text512 ~ '^[0-9a-f]{128}$'),
  at        timestamptz not null default clock_timestamp()
);
create table if not exists public.billing_head_copy_gaps254 (
  id        bigint generated always as identity primary key,
  tree_size bigint not null,
  reason    text not null check (char_length(reason) between 3 and 300),
  at        timestamptz not null default clock_timestamp()
);
alter table public.billing_head_copies254 enable row level security;
alter table public.billing_head_copies254 force row level security;
alter table public.billing_head_copy_gaps254 enable row level security;
alter table public.billing_head_copy_gaps254 force row level security;

create or replace function public.billing_head_copies_guard254() returns trigger
language plpgsql security definer set search_path = public, pg_temp as $$
declare h public.billing_paid_heads250; t text; l public.org_system_ledger225;
begin
  if tg_op = 'TRUNCATE' then raise exception 'E254: the head copies are never truncated' using errcode = 'P0E54'; end if;
  if tg_op in ('UPDATE', 'DELETE') then raise exception 'E254: a head copy is never changed or removed' using errcode = 'P0E54'; end if;
  if current_setting('anexo.e254_door', true) is distinct from 'copy' then raise exception 'E254: a head copy is written only by billing_head_copy254' using errcode = 'P0E54'; end if;
  select * into h from public.billing_paid_heads250 x where x.tree_size = new.tree_size;
  if not found then raise exception 'E254: a copy of a head that does not exist' using errcode = 'P0E54'; end if;
  t := public.billing_head_copy_text254(h.tree_size, h.root, h.last512, h.sig);
  if new.text256 is distinct from encode(sha256(convert_to(t, 'UTF8')), 'hex') or new.text512 is distinct from encode(sha512(convert_to(t, 'UTF8')), 'hex') then
    raise exception 'E254: the copy hashes are not the hashes of the real head' using errcode = 'P0E54';
  end if;
  select * into l from public.org_system_ledger225 x where x.seq = new.e225_seq;
  if not found or l.kind is distinct from 'billing.head' or l.subject is distinct from new.tree_size::text
     or l.payload ->> 'text256' is distinct from new.text256 or l.payload ->> 'text512' is distinct from new.text512 then
    raise exception 'E254: the E225 line named by the copy is not the line of this head' using errcode = 'P0E54';
  end if;
  return new;
end $$;
drop trigger if exists billing_head_copies_guard254 on public.billing_head_copies254;
create trigger billing_head_copies_guard254 before insert or update or delete on public.billing_head_copies254 for each row execute function public.billing_head_copies_guard254();
drop trigger if exists billing_head_copies_trunc254 on public.billing_head_copies254;
create trigger billing_head_copies_trunc254 before truncate on public.billing_head_copies254 for each statement execute function public.billing_head_copies_guard254();
alter table public.billing_head_copies254 enable always trigger billing_head_copies_guard254;
alter table public.billing_head_copies254 enable always trigger billing_head_copies_trunc254;

create or replace function public.billing_head_gaps_guard254() returns trigger
language plpgsql security definer set search_path = public, pg_temp as $$
begin
  if tg_op in ('UPDATE', 'DELETE', 'TRUNCATE') then raise exception 'E254: a gap line is never changed, removed or truncated' using errcode = 'P0E54'; end if;
  if current_setting('anexo.e254_door', true) is distinct from 'gap' then raise exception 'E254: a gap line is written only by the copy trigger' using errcode = 'P0E54'; end if;
  return new;
end $$;
drop trigger if exists billing_head_gaps_guard254 on public.billing_head_copy_gaps254;
create trigger billing_head_gaps_guard254 before insert or update or delete on public.billing_head_copy_gaps254 for each row execute function public.billing_head_gaps_guard254();
drop trigger if exists billing_head_gaps_trunc254 on public.billing_head_copy_gaps254;
create trigger billing_head_gaps_trunc254 before truncate on public.billing_head_copy_gaps254 for each statement execute function public.billing_head_gaps_guard254();
alter table public.billing_head_copy_gaps254 enable always trigger billing_head_gaps_guard254;
alter table public.billing_head_copy_gaps254 enable always trigger billing_head_gaps_trunc254;

do $pol$
declare t text;
begin
  foreach t in array array['billing_head_copies254', 'billing_head_copy_gaps254'] loop
    if not exists (select 1 from pg_policy p where p.polrelid = ('public.' || t)::regclass and p.polname = t || '_deny_client') then
      execute format('create policy %I on public.%I as restrictive for all to anon, authenticated using (false) with check (false)', t || '_deny_client', t);
    end if;
    if not exists (select 1 from pg_policy p where p.polrelid = ('public.' || t)::regclass and p.polname = t || '_service_read') then
      execute format('create policy %I on public.%I for select to service_role using (true)', t || '_service_read', t);
    end if;
    -- the role that owns the doors writes through them; with FORCED row level security the owner needs its own policy (the E224 way), never a client role
    if not exists (select 1 from pg_policy p where p.polrelid = ('public.' || t)::regclass and p.polname = t || '_owner_doors') then
      execute format('create policy %I on public.%I for all to %I using (true) with check (true)', t || '_owner_doors', t, current_user);
    end if;
    execute format('revoke all on public.%I from public, anon, authenticated', t);
    if exists (select 1 from pg_roles where rolname = 'service_role') then
      execute format('revoke insert, update, delete, truncate, references, trigger on public.%I from service_role', t);
      execute format('grant select on public.%I to service_role', t);
    end if;
  end loop;
end $pol$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 3. THE WRITER: one head, one line on the E225 chain, one copy row (all in the caller's transaction, so a failure leaves neither)
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.billing_head_copy254(_size bigint)
returns jsonb language plpgsql security definer set search_path = public, pg_temp as $$
declare h public.billing_paid_heads250; t text; t256 text; t512 text; sq bigint;
begin
  if _size is null or _size < 1 then return jsonb_build_object('ok', false, 'error', 'bad_size'); end if;
  perform pg_advisory_xact_lock(hashtextextended('billing_head_copies254', 0));
  if exists (select 1 from public.billing_head_copies254 c where c.tree_size = _size) then return jsonb_build_object('ok', true, 'already', true, 'tree_size', _size); end if;
  select * into h from public.billing_paid_heads250 x where x.tree_size = _size;
  if not found then return jsonb_build_object('ok', false, 'error', 'head_unknown'); end if;
  t := public.billing_head_copy_text254(h.tree_size, h.root, h.last512, h.sig);
  t256 := encode(sha256(convert_to(t, 'UTF8')), 'hex');
  t512 := encode(sha512(convert_to(t, 'UTF8')), 'hex');
  sq := public.org_ledger_append225('billing.head', h.tree_size::text,
          jsonb_build_object('tree_size', h.tree_size, 'root', h.root, 'last512', h.last512, 'kid', split_part(h.sig, '.', 2),
                             'sig_sha256', encode(sha256(convert_to(h.sig, 'UTF8')), 'hex'), 'sig_sha512', encode(sha512(convert_to(h.sig, 'UTF8')), 'hex'),
                             'text256', t256, 'text512', t512));
  perform set_config('anexo.e254_door', 'copy', true);
  insert into public.billing_head_copies254 (tree_size, e225_seq, text256, text512) values (h.tree_size, sq, t256, t512);
  perform set_config('anexo.e254_door', 'off', true);
  return jsonb_build_object('ok', true, 'copied', h.tree_size, 'e225_seq', sq);
end $$;

-- CATCH-UP (the owner's hands, and the install): every head without a copy, oldest first
create or replace function public.billing_head_copy_catchup254()
returns jsonb language plpgsql security definer set search_path = public, pg_temp as $$
declare r record; n integer := 0; v jsonb;
begin
  for r in select h.tree_size from public.billing_paid_heads250 h where not exists (select 1 from public.billing_head_copies254 c where c.tree_size = h.tree_size) order by h.tree_size loop
    v := public.billing_head_copy254(r.tree_size);
    if (v ->> 'ok')::boolean then n := n + 1; end if;
  end loop;
  return jsonb_build_object('ok', true, 'copied', n);
end $$;

-- THE WATCHER on the head table: copy the older missing heads first, then this one; a fault (or the switch turned off) leaves a gap line and NEVER blocks the head
create or replace function public.billing_head_copy_after254() returns trigger
language plpgsql security definer set search_path = public, pg_temp as $$
declare v jsonb; why text;
begin
  if current_setting('anexo.e254_copy', true) = 'off' then
    perform set_config('anexo.e254_door', 'gap', true);
    insert into public.billing_head_copy_gaps254 (tree_size, reason) values (new.tree_size, 'copy_switched_off');
    perform set_config('anexo.e254_door', 'off', true);
    return null;
  end if;
  begin
    perform public.billing_head_copy_catchup254();
    v := public.billing_head_copy254(new.tree_size);
    if not coalesce((v ->> 'ok')::boolean, false) then raise exception 'E254: %', coalesce(v ->> 'error', 'copy refused'); end if;
  exception when others then
    why := left(sqlerrm, 280);
    perform set_config('anexo.e254_door', 'gap', true);
    insert into public.billing_head_copy_gaps254 (tree_size, reason) values (new.tree_size, coalesce(nullif(why, ''), 'copy failed'));
    perform set_config('anexo.e254_door', 'off', true);
  end;
  return null;
end $$;
-- (create or replace, never drop: the E250 DDL guard refuses any drop on the head table, so a second run of this file stays possible)
create or replace trigger billing_head_copy_after254 after insert on public.billing_paid_heads250 for each row execute function public.billing_head_copy_after254();
alter table public.billing_paid_heads250 enable always trigger billing_head_copy_after254;

-- no client role and not the service role may run the writers; the owner and the install only
do $rev$
declare p record;
begin
  for p in select pr.oid, pr.proname from pg_proc pr where pr.pronamespace = 'public'::regnamespace
            and pr.proname in ('billing_head_copy254', 'billing_head_copy_catchup254', 'billing_head_copy_after254', 'billing_head_copies_guard254', 'billing_head_gaps_guard254', 'billing_head_copy_text254') loop
    execute format('revoke all on function public.%I(%s) from public, anon, authenticated', p.proname, pg_get_function_identity_arguments(p.oid));
    if exists (select 1 from pg_roles where rolname = 'service_role') then
      execute format('revoke all on function public.%I(%s) from service_role', p.proname, pg_get_function_identity_arguments(p.oid));
    end if;
  end loop;
end $rev$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 4. THE DRIFT CENSUS, THE COUNTS, THE VERIFY AND THE SELF-AUDIT (read only)
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.billing_head_copy_drift254()
returns table (kind text, ref text) language sql stable security definer set search_path = public, pg_temp as $$
  select 'head_without_copy', h.tree_size::text from public.billing_paid_heads250 h
   where not exists (select 1 from public.billing_head_copies254 c where c.tree_size = h.tree_size)
  union all
  select 'e225_line_missing', c.tree_size::text from public.billing_head_copies254 c
   where not exists (select 1 from public.org_system_ledger225 l where l.seq = c.e225_seq and l.kind = 'billing.head' and l.subject = c.tree_size::text)
  union all
  select 'e225_line_differs', c.tree_size::text from public.billing_head_copies254 c join public.org_system_ledger225 l on l.seq = c.e225_seq
   where l.payload ->> 'text256' is distinct from c.text256 or l.payload ->> 'text512' is distinct from c.text512
  union all
  select 'copy_text_differs', c.tree_size::text from public.billing_head_copies254 c join public.billing_paid_heads250 h on h.tree_size = c.tree_size
   where c.text256 <> encode(sha256(convert_to(public.billing_head_copy_text254(h.tree_size, h.root, h.last512, h.sig), 'UTF8')), 'hex')
      or c.text512 <> encode(sha512(convert_to(public.billing_head_copy_text254(h.tree_size, h.root, h.last512, h.sig), 'UTF8')), 'hex')
  union all
  select 'gap_open', g.tree_size::text from public.billing_head_copy_gaps254 g
   where not exists (select 1 from public.billing_head_copies254 c where c.tree_size = g.tree_size)
$$;

create or replace function public.billing_head_copy_counts254()
returns table (item text, n bigint) language sql stable security definer set search_path = public, pg_temp as $$
  select 'signed heads', count(*) from public.billing_paid_heads250
  union all select 'copies on the E225 ledger', count(*) from public.billing_head_copies254
  union all select 'copy gaps ever written', count(*) from public.billing_head_copy_gaps254
  union all select 'drift lines', count(*) from public.billing_head_copy_drift254()
$$;

-- verify: the E225 chain itself checks with SHA-256 AND SHA-512 and every copy line is the line of its head
create or replace function public.billing_head_copy_verify254()
returns jsonb language plpgsql stable security definer set search_path = public, pg_temp as $$
declare v jsonb := public.org_ledger_verify225(); d integer;
begin
  select count(*) into d from public.billing_head_copy_drift254();
  return jsonb_build_object('ok', coalesce((v ->> 'ok')::boolean, false) and d = 0, 'e225_chain_ok', coalesce((v ->> 'ok')::boolean, false), 'drift', d,
                            'copies', (select count(*) from public.billing_head_copies254), 'heads', (select count(*) from public.billing_paid_heads250));
end $$;

create or replace function public.billing_head_copy_audit254()
returns table (item text, ok boolean) language sql stable security definer set search_path = public, pg_temp as $$
  select 'the copy walls stand ENABLE ALWAYS (2 tables, 4 wall triggers)',
         (select count(*) = 4 from pg_trigger t where t.tgenabled = 'A' and t.tgname in ('billing_head_copies_guard254', 'billing_head_copies_trunc254', 'billing_head_gaps_guard254', 'billing_head_gaps_trunc254'))
  union all select 'the watcher on the heads stands ENABLE ALWAYS',
         exists (select 1 from pg_trigger t where t.tgrelid = 'public.billing_paid_heads250'::regclass and t.tgname = 'billing_head_copy_after254' and t.tgenabled = 'A')
  union all select 'forced row level security on both tables',
         (select count(*) = 2 from pg_class c where c.relnamespace = 'public'::regnamespace and c.relforcerowsecurity and c.relname in ('billing_head_copies254', 'billing_head_copy_gaps254'))
  union all select 'no drift', not exists (select 1 from public.billing_head_copy_drift254())
$$;
do $rv$
declare p record;
begin
  for p in select pr.oid, pr.proname from pg_proc pr where pr.pronamespace = 'public'::regnamespace
            and pr.proname in ('billing_head_copy_drift254', 'billing_head_copy_counts254', 'billing_head_copy_verify254', 'billing_head_copy_audit254') loop
    execute format('revoke all on function public.%I(%s) from public, anon, authenticated', p.proname, pg_get_function_identity_arguments(p.oid));
    if exists (select 1 from pg_roles where rolname = 'service_role') then
      execute format('revoke all on function public.%I(%s) from service_role', p.proname, pg_get_function_identity_arguments(p.oid));
    end if;
  end loop;
end $rv$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 5. THE DDL GUARD: the copy walls and the watcher stay (install switch anexo.e254_install opens it only for this file)
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.billing_head_copy_guard254_ddl()
returns event_trigger language plpgsql security definer set search_path = pg_catalog, public as $$
declare r record;
begin
  if current_setting('anexo.e254_install', true) = 'on' then return; end if;
  if tg_event = 'sql_drop' then
    for r in select * from pg_event_trigger_dropped_objects() loop
      if r.object_identity ~ '(billing_head_copies254|billing_head_copy_gaps254|billing_head_copy_after254|billing_head_copies_guard254|billing_head_gaps_guard254|billing_head_copy254|billing_head_copy_text254)' then
        raise exception 'E254 guard: % may not be dropped (the copy of every signed payment head is held by it); disable the event trigger billing_head_copy_guard254 on purpose first', r.object_identity;
      end if;
    end loop;
    return;
  end if;
  if to_regclass('public.billing_head_copies254') is not null and (
       (select count(*) from pg_trigger t where t.tgrelid = 'public.billing_head_copies254'::regclass and t.tgname in ('billing_head_copies_guard254', 'billing_head_copies_trunc254') and t.tgenabled = 'A') <> 2
    or not (select c.relforcerowsecurity from pg_class c where c.oid = 'public.billing_head_copies254'::regclass)) then
    raise exception 'E254 guard: the copy walls must stay ENABLE ALWAYS with row level security forced';
  end if;
  if to_regclass('public.billing_head_copy_gaps254') is not null and
     (select count(*) from pg_trigger t where t.tgrelid = 'public.billing_head_copy_gaps254'::regclass and t.tgname in ('billing_head_gaps_guard254', 'billing_head_gaps_trunc254') and t.tgenabled = 'A') <> 2 then
    raise exception 'E254 guard: the walls on the copy gaps must stay ENABLE ALWAYS';
  end if;
  if to_regclass('public.billing_head_copies254') is not null
     and not exists (select 1 from pg_trigger t where t.tgrelid = 'public.billing_paid_heads250'::regclass and t.tgname = 'billing_head_copy_after254' and t.tgenabled = 'A') then
    raise exception 'E254 guard: the watcher on the signed heads must stay ENABLE ALWAYS (a head without its copy is a head nobody else wrote down)';
  end if;
  if to_regprocedure('public.billing_head_copy_text254(bigint,text,text,text)') is not null
     and public.billing_head_copy_text254(3, 'r', 'l', 'x.k.y') <> E'anexo-billing-head-copy-v1\n3\nr\nl\nk\n' || encode(sha256(convert_to('x.k.y', 'UTF8')), 'hex') || E'\n' || encode(sha512(convert_to('x.k.y', 'UTF8')), 'hex') then
    raise exception 'E254 guard: the copy text may not change (every copy would stop matching its head); a new text is a new E-file';
  end if;
end $$;
revoke all on function public.billing_head_copy_guard254_ddl() from public, anon, authenticated;

do $evt$
begin
  if not exists (select 1 from pg_event_trigger where evtname = 'billing_head_copy_guard254') then
    begin
      create event trigger billing_head_copy_guard254 on ddl_command_end when tag in ('ALTER TABLE', 'CREATE TRIGGER', 'CREATE FUNCTION', 'ALTER POLICY', 'DROP POLICY')
        execute function public.billing_head_copy_guard254_ddl();
    exception when insufficient_privilege then raise notice 'E254: the event trigger billing_head_copy_guard254 needs the database owner; the rest of the file stands';
    end;
  end if;
  if not exists (select 1 from pg_event_trigger where evtname = 'billing_head_copy_guard254_drop') then
    begin
      create event trigger billing_head_copy_guard254_drop on sql_drop execute function public.billing_head_copy_guard254_ddl();
    exception when insufficient_privilege then raise notice 'E254: the event trigger billing_head_copy_guard254_drop needs the database owner; the rest of the file stands';
    end;
  end if;
  if exists (select 1 from pg_event_trigger where evtname = 'billing_head_copy_guard254' and evtenabled = 'D') then execute 'alter event trigger billing_head_copy_guard254 enable'; end if;
  if exists (select 1 from pg_event_trigger where evtname = 'billing_head_copy_guard254_drop' and evtenabled = 'D') then execute 'alter event trigger billing_head_copy_guard254_drop enable'; end if;
end $evt$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 6. ONE-TIME CATCH-UP: the heads kept before this file get their copy now (the install line follows below)
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
select public.billing_head_copy_catchup254();

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 7. SELFTEST: pure rules, the walls with refusals, a real head end to end, the switch-off reverse test, the catch-up, parity; all rolled back (P0E5Z)
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function pg_temp.e254_ok(_c boolean, _what text) returns void language plpgsql as $$
begin if _c is not true then raise exception 'E254 selftest failed: %', _what; end if; end $$;
create or replace function pg_temp.e254_refused(_sql text, _state text) returns boolean language plpgsql as $$
declare st text;
begin
  execute _sql;
  return false;
exception when others then
  get stacked diagnostics st = returned_sqlstate;
  return st = _state;
end $$;

do $selftest$
declare tag text := substr(md5(random()::text || clock_timestamp()::text), 1, 10); i1 uuid; i2 uuid; v jsonb; tk text; c0 bigint; g0 bigint; l0 bigint; s1 bigint; s2 bigint; seeded boolean := true;
        kid text;
begin
  -- pure rules
  perform pg_temp.e254_ok(public.billing_head_copy_text254(3, 'r', 'l', 'x.k.y') = E'anexo-billing-head-copy-v1\n3\nr\nl\nk\n' || encode(sha256(convert_to('x.k.y', 'UTF8')), 'hex') || E'\n' || encode(sha512(convert_to('x.k.y', 'UTF8')), 'hex'),
                          'the copy text');
  perform pg_temp.e254_ok(public.billing_head_copy_text254(3, 'r', 'l', 'x.k.y') <> public.billing_head_copy_text254(3, 'r', 'l', 'x.k.z'), 'PROPERTY: one changed byte of the signature changes the copy text');
  perform pg_temp.e254_ok(public.billing_head_copy_text254(3, 'r', 'l', 'x.k.y') <> public.billing_head_copy_text254(4, 'r', 'l', 'x.k.y'), 'PROPERTY: the size is part of the copy text');
  -- the doors answer as data
  perform pg_temp.e254_ok(public.billing_head_copy254(0) ->> 'error' = 'bad_size' and public.billing_head_copy254(null) ->> 'error' = 'bad_size', 'REFUSAL: a size that is not a size');
  perform pg_temp.e254_ok(public.billing_head_copy254(999999999) ->> 'error' = 'head_unknown', 'REFUSAL: a head that does not exist has no copy');
  -- the walls refuse a write outside the door and any change or removal
  perform pg_temp.e254_ok(pg_temp.e254_refused('truncate public.billing_head_copies254', 'P0E54'), 'REFUSAL: the copies are never truncated');
  perform pg_temp.e254_ok(pg_temp.e254_refused('delete from public.billing_head_copies254', 'P0E54') or not exists (select 1 from public.billing_head_copies254), 'REFUSAL: a copy is never removed');
  perform pg_temp.e254_ok(pg_temp.e254_refused('update public.billing_head_copies254 set e225_seq = e225_seq', 'P0E54') or not exists (select 1 from public.billing_head_copies254), 'REFUSAL: a copy is never changed');
  perform pg_temp.e254_ok(pg_temp.e254_refused('truncate public.billing_head_copy_gaps254', 'P0E54'), 'REFUSAL: the gap list is never truncated');
  perform pg_temp.e254_ok(pg_temp.e254_refused($s$insert into public.billing_head_copy_gaps254 (tree_size, reason) values (1, 'forged')$s$, 'P0E54'), 'REFUSAL: a gap line written past its door');
  perform pg_temp.e254_ok(pg_temp.e254_refused($s$insert into public.billing_head_copies254 (tree_size, e225_seq, text256, text512) values (1, 1, repeat('a', 64), repeat('b', 128))$s$, 'P0E54'),
                          'REFUSAL: a forged copy outside the door');

  select count(*) into c0 from public.billing_head_copies254;
  select count(*) into g0 from public.billing_head_copy_gaps254;
  select coalesce(max(seq), 0) into l0 from public.org_system_ledger225;
  begin
    -- seed (the way E250 does it) and make two payment lines on the chain; a live database that refuses made-up rows skips the data part with a notice
    begin
      insert into public.billing_intents (kind, plan, product_id, seats, amount_expected, currency, polar_checkout_id)
      values ('plan', 'basic', 'prod_e254_' || tag, 1, 40.00, 'GBP', 'chk_e254a_' || tag) returning id into i1;
      insert into public.billing_intents (kind, plan, product_id, seats, amount_expected, currency, polar_checkout_id)
      values ('plan', 'basic', 'prod_e254_' || tag, 1, 40.00, 'GBP', 'chk_e254b_' || tag) returning id into i2;
    exception when others then
      seeded := false;
      raise notice 'E254 selftest: this database refused made-up intents (%); the data part is skipped, CHECK_E254 judges the live walls', sqlerrm;
    end;
    if seeded then
      -- a test key of the engine: on a live database the real key is retired inside this rolled-back transaction first (the owner's own door), so nothing real is touched
      perform public.billing_paid_key_retire250(k.kid, 'E254 selftest, rolled back, never kept') from public.billing_paid_keys250 k where k.retired_at is null;
      perform set_config('anexo.e250_selftest', 'on', true);
      v := public.billing_paid_key_register250(public.billing_b64url250(sha256(convert_to('e254ed' || tag, 'UTF8'))), public.billing_b64url250(decode(repeat(md5('e254pq' || tag), 122), 'hex')));
      perform set_config('anexo.e250_selftest', 'off', true);
      tk := v ->> 'kid';
      perform pg_temp.e254_ok(tk is not null and coalesce((v ->> 'ok')::boolean, false), 'a test key of the engine is registered (rolled back)');
      -- line one and the first head
      perform public.billing_paid_confirm250('evt_e254a_' || tag, i1, _order_id => 'ord_e254a_' || tag, _product_id => 'prod_e254_' || tag, _amount_minor => 3999, _currency => 'GBP');
      v := public.billing_paid_head_due250();
      perform pg_temp.e254_ok(v is not null, 'a head is due after a payment line');
      s1 := (v ->> 'tree_size')::bigint;
      perform pg_temp.e254_ok((public.billing_paid_head_store250(s1, v ->> 'root', v ->> 'last512', 'v1.' || tk || '.1797000000.' || repeat('A', 86) || '.' || repeat('B', 4412)) ->> 'ok')::boolean,
                              'the head is kept through the untouched E250 door');
      -- 1) the head got its copy in the same transaction: one copy row, one E225 line with the head's own numbers
      perform pg_temp.e254_ok((select count(*) = 1 from public.billing_head_copies254 c where c.tree_size = s1), 'the head has ONE copy row');
      perform pg_temp.e254_ok(exists (select 1 from public.billing_head_copies254 c join public.org_system_ledger225 l on l.seq = c.e225_seq
                                       where c.tree_size = s1 and l.kind = 'billing.head' and l.subject = s1::text and l.payload ->> 'root' = v ->> 'root'
                                         and l.payload ->> 'last512' = v ->> 'last512' and l.payload ->> 'kid' = tk and (l.payload ->> 'tree_size')::bigint = s1),
                              'the copy is a line of the E225 chain with the size, the root, the SHA-512 and the key id of the head');
      perform pg_temp.e254_ok((public.billing_head_copy254(s1) ->> 'already')::boolean, 'the same head copied again changes nothing (one line per head)');
      perform pg_temp.e254_ok(not exists (select 1 from public.billing_head_copy_drift254()), 'no drift after the copy');
      perform pg_temp.e254_ok((public.billing_head_copy_verify254() ->> 'e225_chain_ok')::boolean, 'the E225 chain still checks with SHA-256 AND SHA-512 after the copy');
      -- 2) the REVERSE TEST below first makes a second head; the refusals of a forged copy for it come before its catch-up (see 3)
      -- 3) REVERSE TEST: with the copy switched off a second head is kept (never blocked), leaves a gap line, and the census NAMES it; the catch-up heals it
      perform public.billing_paid_confirm250('evt_e254b_' || tag, i2, _order_id => 'ord_e254b_' || tag, _product_id => 'prod_e254_' || tag, _amount_minor => 3999, _currency => 'GBP');
      v := public.billing_paid_head_due250();
      s2 := (v ->> 'tree_size')::bigint;
      perform pg_temp.e254_ok(s2 > s1, 'a newer head is due');
      perform set_config('anexo.e254_copy', 'off', true);
      perform pg_temp.e254_ok((public.billing_paid_head_store250(s2, v ->> 'root', v ->> 'last512', 'v1.' || tk || '.1797000001.' || repeat('C', 86) || '.' || repeat('D', 4412)) ->> 'ok')::boolean,
                              'with the copy turned off the head is still kept (the copy never blocks a head)');
      perform set_config('anexo.e254_copy', '', true);
      perform pg_temp.e254_ok(exists (select 1 from public.billing_head_copy_drift254() d where d.kind = 'head_without_copy' and d.ref = s2::text), 'REVERSE: the drift census names the head without its copy');
      perform pg_temp.e254_ok(exists (select 1 from public.billing_head_copy_drift254() d where d.kind = 'gap_open' and d.ref = s2::text), 'REVERSE: the open gap is named too');
      perform pg_temp.e254_ok(not coalesce((public.billing_head_copy_verify254() ->> 'ok')::boolean, true), 'REVERSE: verify is not ok while a head has no copy');
      -- REFUSAL: a copy that names another head's E225 line, and a copy with hashes that are not the head's, are refused by the database itself
      perform pg_temp.e254_ok(pg_temp.e254_refused(format($s$select set_config('anexo.e254_door', 'copy', true); insert into public.billing_head_copies254 (tree_size, e225_seq, text256, text512)
                                values (%s, (select e225_seq from public.billing_head_copies254 where tree_size = %s), %L, %L)$s$, s2, s1, repeat('a', 64), repeat('b', 128)), 'P0E54'),
                              'REFUSAL: a copy with hashes that are not the real hashes of the head');
      perform pg_temp.e254_ok(pg_temp.e254_refused(format($s$select set_config('anexo.e254_door', 'copy', true); insert into public.billing_head_copies254 (tree_size, e225_seq, text256, text512)
                                select %s, c.e225_seq, c.text256, c.text512 from public.billing_head_copies254 c where c.tree_size = %s$s$, s2, s1), 'P0E54'),
                              'REFUSAL: a copy that points at the E225 line of another head');
      perform set_config('anexo.e254_door', 'off', true);
      perform pg_temp.e254_ok((public.billing_head_copy_catchup254() ->> 'copied')::int = 1, 'the catch-up copies exactly the one missing head');
      perform pg_temp.e254_ok(not exists (select 1 from public.billing_head_copy_drift254()), 'the census is empty again after the catch-up (a healed gap is not drift)');
      perform pg_temp.e254_ok((public.billing_head_copy_verify254() ->> 'ok')::boolean, 'verify is ok again');
      -- 4) PROPERTY: every head has exactly one copy and one E225 line, and the copy hashes recompute from the head row
      perform pg_temp.e254_ok((select count(*) from public.billing_paid_heads250) = (select count(*) from public.billing_head_copies254)
                              and not exists (select 1 from public.billing_head_copies254 c group by c.e225_seq having count(*) > 1), 'PROPERTY: one copy and one E225 line per head');
      -- 5) the copy lines are on the E225 chain after the baseline, in the order of the heads
      perform pg_temp.e254_ok((select count(*) from public.org_system_ledger225 l where l.seq > l0 and l.kind = 'billing.head') >= 2, 'the E225 chain carries the copy lines');
    end if;
    raise exception using errcode = 'P0E5Z', message = 'E254 selftest rollback';
  exception when sqlstate 'P0E5Z' then null;
  end;
  perform pg_temp.e254_ok((select count(*) from public.billing_head_copies254) = c0 and (select count(*) from public.billing_head_copy_gaps254) = g0
                          and (select coalesce(max(seq), 0) from public.org_system_ledger225) = l0, 'nothing of the selftest is left behind (no copy, no gap, no E225 line)');
  perform pg_temp.e254_ok(not exists (select 1 from e254_parity p where to_regprocedure(p.fn) is null
                                        or p.body256 <> encode(sha256(convert_to(pg_get_functiondef(to_regprocedure(p.fn)), 'UTF8')), 'hex')),
                          'PARITY: the E250 head door, the E250 head guard, head_due and the E225 writer are untouched');
  perform pg_temp.e254_ok((select bool_and(a.ok) from public.billing_head_copy_audit254() a), 'the self-audit holds (walls, forced RLS, watcher, no drift); parity is proved above');
end $selftest$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 8. the install line on the E225 ledger (once per content), with the SHA-256 AND SHA-512 of the bodies
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
do $install$
declare body text;
begin
  select string_agg(pg_get_functiondef(p.oid), E'\n' order by p.proname) into body from pg_proc p
   where p.pronamespace = 'public'::regnamespace and p.proname like 'billing\_head\_%254' and p.proname <> 'billing_head_copy_guard254_ddl';
  if not exists (select 1 from public.org_system_ledger225 l where l.kind = 'sql.install' and l.subject = 'E254'
                 and l.payload->>'sha256' = encode(extensions.digest(body, 'sha256'), 'hex')) then
    perform public.org_ledger_append225('sql.install', 'E254', jsonb_build_object('what', 'payment journal P4: every signed head is copied onto the E225 system ledger the moment it is kept',
      'sha256', encode(extensions.digest(body, 'sha256'), 'hex'), 'sha512', encode(extensions.digest(body, 'sha512'), 'hex')));
  end if;
end $install$;

select set_config('anexo.e254_install', 'off', false);
