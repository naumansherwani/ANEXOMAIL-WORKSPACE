
-- E261 KEY TRANSPARENCY, KEY WATCH AND FRESH ANSWERS OF THE POST-QUANTUM MAIL KEY DIRECTORY (awam, ONLY Business Premium and Business Max; demo v2 approved; 22 Dec 2026)
--   His words 22 Dec 2026 19:40 PKT: "DEMO V2 APPROVED HAI, BUSINESS PREMIUM AUR BUSINESS MAX KE CODES KO MIX NAHI KERNA HAI AUR SQL DUNIYA KI ADVANCE LIKHO JO KE 800+LINES RULE 52".
--   His words on "the user's device checks the record": "YEH PROPOSED KI JAGA HAAN HAI AUR MUJHE HAAN CHAIYE HAIN"; on a revoked key: "YEH FORAN BANDH HOGI 2MIN MAX RAKHO", "1SEC SE-2MIINS MAX".
-- WHAT IT IS: three things on top of the key directory of E260, whose functions stay word for word.
--   PROOF (PQC-N6): every change of a key (published, replaced, revoked) is one line of ONE append-only log with a SHA-256 AND SHA-512 chain and an RFC 9162 Merkle tree; the tree head is
--     signed by the engine with Ed25519 AND ML-DSA-65 and written on the E225 system ledger. The person's own device recomputes everything and shows a tick only when all of it holds.
--   KEY WATCH (PQC-N7): the device remembers the key it knows; at a visit it asks what the world sees now; a difference is kept as an alert until the owner answers it.
--   FRESH ANSWERS (PQC-N8): the answer to a sender carries its own time and a life of at most 120 seconds; a revoked key is refused by the very next ask, and a sender must ask
--     pqc_key_still261 again right before the mail leaves. A key that is not the newest line of its address in the log is NEVER handed out (fail closed).
-- CHECK-FILE: docs/cursor-work/sql/CHECK_E261.sql
-- REVERSE TEST (22 Dec 2026, scratch PostgreSQL 16 with E225, E257 to E260): run twice and once as ONE transaction, selftest passed with the data part, CHECK_E261 15 of 15;
--   guard ON refused: a grant to authenticated, a disabled wall, a dropped door, a dropped table, a disabled feed trigger, a Max policy mixed with Premium, a life above two minutes;
--   replica mode could not delete or truncate a line; guard OFF + grant + life 3600 + feed off made 4 CHECK rows false, running E261 again repaired all 15; CHECK_E260 stayed true.
-- SCHEMA-FIRST: E260 as installed on his server (pqc_keys260 with all its columns; pqc_key_lookup260, pqc_plan_ok260, pqc_addr256_260), E258 (company_head_keys258 kid, state), E257
--   (company_manager257), E249 (calendar_record_mth249, _path249, _cons249, _incl_ok249, _cons_ok249), E243 (org_domain_sig_shape243), E238 (package_seat_plan238), E225 (org_ledger_append225).
-- ADVANCE-RESEARCH: [AW-PQC] five pages read 22 Dec 2026, own words; what each one became here as CODE:
--   (1) Proton key transparency whitepaper: a client audits its own address, each address has a revision number, a key must be in the tree before it is trusted, the tree is published in
--       epochs of about 4 hours (72 at most). HERE: ver per address (a gap or a repeat is refused), a key is served only when the log agrees, and there is NO epoch: a line is written in the
--       same transaction as the key, the life of an answer is 120 seconds at most.
--   (2) Tuta post-quantum page: classic and post-quantum parts must both be broken; its own page says the signing part is classic only. HERE: both signatures on the head (Ed25519 AND
--       ML-DSA-65) must hold; one alone is never enough; the strength of the active keys is counted (pqc_agility261).
--   (3) Apple iMessage Contact Key Verification: the account's own devices compare what the directory shows with what they know and warn; two people can compare a short code. HERE: key
--       watch with a kept alert, and pqc_contact_code261, twelve groups of five digits, the same on both sides.
--   (4) IETF key transparency architecture draft 13: search, update and monitor are different operations, a client keeps the last head and asks for a consistency proof. HERE:
--       pqc_key_fresh261 (search), the trigger (update), pqc_watch261 (monitor), pqc_log_consistency261 (the device is a witness of the log).
--   (5) GSMA page of government initiatives: Australia 2030, South Korea 2035, EU road map 2026. HERE: pqc_country_dates261 as dated facts, used by pqc_agility261 for a count only.
--   NOT APPLIED, TOLD TO HIM: a verifiable random function that hides which address a tree position belongs to (Proton, IETF): this log is never handed out as a list, an answer carries only the
--   lines of the address that was asked for and hashes of its neighbours; an outside witness (vendor ban: only his own machines may witness).
-- E-SERIES-READ: E260 (the directory, wall and door pattern), E259 (a head written on the system ledger), E258 (signed heads: idempotent store, no future, no way back, retired key),
--   E249 (the RFC 9162 tree functions, used, not copied), E225 (the system ledger), E238 (the package of a company).
-- RULE 52: S = Ed25519 AND ML-DSA-65 over the log head, SHA-256 AND SHA-512 chain, every sender answer on the signed road; M = not applicable; L = append-only log, RFC 9162 Merkle tree,
--   consistency proof, forced row level security, wall census, DDL guard, selftest with refusals, run twice, reverse test.
--
-- PREMIUM AND MAX ARE NEVER MIXED: each package has its OWN policy function (pqc_policy_premium261, pqc_policy_max261) and its own numbers; one router picks by the package of the company and
--   refuses every other package. A change of one never touches the other.

do $pre$
begin
  if to_regclass('public.pqc_keys260') is null or to_regprocedure('public.pqc_key_lookup260(text)') is null then
    raise exception 'E261: E260 (the key directory) is missing; nothing was changed';
  end if;
  if to_regprocedure('public.calendar_record_mth249(text[])') is null or to_regprocedure('public.calendar_record_cons249(text[], integer, boolean)') is null then
    raise exception 'E261: E249 (the RFC 9162 tree) is missing; nothing was changed';
  end if;
  if to_regprocedure('public.org_domain_sig_shape243(text)') is null or to_regclass('public.company_head_keys258') is null then
    raise exception 'E261: E243 or E258 (the signature shape and the key states) is missing; nothing was changed';
  end if;
end
$pre$;

do $sw$ begin perform set_config('anexo.e261_install', 'on', false); end $sw$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 1. THE POLICIES: one function per package, never shared
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- the hard limit of his word: an answer never lives longer than two minutes, whatever a policy says
create or replace function public.pqc_life_cap261() returns integer
language sql immutable set search_path = public, pg_temp as $$ select 120; $$;

-- BUSINESS PREMIUM, and only Business Premium
create or replace function public.pqc_policy_premium261() returns jsonb
language sql immutable set search_path = public, pg_temp as $$
  select jsonb_build_object('plan', 'business_premium', 'answer_life_s', 120, 'advised_strength', 'standard', 'history_lines', 20);
$$;
-- BUSINESS MAX, and only Business Max
create or replace function public.pqc_policy_max261() returns jsonb
language sql immutable set search_path = public, pg_temp as $$
  select jsonb_build_object('plan', 'business_max', 'answer_life_s', 30, 'advised_strength', 'highest', 'history_lines', 100);
$$;
-- the router: the package of the company decides; every other package gets null (no policy, no answer)
create or replace function public.pqc_policy261(p_org uuid) returns jsonb
language plpgsql stable security definer set search_path = public, pg_temp as $$
declare v_plan text;
begin
  if p_org is null then return null; end if;
  select lower(btrim(p.plan)) into v_plan from public.package_seat_plan238(p_org) p limit 1;
  if v_plan = 'business_premium' then return public.pqc_policy_premium261(); end if;
  if v_plan = 'business_max' then return public.pqc_policy_max261(); end if;
  return null;
end;
$$;
create or replace function public.pqc_enabled261() returns boolean
language sql stable set search_path = public, pg_temp as $$
  select coalesce(current_setting('anexo.pqc_transparency', true), '') <> 'off';
$$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 2. THE LOG: one line per change of a key
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create table if not exists public.pqc_log261 (
  seq      bigint primary key check (seq > 0),
  kind     text not null check (kind in ('key.active', 'key.replaced', 'key.revoked')),
  key_id   uuid not null,
  addr256  text not null check (addr256 ~ '^[0-9a-f]{64}$'),
  ver      integer not null check (ver > 0),
  fp       text not null check (fp ~ '^[0-9a-f]{64}$'),
  key256   text not null check (key256 ~ '^[0-9a-f]{64}$'),
  key512   text not null check (key512 ~ '^[0-9a-f]{128}$'),
  prev256  text not null check (prev256 ~ '^[0-9a-f]{64}$'),
  h256     text not null unique check (h256 ~ '^[0-9a-f]{64}$'),
  prev512  text not null check (prev512 ~ '^[0-9a-f]{128}$'),
  h512     text not null unique check (h512 ~ '^[0-9a-f]{128}$'),
  at       timestamptz not null,
  constraint pqc_log261_one_ver unique (addr256, ver),
  constraint pqc_log261_one_event unique (key_id, kind)
);
create index if not exists pqc_log261_addr on public.pqc_log261 (addr256, ver desc);

create table if not exists public.pqc_log_heads261 (
  tree_size  bigint primary key check (tree_size > 0),
  root       text not null check (root ~ '^[0-9a-f]{64}$'),
  last512    text not null check (last512 ~ '^[0-9a-f]{128}$'),
  head512    text not null check (head512 ~ '^[0-9a-f]{128}$'),
  sig        text not null,
  kid        text not null check (kid ~ '^[0-9a-f]{16}$'),
  sig_ts     bigint not null check (sig_ts > 0),
  prev_size  bigint not null check (prev_size >= 0),
  ledger_seq bigint not null unique check (ledger_seq > 0),
  at         timestamptz not null default clock_timestamp(),
  constraint pqc_log_heads261_grows check (prev_size < tree_size)
);

-- a revoke must never wait for the log: if a line could not be written the key is ended all the same and the gap is kept here until pqc_log_catchup261 fills it
create table if not exists public.pqc_log_gaps261 (
  id        bigint generated always as identity primary key,
  key_id    uuid not null,
  kind      text not null check (kind in ('key.replaced', 'key.revoked')),
  fault     text not null check (length(fault) between 1 and 300),
  at        timestamptz not null default clock_timestamp(),
  filled_at timestamptz
);

create table if not exists public.pqc_watch_alerts261 (
  id         uuid primary key default gen_random_uuid(),
  org_id     uuid not null,
  address_id uuid not null,
  owner_id   uuid not null,
  seen_fp    text not null check (seen_fp ~ '^[0-9a-f]{64}$'),
  world_fp   text not null check (world_fp = 'none' or world_fp ~ '^[0-9a-f]{64}$'),
  world_ver  integer not null check (world_ver >= 0),
  at         timestamptz not null default clock_timestamp(),
  answer     text check (answer in ('it_was_me', 'not_me')),
  answered_at timestamptz,
  constraint pqc_watch_alerts261_once unique (address_id, seen_fp, world_fp, world_ver),
  constraint pqc_watch_alerts261_answer check ((answer is null) = (answered_at is null)),
  constraint pqc_watch_alerts261_differs check (seen_fp <> world_fp)
);
create index if not exists pqc_watch_alerts261_open on public.pqc_watch_alerts261 (address_id) where answer is null;

do $rls$
declare t text;
begin
  foreach t in array array['pqc_log261', 'pqc_log_heads261', 'pqc_log_gaps261', 'pqc_watch_alerts261'] loop
    execute format('alter table public.%I enable row level security', t);
    execute format('alter table public.%I force row level security', t);
    if not exists (select 1 from pg_policy p where p.polrelid = ('public.' || t)::regclass and p.polname = t || '_deny_client') then
      execute format('create policy %I on public.%I as restrictive for all to anon, authenticated using (false) with check (false)', t || '_deny_client', t);
    end if;
    if not exists (select 1 from pg_policy p where p.polrelid = ('public.' || t)::regclass and p.polname = t || '_service_read') then
      execute format('create policy %I on public.%I for select to service_role using (true)', t || '_service_read', t);
    end if;
    execute format('revoke all on public.%I from public, anon, authenticated', t);
    execute format('revoke insert, update, delete, truncate, references, trigger on public.%I from service_role', t);
    execute format('grant select on public.%I to service_role', t);
  end loop;
end
$rls$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 3. THE PURE TEXTS: what is hashed and what is signed (the browser and the engine build the same bytes)
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.pqc_log_text261(p_seq bigint, p_kind text, p_addr256 text, p_ver integer, p_fp text, p_key256 text, p_key512 text, p_at timestamptz) returns text
language sql immutable set search_path = public, pg_temp as $$
  select 'anexo-mail-key-log-v1' || E'\n' || p_seq || E'\n' || p_kind || E'\n' || p_addr256 || E'\n' || p_ver || E'\n' || p_fp || E'\n' || p_key256 || E'\n' || p_key512 || E'\n'
         || floor(extract(epoch from p_at) * 1000)::bigint;
$$;
create or replace function public.pqc_head_text261(p_size bigint, p_root text, p_last512 text) returns text
language sql immutable set search_path = public, pg_temp as $$
  select 'anexo-mail-key-log-head-v1' || E'\n' || p_size || E'\n' || p_root || E'\n' || p_last512;
$$;
create or replace function public.pqc_leaves261(p_size bigint) returns text[]
language sql stable security definer set search_path = public, pg_temp as $$
  select coalesce(array_agg(l.h256 order by l.seq), '{}') from public.pqc_log261 l where l.seq <= p_size;
$$;
-- the short code two people read to each other: the same for both sides, twelve groups of five digits from SHA-512 of the two fingerprints in order
create or replace function public.pqc_contact_code261(p_a text, p_b text) returns text
language plpgsql immutable set search_path = public, pg_temp as $$
declare h bytea; lo text := lower(coalesce(p_a, '')); hi text := lower(coalesce(p_b, '')); x text; g text[] := '{}'; v bigint; i integer; j integer;
begin
  if lo !~ '^[0-9a-f]{64}$' or hi !~ '^[0-9a-f]{64}$' or lo = hi then return null; end if;
  if (lo collate "C") > (hi collate "C") then x := lo; lo := hi; hi := x; end if;
  h := sha512(convert_to('anexo-contact-code-v1' || E'\n' || lo || E'\n' || hi, 'UTF8'));
  for i in 0..11 loop
    v := 0;
    for j in 0..4 loop v := v * 256 + get_byte(h, i * 5 + j); end loop;
    g := g || lpad((v % 100000)::text, 5, '0');
  end loop;
  return array_to_string(g, ' ');
end;
$$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 4. THE WALLS: append-only; written only through a door; ENABLE ALWAYS
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.pqc_log_guard261() returns trigger
language plpgsql security definer set search_path = public, pg_temp as $$
declare door text := coalesce(current_setting('anexo.e261_door', true), ''); last_ record; v_ver integer;
begin
  if tg_op <> 'INSERT' then raise exception 'E261: the key log is append-only (% refused)', tg_op using errcode = '42501'; end if;
  if door <> 'log' then raise exception 'E261: a log line is written only by the key directory itself' using errcode = '42501'; end if;
  select l.seq, l.h256, l.h512 into last_ from public.pqc_log261 l order by l.seq desc limit 1;
  if new.seq <> coalesce(last_.seq, 0) + 1 then raise exception 'E261: the log has no gaps (seq %)', new.seq using errcode = '42501'; end if;
  if new.prev256 <> coalesce(last_.h256, repeat('0', 64)) or new.prev512 <> coalesce(last_.h512, repeat('0', 128)) then
    raise exception 'E261: the line does not continue the chain' using errcode = '42501';
  end if;
  select coalesce(max(l.ver), 0) into v_ver from public.pqc_log261 l where l.addr256 = new.addr256;
  if new.ver <> v_ver + 1 then raise exception 'E261: the version of an address grows by one' using errcode = '42501'; end if;
  if new.h256 <> encode(sha256(convert_to(new.prev256 || E'\n' || public.pqc_log_text261(new.seq, new.kind, new.addr256, new.ver, new.fp, new.key256, new.key512, new.at), 'UTF8')), 'hex')
     or new.h512 <> encode(sha512(convert_to(new.prev512 || E'\n' || public.pqc_log_text261(new.seq, new.kind, new.addr256, new.ver, new.fp, new.key256, new.key512, new.at), 'UTF8')), 'hex') then
    raise exception 'E261: the hashes are not the hashes of this line' using errcode = '42501';
  end if;
  return new;
end;
$$;
create or replace function public.pqc_heads_guard261() returns trigger
language plpgsql security definer set search_path = public, pg_temp as $$
begin
  if tg_op <> 'INSERT' then raise exception 'E261: a signed head is never changed or removed' using errcode = '42501'; end if;
  if coalesce(current_setting('anexo.e261_door', true), '') <> 'head' then raise exception 'E261: a head is stored only through pqc_log_head_store261' using errcode = '42501'; end if;
  return new;
end;
$$;
create or replace function public.pqc_watch_guard261() returns trigger
language plpgsql security definer set search_path = public, pg_temp as $$
declare door text := coalesce(current_setting('anexo.e261_door', true), '');
begin
  if tg_op in ('DELETE', 'TRUNCATE') then raise exception 'E261: an alert or a gap is never removed' using errcode = '42501'; end if;
  if tg_op = 'INSERT' then
    if door not in ('watch', 'gap') then raise exception 'E261: written only through its door' using errcode = '42501'; end if;
    return new;
  end if;
  if tg_table_name = 'pqc_watch_alerts261' then
    if door <> 'answer' or old.answer is not null then raise exception 'E261: an alert is answered once, through its door' using errcode = '42501'; end if;
    if (to_jsonb(new) - 'answer' - 'answered_at') <> (to_jsonb(old) - 'answer' - 'answered_at') then raise exception 'E261: only the answer may be written' using errcode = '42501'; end if;
  else
    if door <> 'catchup' or old.filled_at is not null then raise exception 'E261: a gap is filled once, through its door' using errcode = '42501'; end if;
    if (to_jsonb(new) - 'filled_at') <> (to_jsonb(old) - 'filled_at') then raise exception 'E261: only the filled time may be written' using errcode = '42501'; end if;
  end if;
  return new;
end;
$$;
do $trg$
declare r record;
begin
  for r in select * from (values ('pqc_log261', 'pqc_log_guard261'), ('pqc_log_heads261', 'pqc_heads_guard261'), ('pqc_log_gaps261', 'pqc_watch_guard261'),
                                 ('pqc_watch_alerts261', 'pqc_watch_guard261')) v(t, f) loop
    execute format('create or replace trigger %I before insert or update or delete on public.%I for each row execute function public.%I()', r.t || '_wall', r.t, r.f);
    execute format('create or replace trigger %I before truncate on public.%I for each statement execute function public.%I()', r.t || '_trunc', r.t, r.f);
    execute format('alter table public.%I enable always trigger %I', r.t, r.t || '_wall');
    execute format('alter table public.%I enable always trigger %I', r.t, r.t || '_trunc');
  end loop;
end
$trg$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 5. THE UPDATE OPERATION: the log is fed by the key table itself, in the same transaction
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.pqc_log_append261(p_kind text, k public.pqc_keys260) returns bigint
language plpgsql volatile security definer set search_path = public, pg_temp as $$
declare last_ record; v_seq bigint; v_ver integer; v_at timestamptz := clock_timestamp(); t text; p256 text; p512 text; old_door text := coalesce(current_setting('anexo.e261_door', true), '');
begin
  perform pg_advisory_xact_lock(hashtextextended('pqc_log261', 0));
  if exists (select 1 from public.pqc_log261 l where l.key_id = k.id and l.kind = p_kind) then
    return (select l.seq from public.pqc_log261 l where l.key_id = k.id and l.kind = p_kind);
  end if;
  select l.seq, l.h256, l.h512 into last_ from public.pqc_log261 l order by l.seq desc limit 1;
  v_seq := coalesce(last_.seq, 0) + 1; p256 := coalesce(last_.h256, repeat('0', 64)); p512 := coalesce(last_.h512, repeat('0', 128));
  select coalesce(max(l.ver), 0) + 1 into v_ver from public.pqc_log261 l where l.addr256 = k.addr256;
  t := public.pqc_log_text261(v_seq, p_kind, k.addr256, v_ver, k.fp, k.key256, k.key512, v_at);
  perform set_config('anexo.e261_door', 'log', true);
  insert into public.pqc_log261 (seq, kind, key_id, addr256, ver, fp, key256, key512, prev256, h256, prev512, h512, at)
  values (v_seq, p_kind, k.id, k.addr256, v_ver, k.fp, k.key256, k.key512, p256, encode(sha256(convert_to(p256 || E'\n' || t, 'UTF8')), 'hex'),
          p512, encode(sha512(convert_to(p512 || E'\n' || t, 'UTF8')), 'hex'), v_at);
  perform set_config('anexo.e261_door', old_door, true);
  return v_seq;
end;
$$;

create or replace function public.pqc_log_feed261() returns trigger
language plpgsql volatile security definer set search_path = public, pg_temp as $$
declare why text; o public.pqc_keys260;
begin
  if tg_op = 'INSERT' then
    -- LOOPHOLE FIX (review 22 Dec 20:1x): an older key of the SAME address whose end line is still a gap gets that line FIRST; otherwise a later catch-up would write
    -- the old end line after this key's active line and the newest line of the address would no longer be this key (it would be refused, fail closed, but blocked).
    for o in select x.* from public.pqc_keys260 x
              where x.addr256 = new.addr256 and x.id <> new.id and x.state in ('replaced', 'revoked')
                and not exists (select 1 from public.pqc_log261 l where l.key_id = x.id and l.kind = 'key.' || x.state)
              order by x.ledger_seq loop
      if not exists (select 1 from public.pqc_log261 l where l.key_id = o.id and l.kind = 'key.active') then perform public.pqc_log_append261('key.active', o); end if;
      perform public.pqc_log_append261('key.' || o.state, o);
      perform set_config('anexo.e261_door', 'catchup', true);
      update public.pqc_log_gaps261 g set filled_at = clock_timestamp() where g.filled_at is null and g.key_id = o.id;
      perform set_config('anexo.e261_door', '', true);
    end loop;
    -- a new key that can not be logged is not published at all (a key outside the log would never be served)
    perform public.pqc_log_append261('key.active', new);
    return null;
  end if;
  if old.state = 'active' and new.state in ('replaced', 'revoked') then
    begin
      perform public.pqc_log_append261('key.' || new.state, new);
    exception when others then
      -- a revoke is never held back by the log; the key is ended, the gap is kept and filled later
      why := left(coalesce(nullif(sqlerrm, ''), 'unknown'), 300);
      perform set_config('anexo.e261_door', 'gap', true);
      insert into public.pqc_log_gaps261 (key_id, kind, fault) values (new.id, 'key.' || new.state, why);
      perform set_config('anexo.e261_door', '', true);
    end;
  end if;
  return null;
end;
$$;
create or replace trigger pqc_log_feed261 after insert or update on public.pqc_keys260 for each row execute function public.pqc_log_feed261();
alter table public.pqc_keys260 enable always trigger pqc_log_feed261;

-- fills what is missing: keys published before E261, and gaps. DRY RUN by default. Order = the order of the E225 lines; an ended key gets its two lines.
create or replace function public.pqc_log_catchup261(p_apply boolean default false) returns jsonb
language plpgsql volatile security definer set search_path = public, pg_temp as $$
declare k public.pqc_keys260; n integer := 0; g integer := 0;
begin
  for k in select x.* from public.pqc_keys260 x
            where not exists (select 1 from public.pqc_log261 l where l.key_id = x.id and l.kind = 'key.active')
               or (x.state <> 'active' and not exists (select 1 from public.pqc_log261 l where l.key_id = x.id and l.kind = 'key.' || x.state))
            order by x.ledger_seq loop
    n := n + 1;
    if p_apply then
      perform public.pqc_log_append261('key.active', k);
      if k.state <> 'active' then perform public.pqc_log_append261('key.' || k.state, k); end if;
    end if;
  end loop;
  if p_apply then
    perform set_config('anexo.e261_door', 'catchup', true);
    update public.pqc_log_gaps261 x set filled_at = clock_timestamp()
     where x.filled_at is null and exists (select 1 from public.pqc_log261 l where l.key_id = x.key_id and l.kind = x.kind);
    get diagnostics g = row_count;
    perform set_config('anexo.e261_door', '', true);
  end if;
  return jsonb_build_object('ok', true, 'applied', p_apply, 'keys', n, 'gaps_filled', g);
end;
$$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 6. THE SIGNED HEAD: the engine signs, the database is the judge
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.pqc_log_head_next261() returns jsonb
language plpgsql stable security definer set search_path = public, pg_temp as $$
declare n bigint; h5 text; rt text; top bigint;
begin
  select l.seq, l.h512 into n, h5 from public.pqc_log261 l order by l.seq desc limit 1;
  if n is null then return jsonb_build_object('ok', false, 'reason', 'empty'); end if;
  select max(h.tree_size) into top from public.pqc_log_heads261 h;
  if top = n then return jsonb_build_object('ok', false, 'reason', 'already_signed', 'tree_size', n); end if;
  rt := public.calendar_record_mth249(public.pqc_leaves261(n));
  return jsonb_build_object('ok', true, 'tree_size', n, 'root', rt, 'last512', h5, 'text', public.pqc_head_text261(n, rt, h5), 'path', '/mail-key-log-head');
end;
$$;

create or replace function public.pqc_log_head_store261(p_size bigint, p_root text, p_last512 text, p_sig text) returns jsonb
language plpgsql volatile security definer set search_path = public, pg_temp as $$
declare v512 text; top record; v_kid text; v_ts bigint; h5 text; seq bigint;
begin
  if p_size is null or p_size < 1 then return jsonb_build_object('ok', false, 'reason', 'bad_head'); end if;
  if not coalesce(public.org_domain_sig_shape243(p_sig), false) then return jsonb_build_object('ok', false, 'reason', 'bad_signature_shape'); end if;
  v_kid := split_part(p_sig, '.', 2); v_ts := split_part(p_sig, '.', 3)::bigint;
  if split_part(p_sig, '.', 3) ~ '^0' or v_ts > extract(epoch from clock_timestamp())::bigint + 300 then return jsonb_build_object('ok', false, 'reason', 'signature_from_future'); end if;
  if exists (select 1 from public.company_head_keys258 k where k.kid = v_kid and k.state = 'retired') then return jsonb_build_object('ok', false, 'reason', 'key_retired'); end if;
  perform pg_advisory_xact_lock(hashtextextended('pqc_log261', 0));
  select l.h512 into v512 from public.pqc_log261 l where l.seq = p_size;
  if v512 is null then return jsonb_build_object('ok', false, 'reason', 'size_not_real'); end if;
  if p_last512 is distinct from v512 then return jsonb_build_object('ok', false, 'reason', 'sha512_differs'); end if;
  if p_root is distinct from public.calendar_record_mth249(public.pqc_leaves261(p_size)) then return jsonb_build_object('ok', false, 'reason', 'root_differs'); end if;
  select h.tree_size, h.sig_ts into top from public.pqc_log_heads261 h order by h.tree_size desc limit 1;
  if top.tree_size = p_size then return jsonb_build_object('ok', true, 'unchanged', true, 'tree_size', p_size); end if;
  if top.tree_size > p_size then return jsonb_build_object('ok', false, 'reason', 'head_goes_back'); end if;
  if top.sig_ts is not null and v_ts < top.sig_ts - 300 then return jsonb_build_object('ok', false, 'reason', 'time_goes_back'); end if;
  h5 := encode(sha512(convert_to(public.pqc_head_text261(p_size, p_root, p_last512), 'UTF8')), 'hex');
  -- the same head on the second chain: one that shows different logs to different people would have to forge the system ledger too
  seq := public.org_ledger_append225('pqc.log.head', 'E261', jsonb_build_object('size', p_size, 'root', p_root, 'head512', h5, 'kid', v_kid,
           'sig512', encode(sha512(convert_to(p_sig, 'UTF8')), 'hex')));
  perform set_config('anexo.e261_door', 'head', true);
  insert into public.pqc_log_heads261 (tree_size, root, last512, head512, sig, kid, sig_ts, prev_size, ledger_seq)
  values (p_size, p_root, p_last512, h5, p_sig, v_kid, v_ts, coalesce(top.tree_size, 0), seq);
  perform set_config('anexo.e261_door', '', true);
  return jsonb_build_object('ok', true, 'unchanged', false, 'tree_size', p_size, 'ledger_seq', seq);
end;
$$;

-- one line with everything a device needs to check it alone: the text, both hashes, the inclusion proof and the signed head
create or replace function public.pqc_line_proof261(p_seq bigint) returns jsonb
language plpgsql stable security definer set search_path = public, pg_temp as $$
declare l public.pqc_log261; h public.pqc_log_heads261;
begin
  select * into l from public.pqc_log261 x where x.seq = p_seq;
  if l.seq is null then return null; end if;
  select * into h from public.pqc_log_heads261 x where x.tree_size >= p_seq order by x.tree_size desc limit 1;
  return jsonb_build_object('seq', l.seq, 'index', l.seq - 1, 'kind', l.kind, 'addr256', l.addr256, 'ver', l.ver, 'fp', l.fp, 'key256', l.key256, 'key512', l.key512,
    'text', public.pqc_log_text261(l.seq, l.kind, l.addr256, l.ver, l.fp, l.key256, l.key512, l.at), 'prev256', l.prev256, 'h256', l.h256, 'prev512', l.prev512, 'h512', l.h512,
    'path', case when h.tree_size is not null then to_jsonb(public.calendar_record_path249(public.pqc_leaves261(h.tree_size), (l.seq - 1)::integer)) end,
    'head', case when h.tree_size is not null then jsonb_build_object('tree_size', h.tree_size, 'root', h.root, 'last512', h.last512, 'head512', h.head512, 'sig', h.sig, 'kid', h.kid,
              'nonce', substr(h.root, 1, 32), 'path', '/mail-key-log-head', 'text', public.pqc_head_text261(h.tree_size, h.root, h.last512), 'ledger_seq', h.ledger_seq) end);
end;
$$;

-- the device is a witness: from the head it kept to a newer one (RFC 9162 consistency proof)
create or replace function public.pqc_log_consistency261(p_first bigint, p_second bigint default null) returns jsonb
language plpgsql stable security definer set search_path = public, pg_temp as $$
declare h public.pqc_log_heads261; lv text[]; r1 text;
begin
  if p_first is null or p_first < 1 then return jsonb_build_object('ok', false, 'reason', 'bad_size'); end if;
  select * into h from public.pqc_log_heads261 x where p_second is null or x.tree_size = p_second order by x.tree_size desc limit 1;
  if h.tree_size is null then return jsonb_build_object('ok', false, 'reason', 'not_signed_yet'); end if;
  if p_first > h.tree_size then return jsonb_build_object('ok', false, 'reason', 'log_is_shorter', 'tree_size', h.tree_size); end if;
  lv := public.pqc_leaves261(h.tree_size);
  r1 := public.calendar_record_mth249(lv[1:p_first::integer]);
  return jsonb_build_object('ok', true, 'same', p_first = h.tree_size, 'first', p_first, 'second', h.tree_size, 'first_root', r1, 'second_root', h.root,
    'proof', case when p_first = h.tree_size then '[]'::jsonb else to_jsonb(public.calendar_record_cons249(lv, p_first::integer, true)) end);
end;
$$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 7. THE SEARCH OPERATION: a fresh answer for a sender (his word: closed at once, two minutes at most)
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- E260 decides whether there is a key; here the log must agree, and the answer gets its time and its life. Every refusal is the same not_found.
create or replace function public.pqc_key_fresh261(p_address text) returns jsonb
language plpgsql stable security definer set search_path = public, pg_temp as $$
declare a jsonb; k record; l record; pol jsonb; now_s bigint := floor(extract(epoch from clock_timestamp()))::bigint; life integer;
begin
  if not public.pqc_enabled261() then return jsonb_build_object('ok', false, 'reason', 'off', 'as_of', now_s, 'max_age_s', 0); end if;
  a := public.pqc_key_lookup260(p_address);
  if (a ->> 'ok')::boolean is not true then return a || jsonb_build_object('as_of', now_s, 'max_age_s', 0); end if;
  select x.org_id, x.id into k from public.pqc_keys260 x where x.addr256 = public.pqc_addr256_260(p_address) and x.state = 'active';
  pol := public.pqc_policy261(k.org_id);
  select x.* into l from public.pqc_log261 x where x.addr256 = public.pqc_addr256_260(p_address) order by x.ver desc limit 1;
  if pol is null or l.seq is null or l.kind <> 'key.active' or l.key_id <> k.id or l.fp <> a ->> 'fp' or l.key512 <> a ->> 'key512' then
    return jsonb_build_object('ok', false, 'reason', 'not_found', 'as_of', now_s, 'max_age_s', 0);
  end if;
  life := greatest(1, least((pol ->> 'answer_life_s')::integer, public.pqc_life_cap261()));
  return a || jsonb_build_object('ver', l.ver, 'as_of', now_s, 'max_age_s', life, 'expires', now_s + life, 'line', public.pqc_line_proof261(l.seq));
end;
$$;

-- asked again right before a mail leaves: is this exact key still the key of this address, this second? One word, nothing else.
create or replace function public.pqc_key_still261(p_address text, p_fp text) returns jsonb
language plpgsql stable security definer set search_path = public, pg_temp as $$
declare a jsonb := public.pqc_key_lookup260(p_address); now_s bigint := floor(extract(epoch from clock_timestamp()))::bigint;
begin
  return jsonb_build_object('ok', true, 'still', public.pqc_enabled261() and coalesce((a ->> 'ok')::boolean, false) and a ->> 'fp' = lower(coalesce(p_fp, ''))
    and coalesce((select l.kind = 'key.active' and l.fp = a ->> 'fp' from public.pqc_log261 l where l.addr256 = public.pqc_addr256_260(p_address) order by l.ver desc limit 1), false),
    'as_of', now_s, 'max_age_s', 1);
end;
$$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 8. THE MONITOR OPERATION: key watch of the owner's device
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.pqc_watch_ok261(p_org uuid, p_actor uuid, p_address_id uuid) returns boolean
language sql stable security definer set search_path = public, pg_temp as $$
  select exists (select 1 from public.org_addresses a where a.id = p_address_id and a.org_id = p_org and coalesce(a.active, false) and a.kind = 'mailbox'
                    and (a.owner_user_id = p_actor or public.company_manager257(p_org, p_actor)));
$$;
create or replace function public.pqc_watch261(p_org uuid, p_actor uuid, p_address_id uuid, p_seen_fp text default null) returns jsonb
language plpgsql volatile security definer set search_path = public, pg_temp as $$
declare a record; pol jsonb; k record; l record; v_world text; seen text := lower(btrim(coalesce(p_seen_fp, ''))); open_ jsonb; now_s bigint := floor(extract(epoch from clock_timestamp()))::bigint;
begin
  if p_org is null or p_actor is null or p_address_id is null then return jsonb_build_object('ok', false, 'reason', 'bad_request'); end if;
  if not public.pqc_enabled261() then return jsonb_build_object('ok', false, 'reason', 'off'); end if;
  if not public.pqc_watch_ok261(p_org, p_actor, p_address_id) then return jsonb_build_object('ok', false, 'reason', 'not_allowed'); end if;
  pol := public.pqc_policy261(p_org);
  if pol is null then return jsonb_build_object('ok', false, 'reason', 'plan_not_entitled'); end if;
  if seen <> '' and seen !~ '^[0-9a-f]{64}$' then return jsonb_build_object('ok', false, 'reason', 'bad_fingerprint'); end if;
  select x.address, x.owner_user_id into a from public.org_addresses x where x.id = p_address_id;
  select x.id, x.fp into k from public.pqc_keys260 x where x.address_id = p_address_id and x.state = 'active';
  select x.* into l from public.pqc_log261 x where x.addr256 = public.pqc_addr256_260(a.address) order by x.ver desc limit 1;
  v_world := coalesce(k.fp, 'none');
  -- the alert is kept once per difference, for the OWNER's own device only (a manager looking is not a witness of the owner's key)
  if seen <> '' and seen <> v_world and a.owner_user_id = p_actor then
    perform set_config('anexo.e261_door', 'watch', true);
    insert into public.pqc_watch_alerts261 (org_id, address_id, owner_id, seen_fp, world_fp, world_ver)
    values (p_org, p_address_id, p_actor, seen, v_world, coalesce(l.ver, 0)) on conflict on constraint pqc_watch_alerts261_once do nothing;
    perform set_config('anexo.e261_door', '', true);
  end if;
  select coalesce(jsonb_agg(jsonb_build_object('id', x.id, 'seen_fp', x.seen_fp, 'world_fp', x.world_fp, 'at', x.at) order by x.at desc), '[]'::jsonb) into open_
    from public.pqc_watch_alerts261 x where x.address_id = p_address_id and x.answer is null;
  return jsonb_build_object('ok', true, 'plan', pol ->> 'plan', 'advised_strength', pol ->> 'advised_strength', 'address', a.address, 'mine', a.owner_user_id = p_actor,
    'world_fp', v_world, 'key_id', k.id, 'ver', coalesce(l.ver, 0), 'as_of', now_s, 'matches', case when seen = '' then null else seen = v_world end, 'alerts', open_,
    'log_agrees', case when k.id is null then l.seq is null or l.kind <> 'key.active' else l.kind = 'key.active' and l.key_id = k.id end,
    'line', case when l.seq is not null then public.pqc_line_proof261(l.seq) end,
    'history', coalesce((select jsonb_agg(jsonb_build_object('ver', x.ver, 'kind', x.kind, 'fp', x.fp, 'seq', x.seq, 'at', x.at,
                                   'reason', case when x.kind = 'key.revoked' then (select y.end_reason from public.pqc_keys260 y where y.id = x.key_id) end) order by x.ver desc)
                          from (select z.* from public.pqc_log261 z where z.addr256 = public.pqc_addr256_260(a.address) order by z.ver desc limit (pol ->> 'history_lines')::integer) x), '[]'::jsonb));
end;
$$;

create or replace function public.pqc_watch_answer261(p_org uuid, p_actor uuid, p_alert uuid, p_answer text) returns jsonb
language plpgsql volatile security definer set search_path = public, pg_temp as $$
declare x public.pqc_watch_alerts261; seq bigint;
begin
  if p_org is null or p_actor is null or p_alert is null then return jsonb_build_object('ok', false, 'reason', 'bad_request'); end if;
  if p_answer is null or p_answer not in ('it_was_me', 'not_me') then return jsonb_build_object('ok', false, 'reason', 'bad_answer'); end if;
  select * into x from public.pqc_watch_alerts261 y where y.id = p_alert for update;
  -- only the owner whose device raised it; everyone else gets the answer of a stranger
  if x.id is null or x.org_id <> p_org or x.owner_id <> p_actor or not public.pqc_watch_ok261(p_org, p_actor, x.address_id) then return jsonb_build_object('ok', false, 'reason', 'not_allowed'); end if;
  if x.answer is not null then return jsonb_build_object('ok', true, 'unchanged', true, 'answer', x.answer); end if;
  seq := public.org_ledger_append225('pqc.watch.answer', 'E261', jsonb_build_object('org256', encode(sha256(convert_to(p_org::text, 'UTF8')), 'hex'), 'alert', x.id, 'answer', p_answer,
           'seen_fp', x.seen_fp, 'world_fp', x.world_fp));
  perform set_config('anexo.e261_door', 'answer', true);
  update public.pqc_watch_alerts261 set answer = p_answer, answered_at = clock_timestamp() where id = x.id;
  perform set_config('anexo.e261_door', '', true);
  return jsonb_build_object('ok', true, 'unchanged', false, 'answer', p_answer, 'ledger_seq', seq);
end;
$$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 9. DATED FACTS AND COUNTS (numbers only, never an address)
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.pqc_country_dates261() returns table (country text, year integer, note text)
language sql immutable set search_path = public, pg_temp as $$
  select * from (values ('Australia', 2030, 'move to post-quantum by this year'), ('European Union', 2026, 'national road maps start'), ('South Korea', 2035, 'move to post-quantum by this year'))
    v(country, year, note);  -- the GSMA page read on 22 Dec 2026; a fact with a date, checked again before it is shown to a customer
$$;
create or replace function public.pqc_agility261() returns jsonb
language sql stable security definer set search_path = public, pg_temp as $$
  select jsonb_build_object('standard', count(*) filter (where k.primary_alg = 30), 'highest', count(*) filter (where k.primary_alg = 31),
    'log_lines', (select count(*) from public.pqc_log261), 'signed_heads', (select count(*) from public.pqc_log_heads261),
    'unsigned_lines', (select count(*) from public.pqc_log261) - coalesce((select max(h.tree_size) from public.pqc_log_heads261 h), 0),
    'open_alerts', (select count(*) from public.pqc_watch_alerts261 w where w.answer is null), 'open_gaps', (select count(*) from public.pqc_log_gaps261 g where g.filled_at is null),
    'first_country_year', (select min(c.year) from public.pqc_country_dates261() c where c.year >= extract(year from now())))
    from public.pqc_keys260 k where k.state = 'active';
$$;
create or replace function public.pqc_words261(p_reason text) returns text
language sql immutable set search_path = public, pg_temp as $$
  select case p_reason
    when 'plan_not_entitled' then 'Post-quantum mail keys are part of Business Premium and Business Max.'
    when 'not_allowed' then 'Only the owner of this mailbox or a company admin can do this.'
    when 'not_found' then 'No key was found for this address.'
    when 'not_signed_yet' then 'The record is being signed. Please try again in a moment.'
    when 'log_is_shorter' then 'The record on the server is shorter than the one this device saw before. No tick is shown. Write to resolved@anexomail.com'
    when 'off' then 'This is paused for a moment. Please try again later.'
    else 'This could not be checked. Please try again.' end;
$$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 10. CENSUS, SELF-AUDIT, WALL CENSUS, DDL GUARD
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.pqc_log_drift261() returns table (subject text, problem text)
language plpgsql stable security definer set search_path = public, pg_temp as $$
declare l record; p256 text := repeat('0', 64); p512 text := repeat('0', 128); n bigint := 0; t text; k record; h record; led record;
begin
  for l in select * from public.pqc_log261 x order by x.seq loop
    n := n + 1; t := public.pqc_log_text261(l.seq, l.kind, l.addr256, l.ver, l.fp, l.key256, l.key512, l.at);
    if l.seq <> n then subject := 'line ' || l.seq; problem := 'gap_in_the_log'; return next; n := l.seq; end if;
    if l.prev256 <> p256 or l.prev512 <> p512 then subject := 'line ' || l.seq; problem := 'chain_broken'; return next; end if;
    if l.h256 <> encode(sha256(convert_to(l.prev256 || E'\n' || t, 'UTF8')), 'hex') then subject := 'line ' || l.seq; problem := 'sha256_differs'; return next; end if;
    if l.h512 <> encode(sha512(convert_to(l.prev512 || E'\n' || t, 'UTF8')), 'hex') then subject := 'line ' || l.seq; problem := 'sha512_differs'; return next; end if;
    p256 := l.h256; p512 := l.h512;
  end loop;
  for k in select x.id, x.state, x.fp, x.key512, x.addr256 from public.pqc_keys260 x loop
    if not exists (select 1 from public.pqc_log261 x where x.key_id = k.id and x.kind = 'key.active' and x.fp = k.fp and x.key512 = k.key512 and x.addr256 = k.addr256) then
      subject := 'key ' || k.id; problem := 'published_key_not_in_the_log'; return next; end if;
    if k.state <> 'active' and not exists (select 1 from public.pqc_log261 x where x.key_id = k.id and x.kind = 'key.' || k.state) then
      subject := 'key ' || k.id; problem := 'ended_key_not_in_the_log'; return next; end if;
    if k.state = 'active' and exists (select 1 from public.pqc_log261 x where x.key_id = k.id and x.kind <> 'key.active') then
      subject := 'key ' || k.id; problem := 'log_says_ended_but_key_is_active'; return next; end if;
  end loop;
  for h in select * from public.pqc_log_heads261 loop
    if h.root is distinct from public.calendar_record_mth249(public.pqc_leaves261(h.tree_size)) then subject := 'head ' || h.tree_size; problem := 'root_differs'; return next; end if;
    if h.head512 is distinct from encode(sha512(convert_to(public.pqc_head_text261(h.tree_size, h.root, h.last512), 'UTF8')), 'hex') then subject := 'head ' || h.tree_size; problem := 'head_hash_differs'; return next; end if;
    select s.kind, s.payload into led from public.org_system_ledger225 s where s.seq = h.ledger_seq;
    if led.kind is distinct from 'pqc.log.head' or led.payload ->> 'head512' is distinct from h.head512 then subject := 'head ' || h.tree_size; problem := 'system_ledger_differs'; return next; end if;
  end loop;
end;
$$;

create or replace function public.pqc_log_audit261() returns table (item text, ok boolean)
language plpgsql stable security definer set search_path = public, pg_temp as $$
begin
  item := 'the log census is empty (chain, hashes, every key, every head, the second chain)'; ok := not exists (select 1 from public.pqc_log_drift261()); return next;
  item := 'the versions of an address have no gap';
  ok := not exists (select 1 from public.pqc_log261 l group by l.addr256 having max(l.ver) <> count(*)); return next;
  item := 'no address and no person in the log (only hashes)';
  ok := not exists (select 1 from public.pqc_log261 l where row_to_json(l)::text like '%@%') and not exists (select 1 from public.org_system_ledger225 s where s.kind in ('pqc.log.head', 'pqc.watch.answer')
        and s.payload::text like '%@%'); return next;
  item := 'no answer may live longer than two minutes, in either package';
  ok := public.pqc_life_cap261() = 120 and (public.pqc_policy_premium261() ->> 'answer_life_s')::int between 1 and 120 and (public.pqc_policy_max261() ->> 'answer_life_s')::int between 1 and 120; return next;
  item := 'the two package policies stay apart (each names only its own package)';
  ok := public.pqc_policy_premium261() ->> 'plan' = 'business_premium' and public.pqc_policy_max261() ->> 'plan' = 'business_max'; return next;
end;
$$;

create or replace function public.pqc_wall_drift261() returns table (item text)
language plpgsql stable security definer set search_path = public, pg_temp as $$
declare t text; r text; f text; pr text;
begin
  foreach t in array array['pqc_log261', 'pqc_log_heads261', 'pqc_log_gaps261', 'pqc_watch_alerts261'] loop
    foreach r in array array['select', 'insert', 'update', 'delete', 'truncate', 'references', 'trigger'] loop
      if has_table_privilege('anon', 'public.' || t, r) or has_table_privilege('authenticated', 'public.' || t, r) then item := t || ': client right ' || r; return next; end if;
      if r in ('insert', 'update', 'delete', 'truncate') and has_table_privilege('service_role', 'public.' || t, r) then item := t || ': the service role may ' || r || ' directly'; return next; end if;
    end loop;
    if not exists (select 1 from pg_class c where c.oid = ('public.' || t)::regclass and c.relrowsecurity and c.relforcerowsecurity) then item := t || ': row level security not forced'; return next; end if;
    if not exists (select 1 from pg_policy p where p.polrelid = ('public.' || t)::regclass and p.polname = t || '_deny_client' and not p.polpermissive) then item := t || ': deny policy missing'; return next; end if;
    if (select count(*) from pg_trigger g where g.tgrelid = ('public.' || t)::regclass and g.tgenabled = 'A' and g.tgname in (t || '_wall', t || '_trunc')) <> 2 then
      item := t || ': a wall trigger is missing or not ENABLE ALWAYS'; return next; end if;
  end loop;
  if not exists (select 1 from pg_trigger g where g.tgrelid = 'public.pqc_keys260'::regclass and g.tgname = 'pqc_log_feed261' and g.tgenabled = 'A') then
    item := 'the key table no longer feeds the log'; return next; end if;
  for f in select p.oid::regprocedure::text from pg_proc p join pg_namespace n on n.oid = p.pronamespace where n.nspname = 'public' and p.proname ~ '^pqc_.*261$' loop
    if has_function_privilege('anon', f, 'execute') or has_function_privilege('authenticated', f, 'execute') then item := 'a client role may run ' || f; return next; end if;
  end loop;
  select p.prosrc into pr from pg_proc p join pg_namespace n on n.oid = p.pronamespace where n.nspname = 'public' and p.proname = 'pqc_key_fresh261';
  if pr is null or pr not like '%pqc_key_lookup260%' or pr not like '%pqc_life_cap261%' or pr not like '%l.kind <> ''key.active''%' or pr not like '%pqc_policy261%' then
    item := 'the sender door lost the directory rule, the log rule, the package rule or the two minute cap'; return next; end if;
  select p.prosrc into pr from pg_proc p join pg_namespace n on n.oid = p.pronamespace where n.nspname = 'public' and p.proname = 'pqc_policy_premium261';
  if pr is null or pr like '%business_max%' then item := 'the Premium policy is mixed with Max'; return next; end if;
  select p.prosrc into pr from pg_proc p join pg_namespace n on n.oid = p.pronamespace where n.nspname = 'public' and p.proname = 'pqc_policy_max261';
  if pr is null or pr like '%business_premium%' then item := 'the Max policy is mixed with Premium'; return next; end if;
  if public.pqc_life_cap261() > 120 then item := 'an answer may live longer than two minutes'; return next; end if;
end;
$$;

do $acl$
declare f text;
begin
  for f in select p.oid::regprocedure::text from pg_proc p join pg_namespace n on n.oid = p.pronamespace where n.nspname = 'public' and p.proname ~ '^pqc_.*261$' loop
    execute 'revoke all on function ' || f || ' from public, anon, authenticated, service_role';
  end loop;
  foreach f in array array['pqc_key_fresh261(text)', 'pqc_key_still261(text,text)', 'pqc_watch261(uuid,uuid,uuid,text)', 'pqc_watch_answer261(uuid,uuid,uuid,text)', 'pqc_log_consistency261(bigint,bigint)',
                           'pqc_log_head_next261()', 'pqc_log_head_store261(bigint,text,text,text)', 'pqc_words261(text)', 'pqc_contact_code261(text,text)', 'pqc_agility261()', 'pqc_country_dates261()',
                           'pqc_log_drift261()', 'pqc_log_audit261()', 'pqc_wall_drift261()'] loop
    execute 'grant execute on function public.' || f || ' to service_role';
  end loop;
end
$acl$;

create or replace function public.pqc_log_ddl261() returns event_trigger
language plpgsql security definer set search_path = public, pg_temp as $$
declare r record; v text;
begin
  if coalesce(current_setting('anexo.e261_install', true), '') = 'on' then return; end if;
  if tg_event = 'sql_drop' then
    for r in select object_type, object_identity from pg_event_trigger_dropped_objects() loop
      if (r.object_type = 'table' and r.object_identity in ('public.pqc_log261', 'public.pqc_log_heads261', 'public.pqc_log_gaps261', 'public.pqc_watch_alerts261'))
         or (r.object_type = 'function' and r.object_identity ~ '^public\.pqc_[a-z_]+261\(') or (r.object_type = 'trigger' and r.object_identity ~ 'pqc_.*261') then
        raise exception 'E261 guard: % may not be dropped; disable the event trigger pqc_log_ddl261_drop on purpose first', r.object_identity using errcode = '42501';
      end if;
    end loop;
    return;
  end if;
  if to_regprocedure('public.pqc_wall_drift261()') is not null and to_regclass('public.pqc_watch_alerts261') is not null then
    select string_agg(d.item, '; ') into v from public.pqc_wall_drift261() d;
    if v is not null then raise exception 'E261 guard: this statement would open a wall of the key log (%); it is refused', v using errcode = '42501'; end if;
  end if;
end;
$$;
revoke all on function public.pqc_log_ddl261() from public, anon, authenticated, service_role;
do $et$
begin
  begin
    if not exists (select 1 from pg_event_trigger where evtname = 'pqc_log_ddl261') then
      create event trigger pqc_log_ddl261 on ddl_command_end when tag in ('GRANT', 'REVOKE', 'ALTER TABLE', 'CREATE POLICY', 'ALTER POLICY', 'DROP POLICY', 'CREATE TRIGGER', 'DROP TRIGGER',
        'CREATE FUNCTION', 'ALTER FUNCTION') execute function public.pqc_log_ddl261();
    end if;
    if not exists (select 1 from pg_event_trigger where evtname = 'pqc_log_ddl261_drop') then
      create event trigger pqc_log_ddl261_drop on sql_drop execute function public.pqc_log_ddl261();
    end if;
    execute 'alter event trigger pqc_log_ddl261 enable';
    execute 'alter event trigger pqc_log_ddl261_drop enable';
  exception when insufficient_privilege then
    raise notice 'E261: the database owner may not make event triggers here; the walls stand without the DDL guard (the census watches them)';
  end;
end
$et$;

-- the keys that were published before this file get their lines now (none is changed)
do $fill$ begin perform public.pqc_log_catchup261(true); end $fill$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 11. SELFTEST (every write undone with SQLSTATE P0E61)
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function pg_temp.e261_ok(p_ok boolean, p_what text) returns void language plpgsql as $$
begin
  if p_ok is not true then raise exception 'E261 selftest FAILED: %', p_what; end if;
end;
$$;
create or replace function pg_temp.e261_pkt(p_tag integer, p_body bytea) returns bytea language plpgsql as $$
begin
  return set_byte('\x00'::bytea, 0, 192 | p_tag) || '\xff'::bytea || int4send(length(p_body)) || p_body;
end;
$$;
create or replace function pg_temp.e261_key(p_addr text, p_prim integer, p_sub integer, p_time bigint, p_fill text) returns bytea language plpgsql as $$
declare s bytea := '\x06001b0a00000000'::bytea; b1 bytea; b2 bytea;
begin
  b1 := '\x06'::bytea || int4send(p_time::integer) || set_byte('\x00'::bytea, 0, p_prim) || int4send(public.pqc_alg_len260(p_prim)) || decode(repeat(p_fill, public.pqc_alg_len260(p_prim)), 'hex');
  b2 := '\x06'::bytea || int4send(p_time::integer) || set_byte('\x00'::bytea, 0, p_sub) || int4send(public.pqc_alg_len260(p_sub)) || decode(repeat('b2', public.pqc_alg_len260(p_sub)), 'hex');
  return pg_temp.e261_pkt(6, b1) || pg_temp.e261_pkt(2, s) || pg_temp.e261_pkt(13, convert_to('<' || p_addr || '>', 'UTF8')) || pg_temp.e261_pkt(2, s) || pg_temp.e261_pkt(14, b2) || pg_temp.e261_pkt(2, s);
end;
$$;
create or replace function pg_temp.e261_sig(p_ts bigint) returns text language sql as $$
  select 'v1.' || repeat('a', 16) || '.' || p_ts || '.' || repeat('A', 86) || '.' || repeat('B', 4412);
$$;
do $test$
declare t bigint := extract(epoch from now())::bigint - 100; tag text := substr(replace(gen_random_uuid()::text, '-', ''), 1, 10); addr text; addr2 text; k1 bytea; k2 bytea; j jsonb; n jsonb; seeded boolean := true; gk uuid;
        owner_ uuid := gen_random_uuid(); member_ uuid := gen_random_uuid(); stranger_ uuid := gen_random_uuid(); o1 uuid := gen_random_uuid(); o2 uuid := gen_random_uuid(); d1 uuid := gen_random_uuid();
        a1 uuid := gen_random_uuid(); a2 uuid := gen_random_uuid(); fp1 text; fp2 text; s0 bigint; s1 bigint; refused boolean; al uuid; ln jsonb; x text; id1 uuid; id2 uuid;
begin
  -- the pure part
  perform pg_temp.e261_ok(public.pqc_contact_code261(repeat('a1', 32), repeat('b2', 32)) = public.pqc_contact_code261(repeat('B2', 32), repeat('a1', 32))
                          and public.pqc_contact_code261(repeat('a1', 32), repeat('b2', 32)) ~ '^([0-9]{5} ){11}[0-9]{5}$', 'the contact code is the same on both sides, twelve groups of five digits');
  perform pg_temp.e261_ok(public.pqc_contact_code261(repeat('a1', 32), repeat('b3', 32)) <> public.pqc_contact_code261(repeat('a1', 32), repeat('b2', 32)), 'another key, another code');
  perform pg_temp.e261_ok(public.pqc_contact_code261('x', repeat('a', 64)) is null and public.pqc_contact_code261(repeat('a', 64), repeat('a', 64)) is null, 'REFUSED: a code of a bad or the same key');
  perform pg_temp.e261_ok(public.pqc_policy261(null) is null, 'REFUSED: no company, no policy');
  perform pg_temp.e261_ok(public.pqc_policy_premium261() ->> 'plan' = 'business_premium' and public.pqc_policy_max261() ->> 'plan' = 'business_max'
                          and public.pqc_policy_premium261() <> public.pqc_policy_max261(), 'Premium and Max have their own policies');
  perform pg_temp.e261_ok(public.pqc_key_fresh261('nobody-' || tag || '@example.com') ->> 'reason' = 'not_found' and (public.pqc_key_fresh261('nobody-' || tag || '@example.com') ->> 'max_age_s')::int = 0,
                          'an unknown address: not_found with no life at all');
  perform pg_temp.e261_ok(not (public.pqc_key_still261('nobody-' || tag || '@example.com', repeat('a', 64)) ->> 'still')::boolean, 'an unknown address is never still valid');
  addr := 'nauman@e261-' || tag || '.example.com'; addr2 := 'max@e261m-' || tag || '.example.com';
  begin
    begin
      insert into auth.users (id, email) values (owner_, 'e261.owner.' || tag || '@anexomail.com'), (member_, 'e261.member.' || tag || '@anexomail.com'), (stranger_, 'e261.stranger.' || tag || '@anexomail.com');
      insert into public.organisations (id, name, slug, owner_id) values (o1, 'E261 selftest ' || tag, 'e261-' || tag, owner_), (o2, 'E261 selftest b ' || tag, 'e261b-' || tag, stranger_);
      insert into public.entitlement_state (user_id, plan, active_until) values (owner_, 'business_premium', null), (stranger_, 'business_max', null);
      insert into public.org_members (org_id, user_id, email, role, status) values (o1, owner_, 'e261.owner.' || tag || '@anexomail.com', 'owner', 'active') on conflict do nothing;
      insert into public.org_members (org_id, user_id, email, role, status) values (o1, member_, 'e261.member.' || tag || '@anexomail.com', 'member', 'active') on conflict do nothing;
      insert into public.org_members (org_id, user_id, email, role, status) values (o2, stranger_, 'e261.stranger.' || tag || '@anexomail.com', 'owner', 'active') on conflict do nothing;
      insert into public.org_domains (id, org_id, domain, status, txt_ok, mx_ok, spf_ok, dkim_ok, dmarc_ok, verified_at) values (d1, o1, 'e261-' || tag || '.example.com', 'verified', true, true, true, true, true, now());
      insert into public.org_domains (id, org_id, domain, status, txt_ok, mx_ok, spf_ok, dkim_ok, dmarc_ok, verified_at) values (gen_random_uuid(), o2, 'e261m-' || tag || '.example.com', 'verified', true, true, true, true, true, now());
      insert into public.org_addresses (id, org_id, domain_id, local_part, address, kind, owner_user_id, active) values (a1, o1, d1, 'nauman', addr, 'mailbox', member_, true);
      insert into public.org_addresses (id, org_id, domain_id, local_part, address, kind, owner_user_id, active)
        values (a2, o2, (select d.id from public.org_domains d where d.org_id = o2 limit 1), 'max', addr2, 'mailbox', stranger_, true);
    exception when others then
      seeded := false; raise notice 'E261 selftest: the live tables refused made-up rows (%); the data part is skipped', sqlerrm;
    end;
    if seeded then
      select coalesce(max(l.seq), 0) into s0 from public.pqc_log261 l;
      k1 := pg_temp.e261_key(addr, 30, 35, t, 'a1'); k2 := pg_temp.e261_key(addr, 30, 35, t + 1, 'c4');
      -- UPDATE: a publish writes its line in the same transaction
      j := public.pqc_key_publish260(o1, member_, a1, k1); fp1 := j ->> 'fp'; id1 := (j ->> 'id')::uuid;
      perform pg_temp.e261_ok((j ->> 'ok')::boolean and (select l.kind = 'key.active' and l.ver = 1 and l.fp = fp1 from public.pqc_log261 l where l.seq = s0 + 1), 'a publish is line 1 of its address: ' || j::text);
      -- SEARCH: the fresh answer
      j := public.pqc_key_fresh261(upper(addr));
      perform pg_temp.e261_ok((j ->> 'ok')::boolean and (j ->> 'max_age_s')::int = 120 and (j ->> 'expires')::bigint - (j ->> 'as_of')::bigint = 120 and decode(j ->> 'key', 'base64') = k1
                              and (j ->> 'ver')::int = 1, 'PREMIUM: a fresh answer lives two minutes: ' || (j - 'key' - 'line')::text);
      perform pg_temp.e261_ok(j -> 'line' -> 'head' = 'null'::jsonb and j #>> '{line,h256}' = encode(sha256(convert_to((j #>> '{line,prev256}') || E'\n' || (j #>> '{line,text}'), 'UTF8')), 'hex'),
                              'the line recomputes from its text; no head is claimed before it is signed');
      perform pg_temp.e261_ok((public.pqc_key_still261(addr, fp1) ->> 'still')::boolean and not (public.pqc_key_still261(addr, repeat('0', 64)) ->> 'still')::boolean, 'still: this key yes, another key no');
      -- THE HEAD
      n := public.pqc_log_head_next261(); s1 := (n ->> 'tree_size')::bigint;
      perform pg_temp.e261_ok(s1 = s0 + 1 and n ->> 'text' = public.pqc_head_text261(s1, n ->> 'root', n ->> 'last512'), 'the next head to sign');
      perform pg_temp.e261_ok(public.pqc_log_head_store261(s1, n ->> 'root', n ->> 'last512', 'v1.x.y') ->> 'reason' = 'bad_signature_shape', 'REFUSED: half a signature');
      perform pg_temp.e261_ok(public.pqc_log_head_store261(s1, repeat('0', 64), n ->> 'last512', pg_temp.e261_sig(t)) ->> 'reason' = 'root_differs', 'REFUSED: a head with another root');
      perform pg_temp.e261_ok(public.pqc_log_head_store261(s1, n ->> 'root', repeat('0', 128), pg_temp.e261_sig(t)) ->> 'reason' = 'sha512_differs', 'REFUSED: a head with another SHA-512');
      perform pg_temp.e261_ok(public.pqc_log_head_store261(s1 + 5, n ->> 'root', n ->> 'last512', pg_temp.e261_sig(t)) ->> 'reason' = 'size_not_real', 'REFUSED: a head of a size that does not exist');
      perform pg_temp.e261_ok(public.pqc_log_head_store261(s1, n ->> 'root', n ->> 'last512', pg_temp.e261_sig(t + 9999)) ->> 'reason' = 'signature_from_future', 'REFUSED: a signature from the future');
      -- a head this test may write even when a real newer signature exists: the time of the newest real head
      t := greatest(t, coalesce((select max(h.sig_ts) from public.pqc_log_heads261 h), 0));
      j := public.pqc_log_head_store261(s1, n ->> 'root', n ->> 'last512', pg_temp.e261_sig(t));
      perform pg_temp.e261_ok((j ->> 'ok')::boolean and (j ->> 'ledger_seq')::bigint > 0, 'the head is stored and written on the system ledger: ' || j::text);
      perform pg_temp.e261_ok((public.pqc_log_head_store261(s1, n ->> 'root', n ->> 'last512', pg_temp.e261_sig(t)) ->> 'unchanged')::boolean, 'IDEMPOTENT: the same head twice');
      ln := public.pqc_key_fresh261(addr) -> 'line';
      perform pg_temp.e261_ok(public.calendar_record_incl_ok249(ln ->> 'h256', (ln ->> 'index')::int, (ln #>> '{head,tree_size}')::int, ln #>> '{head,root}', array(select jsonb_array_elements_text(ln -> 'path'))),
                              'the RFC 9162 inclusion proof of the line holds');
      perform pg_temp.e261_ok(not public.calendar_record_incl_ok249(repeat('ab', 32), (ln ->> 'index')::int, (ln #>> '{head,tree_size}')::int, ln #>> '{head,root}', array(select jsonb_array_elements_text(ln -> 'path'))),
                              'REFUSED: the proof of another line');
      -- MONITOR
      perform pg_temp.e261_ok(public.pqc_watch261(o1, stranger_, a1, fp1) ->> 'reason' = 'not_allowed', 'REFUSED: a stranger watches the mailbox');
      perform pg_temp.e261_ok(public.pqc_watch261(o1, member_, a1, 'zz') ->> 'reason' = 'bad_fingerprint', 'REFUSED: a malformed fingerprint');
      j := public.pqc_watch261(o1, member_, a1, fp1);
      perform pg_temp.e261_ok((j ->> 'matches')::boolean and j -> 'alerts' = '[]'::jsonb and (j ->> 'log_agrees')::boolean and j ->> 'plan' = 'business_premium', 'the device and the world agree: no alert');
      j := public.pqc_key_publish260(o1, owner_, a1, k2); fp2 := j ->> 'fp'; id2 := (j ->> 'id')::uuid;
      perform pg_temp.e261_ok((select string_agg(l.kind, ',' order by l.ver) from public.pqc_log261 l where l.addr256 = public.pqc_addr256_260(addr)) = 'key.active,key.replaced,key.active',
                              'a rotation is two lines: the old key ended, the new key active');
      j := public.pqc_watch261(o1, member_, a1, fp1);
      perform pg_temp.e261_ok(not (j ->> 'matches')::boolean and jsonb_array_length(j -> 'alerts') = 1 and j ->> 'world_fp' = fp2, 'KEY WATCH: a key changed by somebody else raises one alert');
      perform public.pqc_watch261(o1, member_, a1, fp1);
      perform pg_temp.e261_ok((select count(*) from public.pqc_watch_alerts261 w where w.address_id = a1) = 1, 'IDEMPOTENT: the same difference is one alert');
      perform public.pqc_watch261(o1, owner_, a1, repeat('9', 64));
      perform pg_temp.e261_ok((select count(*) from public.pqc_watch_alerts261 w where w.address_id = a1) = 1, 'an admin who only looks never raises an alert for the owner');
      al := (j #>> '{alerts,0,id}')::uuid;
      perform pg_temp.e261_ok(public.pqc_watch_answer261(o1, owner_, al, 'it_was_me') ->> 'reason' = 'not_allowed', 'REFUSED: an admin answers for the owner');
      perform pg_temp.e261_ok(public.pqc_watch_answer261(o1, member_, al, 'maybe') ->> 'reason' = 'bad_answer', 'REFUSED: an answer outside the list');
      perform pg_temp.e261_ok((public.pqc_watch_answer261(o1, member_, al, 'not_me') ->> 'ok')::boolean and (public.pqc_watch_answer261(o1, member_, al, 'it_was_me') ->> 'answer') = 'not_me', 'an alert is answered once');
      -- the device as a witness
      n := public.pqc_log_head_next261();
      perform pg_temp.e261_ok((public.pqc_log_head_store261((n ->> 'tree_size')::bigint, n ->> 'root', n ->> 'last512', pg_temp.e261_sig(t)) ->> 'ok')::boolean, 'the second head');
      j := public.pqc_log_consistency261(s1);
      perform pg_temp.e261_ok((j ->> 'ok')::boolean and not (j ->> 'same')::boolean and public.calendar_record_cons_ok249((j ->> 'first')::int, (j ->> 'second')::int, j ->> 'first_root', j ->> 'second_root',
                              array(select jsonb_array_elements_text(j -> 'proof'))), 'the consistency proof from the first head to the second holds');
      perform pg_temp.e261_ok(public.pqc_log_consistency261(s1 + 9999) ->> 'reason' = 'log_is_shorter', 'REFUSED: a log shorter than the one this device saw');
      perform pg_temp.e261_ok(public.pqc_log_head_store261(s1, (select h.root from public.pqc_log_heads261 h where h.tree_size = s1), (select h.last512 from public.pqc_log_heads261 h where h.tree_size = s1),
                              pg_temp.e261_sig(t)) ->> 'reason' = 'head_goes_back', 'REFUSED: a head that goes back');
      -- REVOKED: closed at once
      perform pg_temp.e261_ok((public.pqc_key_still261(addr, fp2) ->> 'still')::boolean, 'before the revoke the key is still valid');
      perform public.pqc_key_revoke260(o1, member_, id2, 'lost device');
      perform pg_temp.e261_ok(public.pqc_key_fresh261(addr) ->> 'reason' = 'not_found' and not (public.pqc_key_still261(addr, fp2) ->> 'still')::boolean
                              and (select l.kind from public.pqc_log261 l where l.addr256 = public.pqc_addr256_260(addr) order by l.ver desc limit 1) = 'key.revoked', 'REVOKED: the very next ask says no');
      j := public.pqc_watch261(o1, member_, a1);
      perform pg_temp.e261_ok(j ->> 'world_fp' = 'none' and j -> 'matches' = 'null'::jsonb and (j ->> 'log_agrees')::boolean and j #>> '{history,0,reason}' = 'lost device' and jsonb_array_length(j -> 'history') = 4,
                              'the history of the mailbox: four lines, newest first, with the reason');
      -- MAX has its own numbers
      j := public.pqc_key_publish260(o2, stranger_, a2, pg_temp.e261_key(addr2, 31, 36, t - 200, 'd1'));
      perform pg_temp.e261_ok((j ->> 'ok')::boolean and j ->> 'primary' = 'ML-DSA-87+Ed448', 'MAX: the highest strength');
      j := public.pqc_key_fresh261(addr2);
      perform pg_temp.e261_ok((j ->> 'max_age_s')::int = 30 and public.pqc_watch261(o2, stranger_, a2) ->> 'advised_strength' = 'highest', 'MAX: an answer lives thirty seconds');
      perform pg_temp.e261_ok(public.pqc_watch261(o1, stranger_, a2) ->> 'reason' = 'not_allowed' and public.pqc_watch261(o2, member_, a2) ->> 'reason' = 'not_allowed', 'REFUSED: another company, another person');
      update public.entitlement_state set plan = 'business_pro' where user_id = stranger_;
      perform pg_temp.e261_ok(public.pqc_key_fresh261(addr2) ->> 'reason' = 'not_found' and public.pqc_watch261(o2, stranger_, a2) ->> 'reason' = 'plan_not_entitled', 'PLAN ENDED: not served, not watched');
      update public.entitlement_state set plan = 'business_max' where user_id = stranger_;
      -- the log decides: a key whose newest line is not active is never handed out (the feed is switched off for one moment to make the damage)
      perform set_config('anexo.pqc_transparency', 'off', true);
      perform pg_temp.e261_ok(public.pqc_key_fresh261(addr2) ->> 'reason' = 'off' and public.pqc_watch261(o2, stranger_, a2) ->> 'reason' = 'off'
                              and not (public.pqc_key_still261(addr2, j ->> 'fp') ->> 'still')::boolean, 'REFUSED: the switch is off');
      perform set_config('anexo.pqc_transparency', 'on', true);
      -- REVIEW FIX: a revoke whose line became a gap, then a NEW key for the same mailbox: the old end line is written first, the newest line is the new key (served)
      select x.id into gk from public.pqc_keys260 x where x.addr256 = public.pqc_addr256_260(addr2) and x.state = 'active';
      alter table public.pqc_keys260 disable trigger pqc_log_feed261;
      perform public.pqc_key_revoke260(o2, stranger_, gk, 'gap test of the review');
      alter table public.pqc_keys260 enable always trigger pqc_log_feed261;
      perform set_config('anexo.e261_door', 'gap', true);
      insert into public.pqc_log_gaps261 (key_id, kind, fault) values (gk, 'key.revoked', 'made by the selftest');
      perform set_config('anexo.e261_door', '', true);
      j := public.pqc_key_publish260(o2, stranger_, a2, pg_temp.e261_key(addr2, 31, 36, t - 150, 'd2'));
      perform pg_temp.e261_ok((j ->> 'ok')::boolean and (public.pqc_key_fresh261(addr2) ->> 'max_age_s')::int = 30
                              and exists (select 1 from public.pqc_log261 l where l.kind = 'key.revoked' and l.addr256 = public.pqc_addr256_260(addr2))
                              and not exists (select 1 from public.pqc_log_gaps261 g where g.filled_at is null),
                              'REVIEW FIX: the old gap is filled before the new key; the new key is served');
      -- the walls
      foreach x in array array[
        'update public.pqc_log261 set fp = repeat(''0'', 64)', 'delete from public.pqc_log261', 'truncate public.pqc_log261', 'update public.pqc_log_heads261 set root = repeat(''0'', 64)',
        'delete from public.pqc_log_heads261', 'delete from public.pqc_watch_alerts261', 'update public.pqc_watch_alerts261 set answer = ''it_was_me''',
        'insert into public.pqc_log261 select l.seq + 1, ''key.active'', gen_random_uuid(), l.addr256, l.ver + 1, l.fp, l.key256, l.key512, l.h256, repeat(''1'', 64), l.h512, repeat(''1'', 128), now() from public.pqc_log261 l order by l.seq desc limit 1',
        'select set_config(''anexo.e261_door'', ''log'', true); insert into public.pqc_log261 select l.seq + 1, ''key.active'', gen_random_uuid(), l.addr256, l.ver + 1, l.fp, l.key256, l.key512, l.h256, repeat(''1'', 64), l.h512, repeat(''1'', 128), now() from public.pqc_log261 l order by l.seq desc limit 1',
        'select set_config(''anexo.e261_door'', ''log'', true); insert into public.pqc_log261 select l.seq + 2, ''key.active'', gen_random_uuid(), l.addr256, l.ver + 1, l.fp, l.key256, l.key512, l.h256, repeat(''1'', 64), l.h512, repeat(''1'', 128), now() from public.pqc_log261 l order by l.seq desc limit 1'] loop
        refused := false;
        begin execute x; exception when others then refused := true; end;
        perform set_config('anexo.e261_door', '', true);
        perform pg_temp.e261_ok(refused, 'REFUSED by the wall: ' || left(x, 90));
      end loop;
      perform pg_temp.e261_ok((public.pqc_log_catchup261() ->> 'keys')::int = 0, 'nothing is missing in the log');
      perform pg_temp.e261_ok((select bool_and(a.ok) from public.pqc_log_audit261() a), 'the self-audit: ' || coalesce((select string_agg(a.item, '; ') from public.pqc_log_audit261() a where not a.ok), 'all')
                              || coalesce((select string_agg(d.subject || ' ' || d.problem, '; ') from public.pqc_log_drift261() d), ''));
      perform pg_temp.e261_ok((public.pqc_agility261() ->> 'highest')::int >= 1 and (public.pqc_agility261() ->> 'open_gaps')::int = 0, 'the counts');
    end if;
    raise exception using errcode = 'P0E61', message = 'E261 selftest rollback';
  exception when sqlstate 'P0E61' then null;
  end;
  raise notice 'E261 selftest passed%', case when seeded then ' (data part included)' else '' end;
end
$test$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 12. THE INSTALL LINE, then the walls must stand
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
do $led$
declare h text; h5 text;
begin
  select encode(sha256(convert_to(string_agg(p.prosrc, E'\n' order by p.proname), 'UTF8')), 'hex'), encode(sha512(convert_to(string_agg(p.prosrc, E'\n' order by p.proname), 'UTF8')), 'hex') into h, h5
    from pg_proc p join pg_namespace n on n.oid = p.pronamespace where n.nspname = 'public' and p.proname in ('pqc_key_fresh261', 'pqc_key_still261', 'pqc_watch261', 'pqc_log_guard261', 'pqc_log_head_store261');
  if not exists (select 1 from public.org_system_ledger225 l where l.kind = 'pqc.log.install' and l.payload ->> 'doors_sha256' = h) then
    perform public.org_ledger_append225('pqc.log.install', 'E261', jsonb_build_object('doors_sha256', h, 'doors_sha512', h5,
      'what', 'key transparency log, key watch and fresh answers of the RFC 9980 key directory; Business Premium and Business Max, each with its own policy'));
  end if;
end
$led$;
do $sw$ begin perform set_config('anexo.e261_install', 'off', false); end $sw$;
do $fin$
declare v text;
begin
  select string_agg(d.item, '; ') into v from public.pqc_wall_drift261() d;
  if v is not null then raise exception 'E261: a wall does not stand after the install: %', v; end if;
end
$fin$;
