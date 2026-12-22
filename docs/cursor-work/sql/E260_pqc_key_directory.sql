
-- E260 THE POST-QUANTUM OPENPGP KEY DIRECTORY OF A COMPANY MAILBOX (RFC 9980; awam, ONLY Business Premium and Business Max; footer promise "OpenPGP PQC (RFC 9980)"; 22 Dec 2026)
--   His words 22 Dec 2026 09:21 PKT: "WIMSE ... RFC 9980 ... YEH ABHI KE ABHI CODES LIKHO AUR YEH BUINESS PREMIUM AUR BUSINESS MAX KE LIYE ABHI KE ABHI."
--   His words 08:35 PKT: "JITNI BHI ADVANCE TECHNOLOGY HAI BUSINESS WALAY KO MILE GI LEKIN JO DUNIYA KI ADVANCE HAI WOH SIRF PREMIUM AUR MAX KO MILE GI ... BASIC AUR PRO IS SE BAHAR HAI."
-- WHAT IT IS: the owner of a company mailbox (or a manager of the company) publishes the PUBLIC half of a version 6 OpenPGP key whose primary key is the RFC 9980 composite
--   ML-DSA-65+Ed25519 (algorithm 30) or ML-DSA-87+Ed448 (31) and which carries an encryption subkey ML-KEM-768+X25519 (35) or ML-KEM-1024+X448 (36). Anyone who writes to that
--   address through Anexomail gets the key from ONE door (pqc_key_lookup260) and encrypts so that a later quantum computer cannot open the mail. The private half NEVER
--   reaches the server: a packet of a secret key is refused by the database itself.
-- THE DATABASE IS THE JUDGE, NOT THE PAGE: it reads the key packet by packet (RFC 9580 section 4: new packet format, one-, two- and five-octet lengths, partial lengths
--   refused), checks version 6, the algorithm numbers, the exact length of the composite key material of each algorithm, the order primary -> direct-key signature ->
--   user id -> signature -> subkey -> binding signature, that the address of the mailbox is in a user id, and recomputes the v6 fingerprint itself
--   (SHA-256 of 0x9B, the four-octet body length and the body: RFC 9580 section 5.5.4.3). A key that claims another fingerprint, another length or another algorithm is refused.
-- CHECK-FILE: docs/cursor-work/sql/CHECK_E260.sql
-- SCHEMA-FIRST: E257 as installed on his server (company_manager257; org_addresses id, org_id, domain_id, local_part, address, kind, owner_user_id, active), E238 (package_seat_plan238
--   returns plan, source), E225 (org_system_ledger225 seq, kind, subject, payload, hash, hash512; org_ledger_append225(kind, subject, payload)), E259 (installed, CHECK 15 of 15).
-- ADVANCE-RESEARCH: [AW-PQC] read 22 Dec 2026, own words. (1) RFC 9980 (Post-Quantum Cryptography in OpenPGP): composite ML-KEM+ECDH encryption subkeys (35, 36) and
--   composite ML-DSA+EdDSA signing keys (30, 31), used ONLY with version 6 keys; the public key material is the classic key followed by the post-quantum key, fixed lengths.
--   (2) RFC 9580 (OpenPGP): version 6 fingerprint = SHA-256 over 0x9B, a four-octet length and the key packet body; a v6 key needs a direct-key self signature; new packet format.
--   (3) The Web Key Directory draft: a key is found by the address, the directory answers only for its own domain, and the key must carry the address in a user id.
--   APPLIED HERE AS CODE: the parser and the fingerprint in SQL, the address binding, one active key per mailbox, rotation that keeps history, plan gate Premium and Max,
--   SHA-256 AND SHA-512 of every key on the E225 chain. NOT APPLIED, TOLD TO HIM: the cryptographic check of the self signatures (ML-DSA-65+Ed25519) is done by the Rust door
--   next (the database checks their place, version and presence); a public WKD web endpoint is the Business Max extra of the package table (later, his word).
-- E-SERIES-READ: E259 (the wall, door-only writes, ledger line and DDL guard pattern), E258 (refusals as data, read brake idea, retired-key rule), E257 (the manager rule
--   company_manager257, the mailbox table), E238 (the package of a company: package_seat_plan238), E225 (the system ledger append and its SHA-256 AND SHA-512 chain).
-- RULE 52: S = every published key is bound to the E225 SHA-256 AND SHA-512 chain (key256, key512, fingerprint), the key itself is RFC 9980 hybrid post-quantum;
--   M = not applicable; L = forced row level security, door-only writes, append-only history, census, wall census, DDL guard, selftest with refusals, run twice.
--
-- WHAT THIS FILE DOES:
--   1. pqc_keys260: the published keys (append-only history; a key is only ever ENDED: replaced or revoked; one active key per mailbox; one active mailbox per key).
--   2. pqc_key_parse260 (pure): the packet reader, the RFC 9980 and v6 rules, the fingerprint; answers as data.
--   3. pqc_key_publish260 (engine, for the owner of the mailbox or a manager): plan gate, brake, kill switch, dry run, rotation, ONE E225 line.
--   4. pqc_key_revoke260, pqc_key_lookup260 (service role; the sender's road), pqc_keys_list260 (what the page shows; no key bytes).
--   5. census pqc_key_drift260, counts, self-audit with the ledger privacy audit, wall census, DDL guard, selftest with refusals (rolled back, SQLSTATE P0E60), install line.

do $pre$
begin
  if to_regclass('public.org_addresses') is null or to_regprocedure('public.company_manager257(uuid, uuid)') is null then
    raise exception 'E260: E257 (the mailbox table and the manager rule) is missing; nothing was changed';
  end if;
  if to_regprocedure('public.package_seat_plan238(uuid)') is null then
    raise exception 'E260: E238 (the package of a company) is missing; nothing was changed';
  end if;
  if to_regclass('public.org_system_ledger225') is null or to_regprocedure('public.org_ledger_append225(text, text, jsonb)') is null then
    raise exception 'E260: the E225 system ledger is missing; nothing was changed';
  end if;
end
$pre$;

do $sw$ begin perform set_config('anexo.e260_install', 'on', false); end $sw$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 1. THE PURE RULES: algorithms, the packet reader, the fingerprint
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- the exact length of the public key material of each RFC 9980 algorithm (classic part || post-quantum part); anything else is not a PQC key of this directory
create or replace function public.pqc_alg_len260(p_alg integer) returns integer
language sql immutable set search_path = public, pg_temp as $$
  select case p_alg when 30 then 32 + 1952 when 31 then 57 + 2592 when 35 then 32 + 1184 when 36 then 56 + 1568 else null end;
$$;
create or replace function public.pqc_alg_name260(p_alg integer) returns text
language sql immutable set search_path = public, pg_temp as $$
  select case p_alg when 30 then 'ML-DSA-65+Ed25519' when 31 then 'ML-DSA-87+Ed448' when 35 then 'ML-KEM-768+X25519' when 36 then 'ML-KEM-1024+X448' else 'unknown' end;
$$;
-- the plans that own this technology (his 08:35 word): Business Premium and Business Max ONLY
create or replace function public.pqc_plan_name_ok260(p_plan text) returns boolean
language sql immutable set search_path = public, pg_temp as $$
  select coalesce(lower(btrim(p_plan)), '') in ('business_premium', 'business_max');
$$;
create or replace function public.pqc_plan_ok260(p_org uuid) returns boolean
language sql stable security definer set search_path = public, pg_temp as $$
  select p_org is not null and exists (select 1 from public.package_seat_plan238(p_org) p where public.pqc_plan_name_ok260(p.plan));
$$;
create or replace function public.pqc_u32_260(p bytea, p_at integer) returns bigint
language sql immutable set search_path = public, pg_temp as $$
  select (get_byte(p, p_at)::bigint << 24) + (get_byte(p, p_at + 1)::bigint << 16) + (get_byte(p, p_at + 2)::bigint << 8) + get_byte(p, p_at + 3)::bigint;
$$;
-- the v6 fingerprint (RFC 9580 5.5.4.3): SHA-256( 0x9B || four-octet body length || body )
create or replace function public.pqc_fingerprint260(p_body bytea) returns text
language sql immutable set search_path = public, pg_temp as $$
  select encode(sha256('\x9b'::bytea || int4send(length(p_body)) || p_body), 'hex');
$$;

-- the reader. Answers {"ok": true, "fp", "created", "primary_alg", "sub_algs", "uids", "packets"} or {"ok": false, "reason"}; it never raises on bad input.
create or replace function public.pqc_key_parse260(p_key bytea, p_address text) returns jsonb
language plpgsql immutable set search_path = public, pg_temp as $$
declare n integer := coalesce(length(p_key), 0); pos integer := 0; b integer; tag integer; l1 integer; len bigint; body bytea; seq text := '';
        prim bytea; fp text; created bigint; palg integer; subs integer[] := '{}'; uids text[] := '{}'; addr text := lower(btrim(coalesce(p_address, '')));
        has_addr boolean := false; prev integer := -1; count6 integer := 0; alg integer; mlen bigint; u text;
begin
  if n = 0 then return jsonb_build_object('ok', false, 'reason', 'empty'); end if;
  if n > 65536 then return jsonb_build_object('ok', false, 'reason', 'too_large'); end if;
  if addr !~ '^[a-z0-9._%+-]+@[a-z0-9.-]+\.[a-z]{2,}$' then return jsonb_build_object('ok', false, 'reason', 'bad_address'); end if;
  while pos < n loop
    b := get_byte(p_key, pos);
    if b & 128 = 0 then return jsonb_build_object('ok', false, 'reason', 'not_a_packet'); end if;
    if b & 64 = 0 then return jsonb_build_object('ok', false, 'reason', 'old_packet_format'); end if;
    tag := b & 63;
    if pos + 1 >= n then return jsonb_build_object('ok', false, 'reason', 'truncated'); end if;
    l1 := get_byte(p_key, pos + 1);
    if l1 < 192 then len := l1; pos := pos + 2;
    elsif l1 <= 223 then
      if pos + 2 >= n then return jsonb_build_object('ok', false, 'reason', 'truncated'); end if;
      len := ((l1 - 192) << 8) + get_byte(p_key, pos + 2) + 192; pos := pos + 3;
    elsif l1 = 255 then
      if pos + 5 >= n then return jsonb_build_object('ok', false, 'reason', 'truncated'); end if;
      len := public.pqc_u32_260(p_key, pos + 2); pos := pos + 6;
    else
      return jsonb_build_object('ok', false, 'reason', 'partial_length_refused');
    end if;
    if len < 1 or pos + len > n then return jsonb_build_object('ok', false, 'reason', 'truncated'); end if;
    body := substring(p_key from pos + 1 for len::integer);
    pos := pos + len::integer;
    if tag in (5, 7) then return jsonb_build_object('ok', false, 'reason', 'secret_key_refused'); end if;
    if tag not in (2, 6, 13, 14) then return jsonb_build_object('ok', false, 'reason', 'packet_not_allowed', 'tag', tag); end if;
    -- each key, user id and subkey must be followed by its signature
    if prev in (6, 13, 14) and tag <> 2 then
      return jsonb_build_object('ok', false, 'reason', case prev when 6 then 'no_direct_key_signature' when 13 then 'user_id_without_signature' else 'subkey_without_binding' end);
    end if;
    if prev = -1 and tag <> 6 then return jsonb_build_object('ok', false, 'reason', 'first_packet_not_a_key'); end if;
    if tag = 6 then
      count6 := count6 + 1;
      if count6 > 1 then return jsonb_build_object('ok', false, 'reason', 'two_primary_keys'); end if;
      if length(body) < 10 or get_byte(body, 0) <> 6 then return jsonb_build_object('ok', false, 'reason', 'not_v6'); end if;
      created := public.pqc_u32_260(body, 1); palg := get_byte(body, 5); mlen := public.pqc_u32_260(body, 6);
      if palg not in (30, 31) then return jsonb_build_object('ok', false, 'reason', 'primary_not_pqc', 'alg', palg); end if;
      if mlen <> length(body) - 10 or mlen <> public.pqc_alg_len260(palg) then return jsonb_build_object('ok', false, 'reason', 'bad_key_material'); end if;
      prim := body;
    elsif tag = 14 then
      if prev not in (2) then return jsonb_build_object('ok', false, 'reason', 'subkey_out_of_order'); end if;
      if length(body) < 10 or get_byte(body, 0) <> 6 then return jsonb_build_object('ok', false, 'reason', 'subkey_not_v6'); end if;
      alg := get_byte(body, 5); mlen := public.pqc_u32_260(body, 6);
      if alg not in (30, 31, 35, 36) then return jsonb_build_object('ok', false, 'reason', 'subkey_not_pqc', 'alg', alg); end if;
      if mlen <> length(body) - 10 or mlen <> public.pqc_alg_len260(alg) then return jsonb_build_object('ok', false, 'reason', 'bad_subkey_material'); end if;
      if public.pqc_u32_260(body, 1) < created then return jsonb_build_object('ok', false, 'reason', 'subkey_older_than_key'); end if;
      subs := subs || alg;
    elsif tag = 13 then
      if prev not in (2) then return jsonb_build_object('ok', false, 'reason', 'user_id_out_of_order'); end if;
      begin u := convert_from(body, 'UTF8'); exception when others then return jsonb_build_object('ok', false, 'reason', 'user_id_not_utf8'); end;
      if length(u) > 1024 then return jsonb_build_object('ok', false, 'reason', 'user_id_too_long'); end if;
      uids := uids || u;
      if lower(u) = addr or position('<' || addr || '>' in lower(u)) > 0 then has_addr := true; end if;
    elsif tag = 2 then
      if prev not in (6, 13, 14, 2) then return jsonb_build_object('ok', false, 'reason', 'signature_out_of_order'); end if;
      if length(body) < 4 or get_byte(body, 0) <> 6 then return jsonb_build_object('ok', false, 'reason', 'not_v6_signature'); end if;
    end if;
    seq := seq || tag::text || ',';
    prev := tag;
  end loop;
  if prev in (6, 13, 14) then
    return jsonb_build_object('ok', false, 'reason', case prev when 6 then 'no_direct_key_signature' when 13 then 'user_id_without_signature' else 'subkey_without_binding' end);
  end if;
  if prim is null then return jsonb_build_object('ok', false, 'reason', 'first_packet_not_a_key'); end if;
  if array_length(uids, 1) is null then return jsonb_build_object('ok', false, 'reason', 'no_user_id'); end if;
  if not has_addr then return jsonb_build_object('ok', false, 'reason', 'address_not_in_key'); end if;
  if not (subs && array[35, 36]) then return jsonb_build_object('ok', false, 'reason', 'no_pqc_encryption_subkey'); end if;
  if created > extract(epoch from now())::bigint + 300 then return jsonb_build_object('ok', false, 'reason', 'created_in_future'); end if;
  fp := public.pqc_fingerprint260(prim);
  return jsonb_build_object('ok', true, 'fp', fp, 'created', created, 'primary_alg', palg, 'sub_algs', to_jsonb(subs), 'uids', to_jsonb(uids), 'packets', rtrim(seq, ','));
end;
$$;

-- the plain English words of every refusal (the page shows these; no technology word, no code)
create or replace function public.pqc_reason_words260(p_reason text) returns text
language sql immutable set search_path = public, pg_temp as $$
  select case p_reason
    when 'plan_not_entitled' then 'Post-quantum mail keys are part of Business Premium and Business Max.'
    when 'not_allowed' then 'Only the owner of this mailbox or a company admin can do this.'
    when 'secret_key_refused' then 'This file holds a private key. Upload only the public key. Your private key must stay on your device.'
    when 'address_not_in_key' then 'The key does not name this mailbox address. Make a key for this address.'
    when 'primary_not_pqc' then 'This is not a post-quantum key. Make a key with ML-DSA-65 and Ed25519.'
    when 'no_pqc_encryption_subkey' then 'The key has no post-quantum encryption part (ML-KEM-768 and X25519).'
    when 'key_in_use' then 'This key is already published for another mailbox.'
    when 'too_many' then 'Too many tries. Please wait ten minutes.'
    when 'off' then 'This is paused for a moment. Please try again later.'
    else 'This key could not be accepted. Make a new version 6 post-quantum key and try again.' end;
$$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 2. THE KEYS
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create table if not exists public.pqc_keys260 (
  id           uuid primary key default gen_random_uuid(),
  org_id       uuid not null,
  address_id   uuid not null,
  addr256      text not null check (addr256 ~ '^[0-9a-f]{64}$'),
  owner_id     uuid not null,
  actor        uuid not null,
  fp           text not null check (fp ~ '^[0-9a-f]{64}$'),
  primary_alg  smallint not null check (primary_alg in (30, 31)),
  sub_algs     smallint[] not null check (sub_algs && array[35, 36]::smallint[] and sub_algs <@ array[30, 31, 35, 36]::smallint[]),
  key_bytes    bytea not null check (length(key_bytes) between 64 and 65536),
  key256       text not null check (key256 ~ '^[0-9a-f]{64}$'),
  key512       text not null check (key512 ~ '^[0-9a-f]{128}$'),
  key_created  timestamptz not null,
  state        text not null default 'active' check (state in ('active', 'replaced', 'revoked')),
  ledger_seq   bigint not null unique check (ledger_seq > 0),
  at           timestamptz not null default clock_timestamp(),
  ended_at     timestamptz,
  end_reason   text check (end_reason is null or length(end_reason) between 1 and 200),
  constraint pqc_keys260_hashes check (key256 = encode(sha256(key_bytes), 'hex') and key512 = encode(sha512(key_bytes), 'hex')),
  constraint pqc_keys260_ended check ((state = 'active') = (ended_at is null) and (state = 'active') = (end_reason is null))
);
create unique index if not exists pqc_keys260_one_active_per_mailbox on public.pqc_keys260 (address_id) where state = 'active';
create unique index if not exists pqc_keys260_one_mailbox_per_key on public.pqc_keys260 (fp) where state = 'active';
create index if not exists pqc_keys260_lookup on public.pqc_keys260 (addr256) where state = 'active';
create index if not exists pqc_keys260_actor_at on public.pqc_keys260 (actor, at);
alter table public.pqc_keys260 enable row level security;
alter table public.pqc_keys260 force row level security;
do $pol$
begin
  if not exists (select 1 from pg_policy p where p.polrelid = 'public.pqc_keys260'::regclass and p.polname = 'pqc_keys260_deny_client') then
    create policy pqc_keys260_deny_client on public.pqc_keys260 as restrictive for all to anon, authenticated using (false) with check (false);
  end if;
  if not exists (select 1 from pg_policy p where p.polrelid = 'public.pqc_keys260'::regclass and p.polname = 'pqc_keys260_service_read') then
    create policy pqc_keys260_service_read on public.pqc_keys260 for select to service_role using (true);
  end if;
  revoke all on public.pqc_keys260 from public, anon, authenticated;
  revoke insert, update, delete, truncate, references, trigger on public.pqc_keys260 from service_role;
  grant select on public.pqc_keys260 to service_role;
end
$pol$;

-- the wall: written only through the publish door; ENDED only through the end door (state, time, reason; nothing else); never removed; never truncated
create or replace function public.pqc_keys_guard260() returns trigger
language plpgsql security definer set search_path = public, pg_temp as $$
declare door text := coalesce(current_setting('anexo.e260_door', true), '');
begin
  if tg_op = 'TRUNCATE' then raise exception 'E260: the key directory is never truncated' using errcode = '42501'; end if;
  if tg_op = 'DELETE' then raise exception 'E260: a published key is never removed (it is replaced or revoked)' using errcode = '42501'; end if;
  if tg_op = 'INSERT' then
    if door <> 'publish' then raise exception 'E260: a key is published only through pqc_key_publish260' using errcode = '42501'; end if;
    if new.state <> 'active' then raise exception 'E260: a new key starts active' using errcode = '42501'; end if;
    return new;
  end if;
  if door <> 'end' then raise exception 'E260: a key is ended only through its door' using errcode = '42501'; end if;
  if old.state <> 'active' then raise exception 'E260: an ended key never changes again' using errcode = '42501'; end if;
  if new.state not in ('replaced', 'revoked') then raise exception 'E260: a key can only be replaced or revoked' using errcode = '42501'; end if;
  if (new.id, new.org_id, new.address_id, new.addr256, new.owner_id, new.actor, new.fp, new.primary_alg, new.sub_algs, new.key_bytes, new.key256, new.key512, new.key_created,
      new.ledger_seq, new.at)
     is distinct from (old.id, old.org_id, old.address_id, old.addr256, old.owner_id, old.actor, old.fp, old.primary_alg, old.sub_algs, old.key_bytes, old.key256, old.key512,
      old.key_created, old.ledger_seq, old.at) then
    raise exception 'E260: ending a key changes nothing but its state, time and reason' using errcode = '42501';
  end if;
  return new;
end;
$$;
drop trigger if exists pqc_keys_guard260 on public.pqc_keys260;
create trigger pqc_keys_guard260 before insert or update or delete on public.pqc_keys260 for each row execute function public.pqc_keys_guard260();
drop trigger if exists pqc_keys_trunc260 on public.pqc_keys260;
create trigger pqc_keys_trunc260 before truncate on public.pqc_keys260 for each statement execute function public.pqc_keys_guard260();
alter table public.pqc_keys260 enable always trigger pqc_keys_guard260;
alter table public.pqc_keys260 enable always trigger pqc_keys_trunc260;

create or replace function public.pqc_addr256_260(p_address text) returns text
language sql immutable set search_path = public, pg_temp as $$
  select encode(sha256(convert_to(lower(btrim(coalesce(p_address, ''))), 'UTF8')), 'hex');
$$;
create or replace function public.pqc_enabled260() returns boolean
language sql stable set search_path = public, pg_temp as $$
  select coalesce(current_setting('anexo.pqc_keys', true), '') <> 'off';
$$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 3. THE DOORS
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.pqc_key_publish260(p_org uuid, p_actor uuid, p_address_id uuid, p_key bytea, p_dry boolean default false) returns jsonb
language plpgsql volatile security definer set search_path = public, pg_temp as $$
declare a record; parsed jsonb; old_ record; seq bigint; kid uuid := gen_random_uuid(); k256 text; k512 text; o256 text; ad256 text; tries integer;
begin
  if p_org is null or p_actor is null or p_address_id is null then return jsonb_build_object('ok', false, 'reason', 'bad_request'); end if;
  if not public.pqc_enabled260() then return jsonb_build_object('ok', false, 'reason', 'off'); end if;
  perform pg_advisory_xact_lock(hashtextextended('pqc260:' || p_address_id::text, 0));
  select count(*) into tries from public.pqc_keys260 k where k.actor = p_actor and k.at > clock_timestamp() - interval '10 minutes';
  if tries >= 10 then return jsonb_build_object('ok', false, 'reason', 'too_many'); end if;
  select x.id, x.org_id, x.address, x.kind, x.owner_user_id, x.active into a from public.org_addresses x where x.id = p_address_id;
  -- a missing mailbox, a mailbox of another company and a stranger get the SAME answer (nothing to probe)
  if not found or a.org_id is distinct from p_org or not coalesce(a.active, false) or a.kind is distinct from 'mailbox'
     or not (a.owner_user_id = p_actor or public.company_manager257(p_org, p_actor)) then
    return jsonb_build_object('ok', false, 'reason', 'not_allowed');
  end if;
  if a.owner_user_id is null then return jsonb_build_object('ok', false, 'reason', 'mailbox_without_owner'); end if;
  if not public.pqc_plan_ok260(p_org) then return jsonb_build_object('ok', false, 'reason', 'plan_not_entitled'); end if;
  parsed := public.pqc_key_parse260(p_key, a.address);
  if not (parsed ->> 'ok')::boolean then return parsed; end if;
  k256 := encode(sha256(p_key), 'hex'); k512 := encode(sha512(p_key), 'hex');
  o256 := encode(sha256(convert_to(p_org::text, 'UTF8')), 'hex'); ad256 := public.pqc_addr256_260(a.address);
  if exists (select 1 from public.pqc_keys260 k where k.fp = parsed ->> 'fp' and k.state = 'active' and k.address_id <> p_address_id) then
    return jsonb_build_object('ok', false, 'reason', 'key_in_use');
  end if;
  select * into old_ from public.pqc_keys260 k where k.address_id = p_address_id and k.state = 'active';
  if found and old_.fp = parsed ->> 'fp' and old_.key256 = k256 then
    return jsonb_build_object('ok', true, 'unchanged', true, 'id', old_.id, 'fp', old_.fp, 'ledger_seq', old_.ledger_seq);
  end if;
  if p_dry then
    return jsonb_build_object('ok', true, 'dry_run', true, 'fp', parsed ->> 'fp', 'primary', public.pqc_alg_name260((parsed ->> 'primary_alg')::int),
                              'replaces', case when old_.id is not null then old_.fp end);
  end if;
  seq := public.org_ledger_append225('pqc.key.publish', 'E260', jsonb_build_object('org256', o256, 'addr256', ad256, 'fp', parsed ->> 'fp', 'key256', k256, 'key512', k512,
           'primary_alg', (parsed ->> 'primary_alg')::int, 'sub_algs', parsed -> 'sub_algs', 'replaces_fp', case when old_.id is not null then old_.fp end));
  if old_.id is not null then
    perform set_config('anexo.e260_door', 'end', true);
    update public.pqc_keys260 set state = 'replaced', ended_at = clock_timestamp(), end_reason = 'replaced by ' || (parsed ->> 'fp') where id = old_.id;
    perform set_config('anexo.e260_door', '', true);
  end if;
  perform set_config('anexo.e260_door', 'publish', true);
  insert into public.pqc_keys260 (id, org_id, address_id, addr256, owner_id, actor, fp, primary_alg, sub_algs, key_bytes, key256, key512, key_created, ledger_seq)
  values (kid, p_org, p_address_id, ad256, a.owner_user_id, p_actor, parsed ->> 'fp', (parsed ->> 'primary_alg')::smallint,
          array(select jsonb_array_elements_text(parsed -> 'sub_algs')::smallint), p_key, k256, k512, to_timestamp((parsed ->> 'created')::bigint), seq);
  perform set_config('anexo.e260_door', '', true);
  return jsonb_build_object('ok', true, 'id', kid, 'fp', parsed ->> 'fp', 'ledger_seq', seq, 'primary', public.pqc_alg_name260((parsed ->> 'primary_alg')::int),
                            'replaced', old_.id is not null);
end;
$$;

create or replace function public.pqc_key_revoke260(p_org uuid, p_actor uuid, p_key_id uuid, p_reason text) returns jsonb
language plpgsql volatile security definer set search_path = public, pg_temp as $$
declare k record; seq bigint; r text := btrim(coalesce(p_reason, ''));
begin
  if p_org is null or p_actor is null or p_key_id is null then return jsonb_build_object('ok', false, 'reason', 'bad_request'); end if;
  if length(r) < 3 or length(r) > 200 then return jsonb_build_object('ok', false, 'reason', 'reason_3_to_200_characters'); end if;
  select * into k from public.pqc_keys260 x where x.id = p_key_id for update;
  if not found or k.org_id <> p_org or not (k.owner_id = p_actor or public.company_manager257(p_org, p_actor)) then
    return jsonb_build_object('ok', false, 'reason', 'not_allowed');
  end if;
  if k.state <> 'active' then return jsonb_build_object('ok', false, 'reason', 'already_ended'); end if;
  seq := public.org_ledger_append225('pqc.key.revoke', 'E260', jsonb_build_object('org256', encode(sha256(convert_to(p_org::text, 'UTF8')), 'hex'), 'addr256', k.addr256,
           'fp', k.fp, 'key256', k.key256, 'key512', k.key512, 'publish_seq', k.ledger_seq));
  perform set_config('anexo.e260_door', 'end', true);
  update public.pqc_keys260 set state = 'revoked', ended_at = clock_timestamp(), end_reason = r where id = k.id;
  perform set_config('anexo.e260_door', '', true);
  return jsonb_build_object('ok', true, 'fp', k.fp, 'ledger_seq', seq);
end;
$$;

-- the sender's road: the ACTIVE key of an address, only while the mailbox is active and the company still holds Premium or Max; every other case is the same not_found
create or replace function public.pqc_key_lookup260(p_address text) returns jsonb
language plpgsql stable security definer set search_path = public, pg_temp as $$
declare k record;
begin
  if not public.pqc_enabled260() then return jsonb_build_object('ok', false, 'reason', 'off'); end if;
  select x.* into k from public.pqc_keys260 x join public.org_addresses a on a.id = x.address_id
   where x.addr256 = public.pqc_addr256_260(p_address) and x.state = 'active' and coalesce(a.active, false) and a.owner_user_id = x.owner_id
     and lower(a.address) = lower(btrim(coalesce(p_address, '')));
  if not found or not public.pqc_plan_ok260(k.org_id) then return jsonb_build_object('ok', false, 'reason', 'not_found'); end if;
  return jsonb_build_object('ok', true, 'fp', k.fp, 'key', encode(k.key_bytes, 'base64'), 'key256', k.key256, 'key512', k.key512, 'primary', public.pqc_alg_name260(k.primary_alg),
                            'encryption', (select jsonb_agg(public.pqc_alg_name260(s)) from unnest(k.sub_algs) s where s in (35, 36)),
                            'created', extract(epoch from k.key_created)::bigint, 'ledger_seq', k.ledger_seq);
end;
$$;

-- what the page shows: the mailboxes this person may manage, each with its active key (no key bytes) and whether the company holds the plan
create or replace function public.pqc_keys_list260(p_org uuid, p_actor uuid) returns jsonb
language plpgsql stable security definer set search_path = public, pg_temp as $$
declare mgr boolean := public.company_manager257(p_org, p_actor);
begin
  if p_org is null or p_actor is null then return jsonb_build_object('ok', false, 'reason', 'bad_request'); end if;
  return jsonb_build_object('ok', true, 'entitled', public.pqc_plan_ok260(p_org), 'manager', mgr, 'mailboxes', coalesce((
    select jsonb_agg(jsonb_build_object('address_id', a.id, 'address', a.address, 'mine', a.owner_user_id = p_actor,
             'key', (select jsonb_build_object('id', k.id, 'fp', k.fp, 'primary', public.pqc_alg_name260(k.primary_alg), 'published', k.at, 'ledger_seq', k.ledger_seq)
                       from public.pqc_keys260 k where k.address_id = a.id and k.state = 'active'),
             'history', (select count(*) from public.pqc_keys260 k where k.address_id = a.id and k.state <> 'active')) order by a.address)
      from public.org_addresses a
     where a.org_id = p_org and coalesce(a.active, false) and a.kind = 'mailbox' and (mgr or a.owner_user_id = p_actor)), '[]'::jsonb));
end;
$$;

do $acl$
declare f text;
begin
  foreach f in array array['pqc_key_publish260(uuid,uuid,uuid,bytea,boolean)', 'pqc_key_revoke260(uuid,uuid,uuid,text)', 'pqc_key_lookup260(text)', 'pqc_keys_list260(uuid,uuid)',
                           'pqc_key_parse260(bytea,text)', 'pqc_plan_ok260(uuid)', 'pqc_reason_words260(text)', 'pqc_alg_name260(integer)', 'pqc_alg_len260(integer)',
                           'pqc_fingerprint260(bytea)', 'pqc_addr256_260(text)', 'pqc_u32_260(bytea,integer)', 'pqc_plan_name_ok260(text)', 'pqc_enabled260()', 'pqc_keys_guard260()'] loop
    execute 'revoke all on function public.' || f || ' from public, anon, authenticated';
  end loop;
  foreach f in array array['pqc_key_publish260(uuid,uuid,uuid,bytea,boolean)', 'pqc_key_revoke260(uuid,uuid,uuid,text)', 'pqc_key_lookup260(text)', 'pqc_keys_list260(uuid,uuid)',
                           'pqc_key_parse260(bytea,text)', 'pqc_reason_words260(text)', 'pqc_alg_name260(integer)'] loop
    execute 'grant execute on function public.' || f || ' to service_role';
  end loop;
end
$acl$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 4. CENSUS, COUNTS, SELF-AUDIT, WALL CENSUS, DDL GUARD
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.pqc_key_drift260() returns table (key_id uuid, problem text)
language plpgsql stable security definer set search_path = public, pg_temp as $$
declare k record; l record; p jsonb; a record;
begin
  for k in select * from public.pqc_keys260 loop
    select x.address, x.active, x.owner_user_id, x.org_id into a from public.org_addresses x where x.id = k.address_id;
    p := public.pqc_key_parse260(k.key_bytes, coalesce(a.address, 'x@x.xx'));
    if a.address is not null and (not (p ->> 'ok')::boolean or p ->> 'fp' <> k.fp) then key_id := k.id; problem := 'key_no_longer_parses_to_its_fingerprint'; return next; end if;
    if a.address is not null and public.pqc_addr256_260(a.address) <> k.addr256 then key_id := k.id; problem := 'address_hash_differs'; return next; end if;
    select s.kind, s.payload into l from public.org_system_ledger225 s where s.seq = k.ledger_seq;
    if l.kind is distinct from 'pqc.key.publish' or l.payload ->> 'fp' is distinct from k.fp or l.payload ->> 'key256' is distinct from k.key256
       or l.payload ->> 'key512' is distinct from k.key512 or l.payload ->> 'addr256' is distinct from k.addr256 then
      key_id := k.id; problem := 'ledger_line_missing_or_differs'; return next;
    end if;
    if k.state = 'active' then
      if a.address is null or not coalesce(a.active, false) then key_id := k.id; problem := 'active_key_on_closed_mailbox'; return next; end if;
      if a.owner_user_id is distinct from k.owner_id then key_id := k.id; problem := 'mailbox_owner_changed'; return next; end if;
      if not public.pqc_plan_ok260(k.org_id) then key_id := k.id; problem := 'plan_no_longer_premium_or_max'; return next; end if;
    end if;
  end loop;
end;
$$;

create or replace function public.pqc_key_counts260() returns jsonb
language sql stable security definer set search_path = public, pg_temp as $$
  select jsonb_build_object('active', count(*) filter (where state = 'active'), 'replaced', count(*) filter (where state = 'replaced'),
                            'revoked', count(*) filter (where state = 'revoked'), 'companies', count(distinct org_id) filter (where state = 'active'),
                            'ml_dsa_65', count(*) filter (where state = 'active' and primary_alg = 30), 'ml_dsa_87', count(*) filter (where state = 'active' and primary_alg = 31))
    from public.pqc_keys260;
$$;

create or replace function public.pqc_key_audit260() returns table (item text, ok boolean)
language plpgsql stable security definer set search_path = public, pg_temp as $$
begin
  item := 'every key carries its own SHA-256 AND SHA-512 (table constraint)';
  ok := not exists (select 1 from public.pqc_keys260 k where k.key256 <> encode(sha256(k.key_bytes), 'hex') or k.key512 <> encode(sha512(k.key_bytes), 'hex')); return next;
  item := 'one active key per mailbox and one mailbox per active key';
  ok := not exists (select 1 from public.pqc_keys260 k where k.state = 'active' group by k.address_id having count(*) > 1)
        and not exists (select 1 from public.pqc_keys260 k where k.state = 'active' group by k.fp having count(*) > 1); return next;
  item := 'every key line of the system ledger belongs to one key';
  ok := not exists (select 1 from public.org_system_ledger225 s where s.kind = 'pqc.key.publish' and not exists (select 1 from public.pqc_keys260 k where k.ledger_seq = s.seq)); return next;
  item := 'no address in any key line (the address only as SHA-256)';
  ok := not exists (select 1 from public.org_system_ledger225 s where s.kind like 'pqc.key.%' and (s.payload ? 'address' or s.payload::text like '%@%')); return next;
  item := 'no private key packet in the directory';
  ok := not exists (select 1 from public.pqc_keys260 k where (public.pqc_key_parse260(k.key_bytes, 'probe@probe.xx') ->> 'reason') = 'secret_key_refused'); return next;
  item := 'the census is empty apart from plan ends (reported, never changed)';
  ok := not exists (select 1 from public.pqc_key_drift260() d where d.problem <> 'plan_no_longer_premium_or_max'); return next;
end;
$$;
revoke all on function public.pqc_key_drift260() from public, anon, authenticated;
revoke all on function public.pqc_key_counts260() from public, anon, authenticated;
revoke all on function public.pqc_key_audit260() from public, anon, authenticated;
grant execute on function public.pqc_key_drift260() to service_role;
grant execute on function public.pqc_key_counts260() to service_role;
grant execute on function public.pqc_key_audit260() to service_role;

create or replace function public.pqc_wall_drift260() returns table (item text)
language plpgsql stable security definer set search_path = public, pg_temp as $$
declare r text; f text; pr text;
begin
  foreach r in array array['select', 'insert', 'update', 'delete', 'truncate', 'references', 'trigger'] loop
    if has_table_privilege('anon', 'public.pqc_keys260', r) or has_table_privilege('authenticated', 'public.pqc_keys260', r) then item := 'keys: client right ' || r; return next; end if;
  end loop;
  foreach r in array array['insert', 'update', 'delete', 'truncate'] loop
    if has_table_privilege('service_role', 'public.pqc_keys260', r) then item := 'keys: the service role may ' || r || ' directly'; return next; end if;
  end loop;
  if not exists (select 1 from pg_class c where c.oid = 'public.pqc_keys260'::regclass and c.relrowsecurity and c.relforcerowsecurity) then item := 'keys: row level security not forced'; return next; end if;
  if not exists (select 1 from pg_policy p where p.polrelid = 'public.pqc_keys260'::regclass and p.polname = 'pqc_keys260_deny_client' and not p.polpermissive) then
    item := 'keys: deny policy missing'; return next; end if;
  if (select count(*) from pg_trigger g where g.tgrelid = 'public.pqc_keys260'::regclass and g.tgenabled = 'A' and g.tgname in ('pqc_keys_guard260', 'pqc_keys_trunc260')) <> 2 then
    item := 'a key wall trigger is missing or not ENABLE ALWAYS'; return next; end if;
  if not exists (select 1 from pg_indexes i where i.schemaname = 'public' and i.indexname = 'pqc_keys260_one_active_per_mailbox')
     or not exists (select 1 from pg_indexes i where i.schemaname = 'public' and i.indexname = 'pqc_keys260_one_mailbox_per_key') then
    item := 'a uniqueness index of the active keys is missing'; return next; end if;
  foreach f in array array['pqc_key_publish260(uuid,uuid,uuid,bytea,boolean)', 'pqc_key_revoke260(uuid,uuid,uuid,text)', 'pqc_key_lookup260(text)', 'pqc_keys_list260(uuid,uuid)',
                           'pqc_key_drift260()', 'pqc_keys_guard260()'] loop
    if has_function_privilege('anon', 'public.' || f, 'execute') or has_function_privilege('authenticated', 'public.' || f, 'execute') then item := 'a client role may run ' || f; return next; end if;
  end loop;
  select p.prosrc into pr from pg_proc p join pg_namespace n on n.oid = p.pronamespace where n.nspname = 'public' and p.proname = 'pqc_key_publish260';
  if pr is null or pr not like '%pqc_plan_ok260%' or pr not like '%company_manager257%' or pr not like '%pqc_key_parse260%' or pr not like '%too_many%' or pr not like '%key_in_use%' then
    item := 'the publish door lost its plan gate, owner rule, parser, brake or key-in-use check'; return next; end if;
  select p.prosrc into pr from pg_proc p join pg_namespace n on n.oid = p.pronamespace where n.nspname = 'public' and p.proname = 'pqc_key_parse260';
  if pr is null or pr not like '%secret_key_refused%' or pr not like '%address_not_in_key%' or pr not like '%pqc_alg_len260%' or pr not like '%partial_length_refused%' then
    item := 'the key reader lost a refusal'; return next; end if;
  select p.prosrc into pr from pg_proc p join pg_namespace n on n.oid = p.pronamespace where n.nspname = 'public' and p.proname = 'pqc_plan_name_ok260';
  if pr is null or pr not like '%business_premium%' or pr not like '%business_max%' or pr like '%business_pro''%' or pr like '%''business''%' then
    item := 'the plan rule is no longer Business Premium and Business Max only'; return next; end if;
end;
$$;
revoke all on function public.pqc_wall_drift260() from public, anon, authenticated;
grant execute on function public.pqc_wall_drift260() to service_role;

create or replace function public.pqc_key_guard260() returns event_trigger
language plpgsql security definer set search_path = public, pg_temp as $$
declare r record; v text;
begin
  if tg_event = 'sql_drop' then
    for r in select object_type, object_identity from pg_event_trigger_dropped_objects() loop
      if (r.object_type = 'table' and r.object_identity = 'public.pqc_keys260')
         or (r.object_type = 'function' and coalesce(current_setting('anexo.e260_install', true), '') <> 'on'
             and r.object_identity ~ '^public\.pqc_(key_(parse|publish|revoke|lookup)|keys_guard|plan_name_ok|plan_ok|alg_len|fingerprint)260\(') then
        raise exception 'E260 guard: % may not be dropped (the senders need it); disable the event trigger pqc_key_guard260_drop on purpose first', r.object_identity using errcode = '42501';
      end if;
    end loop;
    return;
  end if;
  if coalesce(current_setting('anexo.e260_install', true), '') = 'on' then return; end if;
  if to_regclass('public.pqc_keys260') is not null and to_regprocedure('public.pqc_wall_drift260()') is not null then
    select string_agg(d.item, '; ') into v from public.pqc_wall_drift260() d;
    if v is not null then raise exception 'E260 guard: this statement would open a key wall (%); it is refused', v using errcode = '42501'; end if;
  end if;
end;
$$;
revoke all on function public.pqc_key_guard260() from public;
do $et$
begin
  begin
    if not exists (select 1 from pg_event_trigger where evtname = 'pqc_key_guard260') then
      create event trigger pqc_key_guard260 on ddl_command_end when tag in ('GRANT', 'REVOKE', 'ALTER TABLE', 'CREATE POLICY', 'ALTER POLICY', 'DROP POLICY', 'CREATE TRIGGER',
        'DROP TRIGGER', 'CREATE FUNCTION', 'ALTER FUNCTION', 'DROP INDEX') execute function public.pqc_key_guard260();
    end if;
    if not exists (select 1 from pg_event_trigger where evtname = 'pqc_key_guard260_drop') then
      create event trigger pqc_key_guard260_drop on sql_drop execute function public.pqc_key_guard260();
    end if;
    execute 'alter event trigger pqc_key_guard260 enable';
    execute 'alter event trigger pqc_key_guard260_drop enable';
  exception when insufficient_privilege then
    raise notice 'E260: the database owner may not make event triggers here; the walls stand without the DDL guard (the census watches them)';
  end;
end
$et$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 5. SELFTEST (every write undone with SQLSTATE P0E60): the reader with real byte layouts always; the data part when the live tables accept made-up rows.
--    REVERSE TEST (by hand on a scratch copy, 22 Dec 2026): guard off + a grant to authenticated + a plan rule that lets 'business' through made CHECK rows false;
--    running this file again repaired every row.
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function pg_temp.e260_ok(p_ok boolean, p_what text) returns void language plpgsql as $$
begin
  if p_ok is not true then raise exception 'E260 selftest FAILED: %', p_what; end if;
end;
$$;
-- a new-format packet with the shortest length form (RFC 9580 4.2.1)
create or replace function pg_temp.e260_pkt(p_tag integer, p_body bytea) returns bytea language plpgsql as $$
declare n integer := length(p_body); l integer;
begin
  if n < 192 then return set_byte('\x00'::bytea, 0, 192 | p_tag) || set_byte('\x00'::bytea, 0, n) || p_body; end if;
  if n < 8384 then l := n - 192; return set_byte('\x00'::bytea, 0, 192 | p_tag) || set_byte('\x00'::bytea, 0, (l >> 8) + 192) || set_byte('\x00'::bytea, 0, l & 255) || p_body; end if;
  return set_byte('\x00'::bytea, 0, 192 | p_tag) || '\xff'::bytea || int4send(n) || p_body;
end;
$$;
create or replace function pg_temp.e260_keybody(p_alg integer, p_time bigint, p_fill text) returns bytea language plpgsql as $$
begin
  return '\x06'::bytea || int4send(p_time::integer) || set_byte('\x00'::bytea, 0, p_alg) || int4send(public.pqc_alg_len260(p_alg))
         || decode(repeat(p_fill, public.pqc_alg_len260(p_alg)), 'hex');
end;
$$;
do $test$
declare t bigint := extract(epoch from now())::bigint - 100; addr text; sig bytea := '\x06001b0a00000000'::bytea; k bytea; k2 bytea; prim bytea; r jsonb;
        owner_ uuid := gen_random_uuid(); member_ uuid := gen_random_uuid(); stranger_ uuid := gen_random_uuid(); o1 uuid := gen_random_uuid(); o2 uuid := gen_random_uuid();
        d1 uuid := gen_random_uuid(); a1 uuid := gen_random_uuid(); a2 uuid := gen_random_uuid(); tag text := substr(replace(gen_random_uuid()::text, '-', ''), 1, 10);
        seeded boolean := true; refused boolean; j jsonb; kid uuid; s1 bigint;
begin
  addr := 'nauman@e260-' || tag || '.example.com';
  prim := pg_temp.e260_keybody(30, t, 'a1');
  k := pg_temp.e260_pkt(6, prim) || pg_temp.e260_pkt(2, sig) || pg_temp.e260_pkt(13, convert_to('Nauman <' || addr || '>', 'UTF8')) || pg_temp.e260_pkt(2, sig)
       || pg_temp.e260_pkt(14, pg_temp.e260_keybody(35, t, 'b2')) || pg_temp.e260_pkt(2, sig);
  -- THE READER: the genuine key
  r := public.pqc_key_parse260(k, addr);
  perform pg_temp.e260_ok((r ->> 'ok')::boolean and r ->> 'fp' = encode(sha256('\x9b'::bytea || int4send(length(prim)) || prim), 'hex') and (r ->> 'primary_alg')::int = 30
                          and r -> 'sub_algs' = '[35]'::jsonb and r ->> 'packets' = '6,2,13,2,14,2', 'the genuine v6 RFC 9980 key and its fingerprint: ' || r::text);
  perform pg_temp.e260_ok(public.pqc_key_parse260(k, upper(addr)) ->> 'ok' = 'true', 'the address is compared without case');
  perform pg_temp.e260_ok(length(prim) = 10 + 1984 and public.pqc_alg_len260(35) = 1216 and public.pqc_alg_len260(31) = 2649 and public.pqc_alg_len260(36) = 1624
                          and public.pqc_alg_len260(22) is null, 'the composite key material lengths of RFC 9980');
  -- REFUSALS of the reader
  perform pg_temp.e260_ok(public.pqc_key_parse260(k, 'other@e260.example.com') ->> 'reason' = 'address_not_in_key', 'REFUSED: a key that does not name this mailbox');
  perform pg_temp.e260_ok(public.pqc_key_parse260(pg_temp.e260_pkt(5, prim) || pg_temp.e260_pkt(2, sig), addr) ->> 'reason' = 'secret_key_refused', 'REFUSED: a SECRET key packet');
  perform pg_temp.e260_ok(public.pqc_key_parse260(substring(k from 1 for 900), addr) ->> 'reason' = 'truncated', 'REFUSED: a cut key');
  perform pg_temp.e260_ok(public.pqc_key_parse260(pg_temp.e260_pkt(6, '\x06'::bytea || int4send(t::integer) || '\x1b'::bytea || int4send(32) || decode(repeat('aa', 32), 'hex'))
                          || pg_temp.e260_pkt(2, sig), addr) ->> 'reason' = 'primary_not_pqc', 'REFUSED: a classic Ed25519 (27) primary key');
  perform pg_temp.e260_ok(public.pqc_key_parse260(pg_temp.e260_pkt(6, '\x04'::bytea || substring(prim from 2)) || pg_temp.e260_pkt(2, sig), addr) ->> 'reason' = 'not_v6', 'REFUSED: a version 4 key');
  perform pg_temp.e260_ok(public.pqc_key_parse260(pg_temp.e260_pkt(6, substring(prim from 1 for 1000)) || pg_temp.e260_pkt(2, sig), addr) ->> 'reason' = 'bad_key_material',
                          'REFUSED: a short ML-DSA key material');
  perform pg_temp.e260_ok(public.pqc_key_parse260(pg_temp.e260_pkt(6, prim) || pg_temp.e260_pkt(13, convert_to(addr, 'UTF8')), addr) ->> 'reason' = 'no_direct_key_signature',
                          'REFUSED: a v6 key without its direct-key signature');
  perform pg_temp.e260_ok(public.pqc_key_parse260(pg_temp.e260_pkt(6, prim) || pg_temp.e260_pkt(2, sig) || pg_temp.e260_pkt(13, convert_to(addr, 'UTF8')) || pg_temp.e260_pkt(2, sig), addr)
                          ->> 'reason' = 'no_pqc_encryption_subkey', 'REFUSED: a key with no ML-KEM encryption subkey');
  perform pg_temp.e260_ok(public.pqc_key_parse260(k || pg_temp.e260_pkt(14, pg_temp.e260_keybody(35, t, 'c3')), addr) ->> 'reason' = 'subkey_without_binding', 'REFUSED: a subkey without binding');
  perform pg_temp.e260_ok(public.pqc_key_parse260(k || pg_temp.e260_pkt(6, prim) || pg_temp.e260_pkt(2, sig), addr) ->> 'reason' = 'two_primary_keys', 'REFUSED: two primary keys');
  perform pg_temp.e260_ok(public.pqc_key_parse260('\x8505414141414141'::bytea || k, addr) ->> 'reason' = 'old_packet_format', 'REFUSED: the old packet format');
  perform pg_temp.e260_ok(public.pqc_key_parse260(set_byte('\x00'::bytea, 0, 198) || '\xe1'::bytea || k, addr) ->> 'reason' = 'partial_length_refused', 'REFUSED: a partial length');
  perform pg_temp.e260_ok(public.pqc_key_parse260(k || pg_temp.e260_pkt(17, '\x01'::bytea), addr) ->> 'reason' = 'packet_not_allowed', 'REFUSED: a user attribute packet');
  perform pg_temp.e260_ok(public.pqc_key_parse260(pg_temp.e260_pkt(6, pg_temp.e260_keybody(30, t + 9999, 'a1')) || pg_temp.e260_pkt(2, sig) || pg_temp.e260_pkt(13, convert_to(addr, 'UTF8'))
                          || pg_temp.e260_pkt(2, sig) || pg_temp.e260_pkt(14, pg_temp.e260_keybody(35, t + 9999, 'b2')) || pg_temp.e260_pkt(2, sig), addr)
                          ->> 'reason' = 'created_in_future', 'REFUSED: a key made in the future');
  perform pg_temp.e260_ok(public.pqc_key_parse260(null, addr) ->> 'reason' = 'empty' and public.pqc_key_parse260(k, 'no-at-sign') ->> 'reason' = 'bad_address', 'REFUSED: empty key, bad address');
  perform pg_temp.e260_ok(public.pqc_plan_name_ok260('business_max') and public.pqc_plan_name_ok260('Business_Premium ') and not public.pqc_plan_name_ok260('business_pro')
                          and not public.pqc_plan_name_ok260('business') and not public.pqc_plan_name_ok260('pro') and not public.pqc_plan_name_ok260('basic') and not public.pqc_plan_name_ok260(null),
                          'THE PLAN RULE: Business Premium and Business Max only (Basic, Pro, Business and Business Pro are outside)');
  perform pg_temp.e260_ok(public.pqc_reason_words260('secret_key_refused') like '%private key must stay on your device%', 'the plain words');
  perform pg_temp.e260_ok(public.pqc_key_lookup260('nobody-' || tag || '@example.com') ->> 'reason' = 'not_found', 'an unknown address: not_found');
  begin
    begin
      insert into auth.users (id, email) values (owner_, 'e260.owner.' || tag || '@anexomail.com'), (member_, 'e260.member.' || tag || '@anexomail.com'),
                                                (stranger_, 'e260.stranger.' || tag || '@anexomail.com');
      insert into public.organisations (id, name, slug, owner_id) values (o1, 'E260 selftest ' || tag, 'e260-' || tag, owner_);
      insert into public.organisations (id, name, slug, owner_id) values (o2, 'E260 selftest b ' || tag, 'e260b-' || tag, stranger_);
      insert into public.entitlement_state (user_id, plan, active_until) values (owner_, 'business_premium', null);
      insert into public.entitlement_state (user_id, plan, active_until) values (stranger_, 'business_pro', null);
      insert into public.org_members (org_id, user_id, email, role, status) values (o1, owner_, 'e260.owner.' || tag || '@anexomail.com', 'owner', 'active') on conflict do nothing;
      insert into public.org_members (org_id, user_id, email, role, status) values (o1, member_, 'e260.member.' || tag || '@anexomail.com', 'member', 'active') on conflict do nothing;
      insert into public.org_domains (id, org_id, domain, status, txt_ok, mx_ok, spf_ok, dkim_ok, dmarc_ok, verified_at)
        values (d1, o1, 'e260-' || tag || '.example.com', 'verified', true, true, true, true, true, now());
      insert into public.org_addresses (id, org_id, domain_id, local_part, address, kind, owner_user_id, active)
        values (a1, o1, d1, 'nauman', addr, 'mailbox', member_, true), (a2, o1, d1, 'sales', 'sales@e260-' || tag || '.example.com', 'shared', null, true);
    exception when others then
      seeded := false;
      raise notice 'E260 selftest: the live tables refused made-up rows (%); the data part is skipped', sqlerrm;
    end;
    if seeded then
      perform pg_temp.e260_ok(public.pqc_plan_ok260(o1) and not public.pqc_plan_ok260(o2), 'the package of the company: Premium yes, Business Pro no');
      perform pg_temp.e260_ok(public.pqc_key_publish260(o1, stranger_, a1, k) ->> 'reason' = 'not_allowed', 'REFUSED: a stranger publishes for the mailbox');
      perform pg_temp.e260_ok(public.pqc_key_publish260(o2, member_, a1, k) ->> 'reason' = 'not_allowed', 'REFUSED: the mailbox named under another company');
      perform pg_temp.e260_ok(public.pqc_key_publish260(o1, member_, a2, k) ->> 'reason' = 'not_allowed', 'REFUSED: a shared mailbox has no personal key');
      j := public.pqc_key_publish260(o1, member_, a1, k, true);
      perform pg_temp.e260_ok((j ->> 'dry_run')::boolean and not exists (select 1 from public.pqc_keys260 x where x.address_id = a1), 'DRY RUN writes nothing: ' || j::text);
      j := public.pqc_key_publish260(o1, member_, a1, k);
      perform pg_temp.e260_ok((j ->> 'ok')::boolean and (j ->> 'ledger_seq')::bigint > 0 and j ->> 'primary' = 'ML-DSA-65+Ed25519', 'the owner of the mailbox publishes: ' || j::text);
      kid := (j ->> 'id')::uuid; s1 := (j ->> 'ledger_seq')::bigint;
      perform pg_temp.e260_ok((public.pqc_key_publish260(o1, member_, a1, k) ->> 'unchanged')::boolean
                              and (select count(*) from public.org_system_ledger225 l where l.kind = 'pqc.key.publish' and l.payload ->> 'fp' = j ->> 'fp') = 1,
                              'IDEMPOTENT: the same key twice writes ONE ledger line');
      perform pg_temp.e260_ok(not ((select l.payload from public.org_system_ledger225 l where l.seq = s1) ? 'address')
                              and (select l.payload ->> 'addr256' from public.org_system_ledger225 l where l.seq = s1) = public.pqc_addr256_260(addr)
                              and (select l.payload::text from public.org_system_ledger225 l where l.seq = s1) not like '%@%', 'PRIVACY: the line names the address only by its SHA-256');
      r := public.pqc_key_lookup260(upper(addr));
      perform pg_temp.e260_ok((r ->> 'ok')::boolean and decode(r ->> 'key', 'base64') = k and r ->> 'key512' = encode(sha512(k), 'hex') and r -> 'encryption' = '["ML-KEM-768+X25519"]'::jsonb,
                              'the sender gets the key, its SHA-256 AND SHA-512 and its encryption algorithm');
      perform pg_temp.e260_ok(jsonb_array_length(public.pqc_keys_list260(o1, member_) -> 'mailboxes') = 1 and not (public.pqc_keys_list260(o1, member_) -> 'mailboxes' -> 0 -> 'key' ? 'key'),
                              'the page list: only my mailbox, no key bytes');
      perform pg_temp.e260_ok(jsonb_array_length(public.pqc_keys_list260(o1, owner_) -> 'mailboxes') = 1 and (public.pqc_keys_list260(o1, owner_) ->> 'manager')::boolean,
                              'the owner (a manager) sees the mailbox too');
      -- rotation keeps the history
      k2 := pg_temp.e260_pkt(6, pg_temp.e260_keybody(30, t + 1, 'c4')) || pg_temp.e260_pkt(2, sig) || pg_temp.e260_pkt(13, convert_to('<' || addr || '>', 'UTF8'))
            || pg_temp.e260_pkt(2, sig) || pg_temp.e260_pkt(14, pg_temp.e260_keybody(35, t + 1, 'd5')) || pg_temp.e260_pkt(2, sig);
      j := public.pqc_key_publish260(o1, owner_, a1, k2);
      perform pg_temp.e260_ok((j ->> 'replaced')::boolean and (select state from public.pqc_keys260 where id = kid) = 'replaced'
                              and (select count(*) from public.pqc_keys260 where address_id = a1 and state = 'active') = 1, 'ROTATION: the new key replaces the old one, the old one stays as history');
      perform pg_temp.e260_ok(public.pqc_key_publish260(o1, owner_, a1, k) ->> 'reason' is null or (public.pqc_key_publish260(o1, owner_, a1, k) ->> 'replaced')::boolean,
                              'an old key may come back only as a NEW publication (its own ledger line)');
      perform pg_temp.e260_ok(public.pqc_key_revoke260(o1, stranger_, (select id from public.pqc_keys260 where address_id = a1 and state = 'active'), 'lost device') ->> 'reason' = 'not_allowed',
                              'REFUSED: a stranger revokes');
      perform pg_temp.e260_ok(public.pqc_key_revoke260(o1, member_, (select id from public.pqc_keys260 where address_id = a1 and state = 'active'), 'x') ->> 'reason' = 'reason_3_to_200_characters',
                              'REFUSED: a revoke without a reason');
      j := public.pqc_key_revoke260(o1, member_, (select id from public.pqc_keys260 where address_id = a1 and state = 'active'), 'lost device');
      perform pg_temp.e260_ok((j ->> 'ok')::boolean and public.pqc_key_lookup260(addr) ->> 'reason' = 'not_found', 'REVOKED: the sender no longer gets it');
      perform pg_temp.e260_ok(public.pqc_key_revoke260(o1, member_, kid, 'again please') ->> 'reason' = 'already_ended', 'REFUSED: ending an ended key');
      j := public.pqc_key_publish260(o1, member_, a1, k2);
      perform pg_temp.e260_ok((j ->> 'ok')::boolean, 'a revoked key may be published again as a new line: ' || j::text);
      -- the plan ends: the key is kept (history) and reported, but never served
      update public.entitlement_state set plan = 'business_pro' where user_id = owner_;
      perform pg_temp.e260_ok(public.pqc_key_lookup260(addr) ->> 'reason' = 'not_found' and exists (select 1 from public.pqc_key_drift260() d where d.problem = 'plan_no_longer_premium_or_max'),
                              'PLAN ENDED: the key is not served and the census reports it');
      perform pg_temp.e260_ok(public.pqc_key_publish260(o1, member_, a1, k) ->> 'reason' = 'plan_not_entitled', 'REFUSED: publishing on Business Pro');
      update public.entitlement_state set plan = 'business_max' where user_id = owner_;
      perform pg_temp.e260_ok((public.pqc_key_lookup260(addr) ->> 'ok')::boolean, 'Business Max: served again');
      -- the mailbox is closed
      update public.org_addresses set active = false where id = a1;
      perform pg_temp.e260_ok(public.pqc_key_lookup260(addr) ->> 'reason' = 'not_found' and exists (select 1 from public.pqc_key_drift260() d where d.problem = 'active_key_on_closed_mailbox'),
                              'a closed mailbox: not served, reported');
      update public.org_addresses set active = true where id = a1;
      perform pg_temp.e260_ok((select bool_and(x.ok) from public.pqc_key_audit260() x), 'the self-audit: ' || coalesce((select string_agg(x.item, '; ') from public.pqc_key_audit260() x where not x.ok), 'all'));
      perform pg_temp.e260_ok((public.pqc_key_counts260() ->> 'active')::int >= 1 and (public.pqc_key_counts260() ->> 'revoked')::int >= 1, 'the counts');
      -- the off switch and the brake
      perform set_config('anexo.pqc_keys', 'off', true);
      perform pg_temp.e260_ok(public.pqc_key_publish260(o1, member_, a1, k) ->> 'reason' = 'off' and public.pqc_key_lookup260(addr) ->> 'reason' = 'off', 'REFUSED: the switch is off');
      perform set_config('anexo.pqc_keys', 'on', true);
      -- the walls
      refused := false;
      begin update public.pqc_keys260 set fp = repeat('0', 64) where address_id = a1; exception when others then refused := true; end;
      perform pg_temp.e260_ok(refused, 'REFUSED: changing a key');
      refused := false;
      begin
        perform set_config('anexo.e260_door', 'end', true);
        update public.pqc_keys260 set state = 'revoked', ended_at = now(), end_reason = 'x', key_bytes = k where id = kid;
      exception when others then refused := true; end;
      perform set_config('anexo.e260_door', '', true);
      perform pg_temp.e260_ok(refused, 'REFUSED: ending an ended key again, even through the door');
      refused := false;
      begin delete from public.pqc_keys260 where address_id = a1; exception when others then refused := true; end;
      perform pg_temp.e260_ok(refused, 'REFUSED: removing a key');
      refused := false;
      begin insert into public.pqc_keys260 (org_id, address_id, addr256, owner_id, actor, fp, primary_alg, sub_algs, key_bytes, key256, key512, key_created, ledger_seq)
            values (o1, a1, repeat('a', 64), member_, member_, repeat('b', 64), 30, '{35}', k, encode(sha256(k), 'hex'), encode(sha512(k), 'hex'), now(), 999999999);
      exception when others then refused := true; end;
      perform pg_temp.e260_ok(refused, 'REFUSED: a key written past the door');
    end if;
    raise exception using errcode = 'P0E60', message = 'E260 selftest rollback';
  exception when sqlstate 'P0E60' then
    null;
  end;
  raise notice 'E260 selftest passed%', case when seeded then ' (data part included)' else '' end;
end
$test$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 6. THE INSTALL LINE on the system ledger of E225, then the walls must stand
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
do $led$
declare h text; h5 text;
begin
  select encode(sha256(convert_to(p.prosrc, 'UTF8')), 'hex'), encode(sha512(convert_to(p.prosrc, 'UTF8')), 'hex') into h, h5
    from pg_proc p join pg_namespace n on n.oid = p.pronamespace where n.nspname = 'public' and p.proname = 'pqc_key_parse260';
  if not exists (select 1 from public.org_system_ledger225 l where l.kind = 'pqc.key.install' and l.payload ->> 'parser_sha256' = h) then
    perform public.org_ledger_append225('pqc.key.install', 'E260', jsonb_build_object('parser_sha256', h, 'parser_sha512', h5,
      'what', 'RFC 9980 post-quantum OpenPGP key directory for Business Premium and Business Max; the database reads the v6 key and recomputes its fingerprint'));
  end if;
end
$led$;

do $sw$ begin perform set_config('anexo.e260_install', 'off', false); end $sw$;
do $fin$
declare v text;
begin
  select string_agg(d.item, '; ') into v from public.pqc_wall_drift260() d;
  if v is not null then raise exception 'E260: a key wall does not stand after the install: %', v; end if;
end
$fin$;
