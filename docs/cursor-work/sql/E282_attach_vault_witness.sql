
-- E282_attach_vault_witness.sql  (26 Dec 2026, AWAM, every package; phase P7 K11.1 LV-14, lines V14-8 (B-11) and V14-9 (B-20))
-- HIS WORD (26 Dec 2026 05:36 PKT, copied): "NEXT YEH HAI V14-8 (B-11), V14-9 (B-20), V14-11 Witness b ka dastakhat, alert mail mein wohi head number, aur database
--   se seedha connection SQL E282 aur witness program Agla qadam. GATES KO NEXT PHASE KE SAB KUCH DAI DO." ... "Phir SQL E282 aur witness ke dastakhat (V14-8, V14-9).
--   YEH SQL OLD SQL AUR HUB KI SQL SE CONNECTED HO DONO KA COMPATIBILITY HO SQL DUNIYA KI SAB SE ADVANCE TECHNOLOGY CODES PE LIKHO AUR 1000LINES+ PE SQL LIKHO."
-- WHAT IT IS:
--   V14-8 (B-11): witness b (our own program on this server, its journal mirrored to his Storage Box, registered in E224 org_witnesses224) COSIGNS the head of the
--     E281 key copy record with Ed25519 AND ML-DSA-65 (C2SP tlog-cosignature). A browser that opens the Hub key copy card for the first time can then compare the head
--     it is shown with a head another machine has already seen and signed, instead of trusting the first answer it gets (the open loophole LV-13 of 26 Dec 00:59).
--     The head is EXACTLY the checkpoint the Hub card draws (AD85 cp.key_copy_checkpoint85): same origin "anexomail.com/attachment-key-copy", same leaf text,
--     same RFC 9162 tree, same base64 root, same short mark; the selftest proves the parity on any database where AD85 is installed.
--   V14-9 (B-20): every alert E281 opens is put on a mail list WITH the head number and the short mark of that moment; the engine signs the mail text with
--     Ed25519 AND ML-DSA-65 and hands it to the local mail server; the card, the look line, the cosignature and the mail all carry the same number and mark.
-- E-SERIES-READ: E281 (attach_vault_ledger281 seq, row256, row512: the leaves of the tree; attach_vault_alert281: what is mailed; attach_vault_now281 test clock;
--   P0E82 refusal code family; walls ENABLE ALWAYS, forced RLS, DDL guard, rights after the last function), E266 (wkd_witness_feed266 and wkd_witness_cosign266: the
--   witness door shape, 409 conflict on the held size, split-view evidence, the stale rule of 600 seconds, the 6618-hex ML-DSA-65 signature), E225 (org_witness_keys225
--   and the witness login, org_ledger_append225 install line with SHA-256 AND SHA-512), E224 (org_witnesses224 registry: own_server under anexomail.com or a
--   storage_box, insert-only, retire only), E249 (RFC 9162 MTH, PATH, SUBPROOF written step for step), E269 (recovery alert signed by the engine, mailed through the
--   local mail server, counted 0 when it can not leave), E276 (catalog race helper: rule 6), E278 (evidence vault, replica mode guarded on a managed database),
--   E280 (row hashes worked out again by the database when a line is written).
-- SCHEMA-FIRST: E281 (public.attach_vault_ledger281, public.attach_vault_alert281), E224 (public.org_witnesses224), E225 (public.org_witness_keys225(text),
--   public.org_ledger_append225(text,text,jsonb), public.org_system_ledger225), AD21 role cp_lookup (Hub read role on this database, only if it exists), AD85
--   (cp.key_copy_checkpoint85(timestamptz,bigint), read for the parity proof only, never changed); new tables attach_vault_cosig282, attach_vault_split282,
--   attach_vault_refusal282, attach_vault_mailto282, attach_vault_mail282 only.
-- ADVANCE-RESEARCH: [K11.1 V14-8] RFC 9162 section 2.1 (Merkle tree hash with 0x00 leaf and 0x01 node prefix, inclusion proof 2.1.3, consistency proof 2.1.4),
--   RFC 6962 reference tree of the Certificate Transparency code (known leaves and roots, used as a known-answer test), C2SP tlog-checkpoint (origin, size, base64
--   root, one line each), C2SP tlog-cosignature (cosignature/v1 and a time line before the checkpoint body; a witness signs only a head consistent with the one it
--   saw before), C2SP tlog-witness (the old size must equal the held size, else 409 with the held size; a smaller size is never signed), RFC 8032 Ed25519 and
--   FIPS 204 ML-DSA-65 verified by the engine before the door is reached (both must verify), RFC 5322 mail with a signed text block. [V14-9] the second channel
--   lesson of the Bybit incident (Feb 2025): a number that a second machine and a mail carry is how a changed screen is caught.
-- CHECK-FILE: docs/cursor-work/sql/CHECK_E282.sql
-- FUTURE: E282 is never edited after install; a new rule is a new E-file. A second outside witness is one more row of the E224 registry, no change here.
-- ONE STATEMENT INSTALL (his 26 Dec 2026 05:15 word): every statement of this file runs in order inside the ONE DO block below,
-- so the install switch and the helpers live for the whole run in every road (Supabase SQL editor, psql, the Hub SQL line).
do $one_e282$
begin
  execute $s0001$select set_config('anexo.e282_install', 'on', false)
$s0001$;
  execute $s0002$-- 0) ACL RACE GUARD (rule 6 of the SQL law): every rights and RLS statement runs through here and is retried on "tuple concurrently updated".
create or replace function pg_temp.e282_ddl(p_sql text) returns void language plpgsql as $f$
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
$f$
$s0002$;
  execute $s0003$do $need$
begin
  if to_regclass('public.attach_vault_ledger281') is null or to_regclass('public.attach_vault_alert281') is null or to_regprocedure('public.attach_vault_now281()') is null then
    raise exception 'E282 needs E281 first; run the SQL line, it runs them in number order';
  end if;
  if to_regclass('public.org_witnesses224') is null or to_regprocedure('public.org_witness_keys225(text)') is null then
    raise exception 'E282 needs the witness registry of E224 and E225 first';
  end if;
  -- the guard of the last install of this file is switched off for this run by its owner (the AD85 lesson of 26 Dec 2026); section 12 switches it on again ENABLE ALWAYS
  begin
    if exists (select 1 from pg_event_trigger where evtname = 'attach_vault_ddl282') then execute 'alter event trigger attach_vault_ddl282 disable'; end if;
    if exists (select 1 from pg_event_trigger where evtname = 'attach_vault_ddl282_drop') then execute 'alter event trigger attach_vault_ddl282_drop disable'; end if;
  exception when insufficient_privilege then raise notice 'E282: this role does not own the DDL guard; the install switch is used instead';
  end;
end
$need$
$s0003$;
  execute $s0004$-- 1) THE TREE (RFC 9162 section 2.1), written for both hashes, over the LEAF DATA of the E281 record -------------------------------------------------------------------
-- the leaf text is byte for byte the one of the Hub card (AD85 cp.key_copy_leaf_data85), so the head a witness signs is the head the card draws
create or replace function public.attach_vault_leaf_data282(p_seq bigint, p_row256 text, p_row512 text) returns bytea
language sql immutable strict set search_path = pg_catalog as $f$
  select convert_to('anexo-key-copy-line-v1|' || p_seq::text || '|' || p_row256 || '|' || p_row512, 'UTF8')
$f$
$s0004$;
  execute $s0005$create or replace function public.attach_vault_h282(p_alg text, p_data bytea) returns bytea
language sql immutable strict set search_path = pg_catalog as $f$
  select case p_alg when 'sha256' then sha256(p_data) when 'sha512' then sha512(p_data) end
$f$
$s0005$;
  execute $s0006$-- a leaf hash starts with 0x00 and a node hash with 0x01, so a node can never be passed off as a leaf (second preimage, RFC 9162 2.1.1)
create or replace function public.attach_vault_leaf282(p_alg text, p_data bytea) returns bytea
language sql immutable strict set search_path = pg_catalog, public as $f$
  select public.attach_vault_h282(p_alg, '\x00'::bytea || p_data)
$f$
$s0006$;
  execute $s0007$create or replace function public.attach_vault_node282(p_alg text, p_left bytea, p_right bytea) returns bytea
language sql immutable strict set search_path = pg_catalog, public as $f$
  select public.attach_vault_h282(p_alg, '\x01'::bytea || p_left || p_right)
$f$
$s0007$;
  execute $s0008$-- the largest power of two strictly smaller than n (the split point of RFC 9162 2.1.1)
create or replace function public.attach_vault_split_at282(n int) returns int
language plpgsql immutable strict set search_path = pg_catalog as $f$
declare k int := 1;
begin
  while k * 2 < n loop k := k * 2; end loop;
  return k;
end
$f$
$s0008$;
  execute $s0009$-- MTH over LEAF HASHES (already 0x00-prefixed and hashed); the empty tree is the hash of nothing
create or replace function public.attach_vault_mth282(p_alg text, p_hashes bytea[]) returns bytea
language plpgsql immutable set search_path = pg_catalog, public as $f$
declare n int := coalesce(array_length(p_hashes, 1), 0); k int;
begin
  if p_alg not in ('sha256', 'sha512') then raise exception 'E282: unknown hash %', p_alg using errcode = 'P0E83'; end if;
  if n = 0 then return public.attach_vault_h282(p_alg, ''::bytea); end if;
  if n = 1 then return p_hashes[1]; end if;
  k := public.attach_vault_split_at282(n);
  return public.attach_vault_node282(p_alg, public.attach_vault_mth282(p_alg, p_hashes[1:k]), public.attach_vault_mth282(p_alg, p_hashes[k + 1:n]));
end
$f$
$s0009$;
  execute $s0010$-- PATH(m, D[n]) (RFC 9162 2.1.3.1), m is 0-based; over leaf hashes
create or replace function public.attach_vault_path282(p_alg text, p_hashes bytea[], p_m int) returns bytea[]
language plpgsql immutable set search_path = pg_catalog, public as $f$
declare n int := coalesce(array_length(p_hashes, 1), 0); k int;
begin
  if n <= 1 then return '{}'::bytea[]; end if;
  k := public.attach_vault_split_at282(n);
  if p_m < k then return public.attach_vault_path282(p_alg, p_hashes[1:k], p_m) || public.attach_vault_mth282(p_alg, p_hashes[k + 1:n]); end if;
  return public.attach_vault_path282(p_alg, p_hashes[k + 1:n], p_m - k) || public.attach_vault_mth282(p_alg, p_hashes[1:k]);
end
$f$
$s0010$;
  execute $s0011$-- RFC 9162 2.1.3.2 step for step; any malformed input answers false, never an error
create or replace function public.attach_vault_incl_ok282(p_alg text, p_leaf bytea, p_index bigint, p_size bigint, p_root bytea, p_path bytea[]) returns boolean
language plpgsql immutable set search_path = pg_catalog, public as $f$
declare fn bigint; sn bigint; r bytea; el bytea;
begin
  if p_index is null or p_size is null or p_index < 0 or p_index >= p_size or p_leaf is null or p_root is null then return false; end if;
  fn := p_index; sn := p_size - 1; r := p_leaf;
  foreach el in array coalesce(p_path, '{}'::bytea[]) loop
    if sn = 0 then return false; end if;
    if (fn & 1) = 1 or fn = sn then
      r := public.attach_vault_node282(p_alg, el, r);
      if (fn & 1) = 0 then
        while (fn & 1) = 0 and fn <> 0 loop fn := fn >> 1; sn := sn >> 1; end loop;
      end if;
    else
      r := public.attach_vault_node282(p_alg, r, el);
    end if;
    fn := fn >> 1; sn := sn >> 1;
  end loop;
  return sn = 0 and r = p_root;
exception when others then
  return false;
end
$f$
$s0011$;
  execute $s0012$-- SUBPROOF(m, D[n], b) (RFC 9162 2.1.4.1); the consistency proof of size m inside size n is SUBPROOF(m, D[n], true)
create or replace function public.attach_vault_subproof282(p_alg text, p_hashes bytea[], p_m int, p_b boolean) returns bytea[]
language plpgsql immutable set search_path = pg_catalog, public as $f$
declare n int := coalesce(array_length(p_hashes, 1), 0); k int;
begin
  if p_m = n then
    if p_b then return '{}'::bytea[]; end if;
    return array[public.attach_vault_mth282(p_alg, p_hashes)];
  end if;
  k := public.attach_vault_split_at282(n);
  if p_m <= k then return public.attach_vault_subproof282(p_alg, p_hashes[1:k], p_m, p_b) || public.attach_vault_mth282(p_alg, p_hashes[k + 1:n]); end if;
  return public.attach_vault_subproof282(p_alg, p_hashes[k + 1:n], p_m - k, false) || public.attach_vault_mth282(p_alg, p_hashes[1:k]);
end
$f$
$s0012$;
  execute $s0013$-- RFC 9162 2.1.4.2 step for step
create or replace function public.attach_vault_cons_ok282(p_alg text, p_first bigint, p_second bigint, p_first_root bytea, p_second_root bytea, p_path bytea[]) returns boolean
language plpgsql immutable set search_path = pg_catalog, public as $f$
declare path bytea[]; fn bigint; sn bigint; fr bytea; sr bytea; c bytea; i int;
begin
  if p_first is null or p_second is null or p_first <= 0 or p_first >= p_second then return false; end if;
  path := coalesce(p_path, '{}'::bytea[]);
  if (p_first & (p_first - 1)) = 0 then path := array[p_first_root] || path; end if;
  if coalesce(array_length(path, 1), 0) = 0 then return false; end if;
  fn := p_first - 1; sn := p_second - 1;
  while (fn & 1) = 1 loop fn := fn >> 1; sn := sn >> 1; end loop;
  fr := path[1]; sr := path[1];
  for i in 2 .. coalesce(array_length(path, 1), 1) loop
    c := path[i];
    if sn = 0 then return false; end if;
    if (fn & 1) = 1 or fn = sn then
      fr := public.attach_vault_node282(p_alg, c, fr);
      sr := public.attach_vault_node282(p_alg, c, sr);
      if (fn & 1) = 0 then
        while (fn & 1) = 0 and fn <> 0 loop fn := fn >> 1; sn := sn >> 1; end loop;
      end if;
    else
      sr := public.attach_vault_node282(p_alg, sr, c);
    end if;
    fn := fn >> 1; sn := sn >> 1;
  end loop;
  return fr = p_first_root and sr = p_second_root and sn = 0;
exception when others then
  return false;
end
$f$
$s0013$;
  execute $s0014$-- 2) THE LEAVES OF THE E281 RECORD AND ITS CHECKPOINT ---------------------------------------------------------------------------------------------------------------
create or replace function public.attach_vault_leaves282(p_alg text, p_size bigint default null) returns bytea[]
language sql stable security definer set search_path = pg_catalog, public as $f$
  select coalesce(array_agg(public.attach_vault_leaf282(p_alg, public.attach_vault_leaf_data282(l.seq, l.row256, l.row512)) order by l.seq), '{}'::bytea[])
    from public.attach_vault_ledger281 l
   where p_size is null or l.seq <= p_size
$f$
$s0014$;
  execute $s0015$create or replace function public.attach_vault_size282() returns bigint
language sql stable security definer set search_path = pg_catalog, public as $f$
  select coalesce(max(seq), 0) from public.attach_vault_ledger281
$f$
$s0015$;
  execute $s0016$-- C2SP tlog-checkpoint body: origin, size, base64 root, each on its own line (the same text as AD85 cp.key_copy_checkpoint_text85)
create or replace function public.attach_vault_checkpoint_text282(p_size bigint, p_root256 text) returns text
language sql immutable strict set search_path = pg_catalog as $f$
  select 'anexomail.com/attachment-key-copy' || E'\n' || p_size::text || E'\n' || translate(encode(decode(p_root256, 'hex'), 'base64'), E'\n', '') || E'\n'
$f$
$s0016$;
  execute $s0017$-- the short mark for the second channel: the first 16 hex characters of the head in four groups (the same as AD85 cp.key_copy_mark85)
create or replace function public.attach_vault_mark282(p_root256 text) returns text
language sql immutable strict set search_path = pg_catalog as $f$
  select upper(substr(p_root256, 1, 4) || ' ' || substr(p_root256, 5, 4) || ' ' || substr(p_root256, 9, 4) || ' ' || substr(p_root256, 13, 4))
$f$
$s0017$;
  execute $s0018$create or replace function public.attach_vault_checkpoint282(p_size bigint default null) returns jsonb
language plpgsql stable security definer set search_path = pg_catalog, public as $f$
declare n bigint := coalesce(p_size, public.attach_vault_size282()); r256 text; r512 text;
begin
  if n < 0 or n > public.attach_vault_size282() then return jsonb_build_object('ok', false, 'refused', 'size_beyond_the_record'); end if;
  r256 := encode(public.attach_vault_mth282('sha256', public.attach_vault_leaves282('sha256', n)), 'hex');
  r512 := encode(public.attach_vault_mth282('sha512', public.attach_vault_leaves282('sha512', n)), 'hex');
  return jsonb_build_object('ok', true, 'origin', 'anexomail.com/attachment-key-copy', 'size', n, 'root256', r256, 'root512', r512,
                            'text', public.attach_vault_checkpoint_text282(n, r256), 'mark', public.attach_vault_mark282(r256));
end
$f$
$s0018$;
  execute $s0019$-- the consistency proof of an older size inside a newer one, in both hashes, as hex lists (what the witness checks before it signs)
create or replace function public.attach_vault_consistency282(p_old bigint, p_new bigint) returns jsonb
language plpgsql stable security definer set search_path = pg_catalog, public as $f$
declare h256 bytea[]; h512 bytea[];
begin
  if p_old is null or p_new is null or p_old < 1 or p_old >= p_new or p_new > public.attach_vault_size282() then return jsonb_build_object('ok', false, 'refused', 'sizes_out_of_range'); end if;
  h256 := public.attach_vault_leaves282('sha256', p_new);
  h512 := public.attach_vault_leaves282('sha512', p_new);
  return jsonb_build_object('ok', true, 'old', p_old, 'new', p_new,
    'path256', (select coalesce(jsonb_agg(encode(x, 'hex') order by o), '[]'::jsonb) from unnest(public.attach_vault_subproof282('sha256', h256, p_old::int, true)) with ordinality u(x, o)),
    'path512', (select coalesce(jsonb_agg(encode(x, 'hex') order by o), '[]'::jsonb) from unnest(public.attach_vault_subproof282('sha512', h512, p_old::int, true)) with ordinality u(x, o)));
end
$f$
$s0019$;
  execute $s0020$-- 3) THE COSIGNATURE TEXT (C2SP tlog-cosignature): "cosignature/v1", a time line, then the checkpoint body. The engine builds the same bytes (attvault_core::cosig_text).
create or replace function public.attach_vault_cosig_text282(p_size bigint, p_root256 text, p_ts bigint) returns text
language sql immutable strict set search_path = pg_catalog, public as $f$
  select 'cosignature/v1' || E'\n' || 'time ' || p_ts::text || E'\n' || public.attach_vault_checkpoint_text282(p_size, p_root256)
$f$
$s0020$;
  execute $s0021$-- 4) TABLES ---------------------------------------------------------------------------------------------------------------------------------------------------------
-- one cosignature per witness and size; a line of its own chain (per witness) with SHA-256 AND SHA-512, checked by the database when written
create table if not exists public.attach_vault_cosig282 (
  witness   text not null,
  size      bigint not null,
  root256   text not null,
  root512   text not null,
  ts        bigint not null,
  sig_ed    text not null,
  sig_pq    text not null,
  key_fp    text not null,
  text256   text not null,
  at        timestamptz not null default now(),
  prev256   text,
  prev512   text,
  row256    text not null,
  row512    text not null,
  primary key (witness, size),
  constraint attach_vault_cosig282_size  check (size between 1 and 9223372036854775806),
  constraint attach_vault_cosig282_root  check (root256 ~ '^[0-9a-f]{64}$' and root512 ~ '^[0-9a-f]{128}$'),
  constraint attach_vault_cosig282_ts    check (ts > 1700000000 and ts < 10000000000),
  constraint attach_vault_cosig282_sig   check (sig_ed ~ '^[0-9a-f]{128}$' and length(sig_pq) = 6618 and sig_pq ~ '^[0-9a-f]+$'),
  constraint attach_vault_cosig282_fp    check (key_fp ~ '^[0-9a-f]{16,64}$'),
  constraint attach_vault_cosig282_text  check (text256 ~ '^[0-9a-f]{64}$'),
  constraint attach_vault_cosig282_chain check (row256 ~ '^[0-9a-f]{64}$' and row512 ~ '^[0-9a-f]{128}$' and ((prev256 is null) = (prev512 is null)))
)
$s0021$;
  execute $s0022$-- split-view evidence: a witness held a head that the record does not have any more at that size (never deleted)
create table if not exists public.attach_vault_split282 (
  id        bigint generated always as identity primary key,
  witness   text not null,
  size      bigint not null check (size > 0),
  seen_root text not null check (seen_root ~ '^[0-9a-f]{64}$'),
  log_root  text not null check (log_root ~ '^[0-9a-f]{64}$'),
  at        timestamptz not null default now()
)
$s0022$;
  execute $s0023$-- refusals of the cosign door, counted by reason per day (the Hub sees numbers only)
create table if not exists public.attach_vault_refusal282 (
  day     date not null,
  reason  text not null,
  n       bigint not null default 0 check (n >= 0),
  primary key (day, reason),
  constraint attach_vault_refusal282_reason check (reason in ('unknown_witness', 'retired_witness', 'bad_request', 'bad_signature_shape', 'stale', 'conflict',
                                                              'smaller_than_held', 'size_beyond_the_record', 'root_differs', 'not_consistent', 'fingerprint_differs'))
)
$s0023$;
  execute $s0024$-- who gets the alert mail: a closed, small list written only through its door (dry run first)
create table if not exists public.attach_vault_mailto282 (
  address    text primary key,
  added_at   timestamptz not null default now(),
  reason     text not null,
  constraint attach_vault_mailto282_addr   check (address ~ '^[a-z0-9._%+-]{1,64}@[a-z0-9.-]{1,190}\.[a-z]{2,24}$'),
  constraint attach_vault_mailto282_reason check (length(btrim(reason)) between 10 and 300)
)
$s0024$;
  execute $s0025$-- the alert mail list (V14-9): one row per E281 alert, with the head number and mark of the moment it was put on the list; states only go forward
create table if not exists public.attach_vault_mail282 (
  id          bigint generated always as identity primary key,
  alert_id    bigint not null unique,
  kind        text not null,
  level       text not null,
  head_size   bigint not null check (head_size >= 0),
  head_root   text not null check (head_root ~ '^[0-9a-f]{64}$'),
  head_mark   text not null check (head_mark ~ '^[0-9A-F]{4} [0-9A-F]{4} [0-9A-F]{4} [0-9A-F]{4}$'),
  witnessed   int not null default 0 check (witnessed >= 0),
  state       text not null default 'queued',
  tries       int not null default 0 check (tries between 0 and 50),
  queued_at   timestamptz not null default now(),
  done_at     timestamptz,
  sent_to     int not null default 0 check (sent_to between 0 and 10),
  msg256      text,
  msg512      text,
  why         text,
  constraint attach_vault_mail282_state check (state in ('queued', 'sent', 'failed')),
  constraint attach_vault_mail282_done  check ((state = 'queued') = (done_at is null)),
  constraint attach_vault_mail282_hash  check ((msg256 is null) = (msg512 is null) and (msg256 is null or (msg256 ~ '^[0-9a-f]{64}$' and msg512 ~ '^[0-9a-f]{128}$'))),
  constraint attach_vault_mail282_sent  check (state <> 'sent' or (msg256 is not null and sent_to >= 1))
)
$s0025$;
  execute $s0026$create index if not exists attach_vault_mail282_queued on public.attach_vault_mail282 (queued_at) where state = 'queued'
$s0026$;
  execute $s0027$-- 5) THE CHAIN OF THE COSIGNATURES AND THE WALLS ----------------------------------------------------------------------------------------------------------------------
create or replace function public.attach_vault_cosig_row282(p_witness text, p_size bigint, p_root256 text, p_root512 text, p_ts bigint, p_sig_ed text, p_sig_pq text,
                                                           p_key_fp text, p_text256 text, p_p256 text, p_p512 text, p_alg text) returns text
language sql immutable set search_path = pg_catalog as $f$
  select encode(case when p_alg = 'sha512' then sha512(convert_to(x, 'UTF8')) else sha256(convert_to(x, 'UTF8')) end, 'hex')
    from (select concat_ws('|', 'anexo-vault-cosig-v282', p_witness, p_size::text, p_root256, p_root512, p_ts::text, p_sig_ed, p_sig_pq, p_key_fp, p_text256,
                           coalesce(p_p256, '-'), coalesce(p_p512, '-')) as x) y
$f$
$s0027$;
  execute $s0028$create or replace function public.attach_vault_cosig_wall282() returns trigger language plpgsql set search_path = pg_catalog, public as $f$
declare last public.attach_vault_cosig282;
begin
  if tg_op = 'TRUNCATE' then raise exception '% may not be truncated (refused)', tg_table_name using errcode = 'P0E83'; end if;
  if tg_op <> 'INSERT' then raise exception '%: a line is never changed or removed (refused: %)', tg_table_name, lower(tg_op) using errcode = 'P0E83'; end if;
  if coalesce(current_setting('anexo.e282_door', true), '') <> 'cosign' then
    raise exception '%: written only through attach_vault_cosign282 (refused)', tg_table_name using errcode = 'P0E83';
  end if;
  if tg_table_name = 'attach_vault_cosig282' then
    select * into last from public.attach_vault_cosig282 where witness = new.witness order by size desc limit 1;
    if last.size is not null and new.size <= last.size then raise exception 'attach_vault_cosig282: a witness only signs a larger head (refused)' using errcode = 'P0E83'; end if;
    if new.prev256 is distinct from last.row256 or new.prev512 is distinct from last.row512 then
      raise exception 'attach_vault_cosig282: the line before does not match (refused)' using errcode = 'P0E83';
    end if;
    if new.row256 <> public.attach_vault_cosig_row282(new.witness, new.size, new.root256, new.root512, new.ts, new.sig_ed, new.sig_pq, new.key_fp, new.text256, new.prev256, new.prev512, 'sha256')
       or new.row512 <> public.attach_vault_cosig_row282(new.witness, new.size, new.root256, new.root512, new.ts, new.sig_ed, new.sig_pq, new.key_fp, new.text256, new.prev256, new.prev512, 'sha512') then
      raise exception 'attach_vault_cosig282: the line hashes are wrong (refused)' using errcode = 'P0E83';
    end if;
    if new.text256 <> encode(sha256(convert_to(public.attach_vault_cosig_text282(new.size, new.root256, new.ts), 'UTF8')), 'hex') then
      raise exception 'attach_vault_cosig282: the cosignature text hash is wrong (refused)' using errcode = 'P0E83';
    end if;
  end if;
  return new;
end
$f$
$s0028$;
  execute $s0029$-- the mail list: a row is added only from an open E281 alert; afterwards only the state moves forward, once, through the done door
create or replace function public.attach_vault_mail_wall282() returns trigger language plpgsql set search_path = pg_catalog, public as $f$
begin
  if tg_op = 'TRUNCATE' then raise exception 'attach_vault_mail282 may not be truncated (refused)' using errcode = 'P0E83'; end if;
  if tg_op = 'DELETE' then raise exception 'attach_vault_mail282: a line is never removed (refused)' using errcode = 'P0E83'; end if;
  if coalesce(current_setting('anexo.e282_door', true), '') not in ('mail', 'install') then
    raise exception 'attach_vault_mail282: changed only through its doors (refused: %)', lower(tg_op) using errcode = 'P0E83';
  end if;
  if tg_op = 'UPDATE' then
    if (old.alert_id, old.kind, old.level, old.head_size, old.head_root, old.head_mark, old.witnessed, old.queued_at)
       is distinct from (new.alert_id, new.kind, new.level, new.head_size, new.head_root, new.head_mark, new.witnessed, new.queued_at) then
      raise exception 'attach_vault_mail282: what was put on the list never changes (refused)' using errcode = 'P0E83';
    end if;
    if old.state <> 'queued' and new.state is distinct from old.state then
      raise exception 'attach_vault_mail282: a finished line stays finished (refused)' using errcode = 'P0E83';
    end if;
    if old.state <> 'queued' and (new.msg256, new.msg512, new.sent_to, new.done_at) is distinct from (old.msg256, old.msg512, old.sent_to, old.done_at) then
      raise exception 'attach_vault_mail282: a finished line stays finished (refused)' using errcode = 'P0E83';
    end if;
  end if;
  return new;
end
$f$
$s0029$;
  execute $s0030$create or replace function public.attach_vault_mailto_wall282() returns trigger language plpgsql set search_path = pg_catalog, public as $f$
begin
  if tg_op = 'TRUNCATE' then raise exception 'attach_vault_mailto282 may not be truncated (refused)' using errcode = 'P0E83'; end if;
  if coalesce(current_setting('anexo.e282_door', true), '') <> 'mailto' then
    raise exception 'attach_vault_mailto282: changed only through attach_vault_mailto_set282 (refused)' using errcode = 'P0E83';
  end if;
  if tg_op = 'UPDATE' then raise exception 'attach_vault_mailto282: an address is added or removed, never changed (refused)' using errcode = 'P0E83'; end if;
  return case when tg_op = 'DELETE' then old else new end;
end
$f$
$s0030$;
  execute $s0031$create or replace function public.attach_vault_refusal_wall282() returns trigger language plpgsql set search_path = pg_catalog, public as $f$
begin
  if tg_op = 'TRUNCATE' then raise exception 'attach_vault_refusal282 may not be truncated (refused)' using errcode = 'P0E83'; end if;
  if tg_op = 'DELETE' then raise exception 'attach_vault_refusal282: a count is never removed (refused)' using errcode = 'P0E83'; end if;
  if coalesce(current_setting('anexo.e282_door', true), '') <> 'cosign' then raise exception 'attach_vault_refusal282: counted only by the cosign door (refused)' using errcode = 'P0E83'; end if;
  if tg_op = 'UPDATE' and (new.day <> old.day or new.reason <> old.reason or new.n < old.n) then raise exception 'attach_vault_refusal282: a count only grows (refused)' using errcode = 'P0E83'; end if;
  return new;
end
$f$
$s0031$;
  execute $s0032$do $w$
declare t record;
begin
  perform set_config('anexo.e282_install', 'on', false);
  for t in select * from (values ('attach_vault_cosig282', 'attach_vault_cosig_wall282'), ('attach_vault_split282', 'attach_vault_cosig_wall282'),
                                 ('attach_vault_mail282', 'attach_vault_mail_wall282'), ('attach_vault_mailto282', 'attach_vault_mailto_wall282'),
                                 ('attach_vault_refusal282', 'attach_vault_refusal_wall282')) v(tbl, fn) loop
    if not exists (select 1 from pg_trigger where tgname = t.tbl || '_wall' and tgrelid = ('public.' || t.tbl)::regclass) then
      execute format('create trigger %I before insert or update or delete on public.%I for each row execute function public.%I()', t.tbl || '_wall', t.tbl, t.fn);
    end if;
    if not exists (select 1 from pg_trigger where tgname = t.tbl || '_truncate' and tgrelid = ('public.' || t.tbl)::regclass) then
      execute format('create trigger %I before truncate on public.%I for each statement execute function public.%I()', t.tbl || '_truncate', t.tbl, t.fn);
    end if;
    -- ENABLE ALWAYS: replica mode does not pass a wall
    perform pg_temp.e282_ddl(format('alter table public.%I enable always trigger %I', t.tbl, t.tbl || '_wall'));
    perform pg_temp.e282_ddl(format('alter table public.%I enable always trigger %I', t.tbl, t.tbl || '_truncate'));
    perform pg_temp.e282_ddl(format('alter table public.%I enable row level security', t.tbl));
    perform pg_temp.e282_ddl(format('alter table public.%I force row level security', t.tbl));
    if not exists (select 1 from pg_policies where schemaname = 'public' and tablename = t.tbl and policyname = t.tbl || '_deny') then
      perform pg_temp.e282_ddl(format('create policy %I on public.%I as restrictive for all to anon, authenticated using (false) with check (false)', t.tbl || '_deny', t.tbl));
    end if;
    if not exists (select 1 from pg_policies where schemaname = 'public' and tablename = t.tbl and policyname = t.tbl || '_owner') then
      perform pg_temp.e282_ddl(format('create policy %I on public.%I for all to public using (true) with check (true)', t.tbl || '_owner', t.tbl));
    end if;
  end loop;
end
$w$
$s0032$;
  execute $s0033$-- 6) THE WITNESS DOORS (C2SP tlog-witness rules). The engine checks both signatures with the registered keys BEFORE it calls the cosign door. -------------------------
create or replace function public.attach_vault_refuse282(p_reason text) returns void
language plpgsql security definer set search_path = pg_catalog, public as $f$
begin
  perform set_config('anexo.e282_door', 'cosign', true);
  insert into public.attach_vault_refusal282 (day, reason, n) values (current_date, p_reason, 1)
  on conflict (day, reason) do update set n = public.attach_vault_refusal282.n + 1;
  perform set_config('anexo.e282_door', '', true);
end
$f$
$s0033$;
  execute $s0034$-- what a witness is asked to cosign: the newest checkpoint, the size it holds, and the consistency proof from that size (both hashes)
create or replace function public.attach_vault_witness_feed282(p_witness text) returns jsonb
language plpgsql stable security definer set search_path = pg_catalog, public as $f$
declare w record; held public.attach_vault_cosig282; ck jsonb; n bigint;
begin
  select * into w from public.org_witnesses224 x where x.witness = lower(btrim(coalesce(p_witness, ''))) and x.retired_at is null;
  if not found then return jsonb_build_object('ok', false, 'reason', 'unknown_witness'); end if;
  n := public.attach_vault_size282();
  if n = 0 then return jsonb_build_object('ok', false, 'reason', 'record_empty'); end if;
  select * into held from public.attach_vault_cosig282 where witness = w.witness order by size desc limit 1;
  ck := public.attach_vault_checkpoint282(n);
  return jsonb_build_object('ok', true, 'origin', ck ->> 'origin', 'old', coalesce(held.size, 0), 'old_root256', held.root256,
                            'size', n, 'root256', ck ->> 'root256', 'root512', ck ->> 'root512', 'text', ck ->> 'text', 'mark', ck ->> 'mark',
                            'consistency', case when coalesce(held.size, 0) > 0 and held.size < n then public.attach_vault_consistency282(held.size, n) end);
end
$f$
$s0034$;
  execute $s0035$-- the cosign door: registry, shape, time, held size (409), never smaller, the database works the roots out again from the record itself, split-view evidence kept
create or replace function public.attach_vault_cosign282(p_witness text, p_old bigint, p_size bigint, p_root256 text, p_ts bigint, p_sig_ed text, p_sig_pq text, p_key_fp text)
returns jsonb language plpgsql volatile security definer set search_path = pg_catalog, public as $f$
declare w record; held public.attach_vault_cosig282; r256 text; r512 text; old256 text; t256 text; now_s bigint;
begin
  select * into w from public.org_witnesses224 x where x.witness = lower(btrim(coalesce(p_witness, '')));
  if not found then perform public.attach_vault_refuse282('unknown_witness'); return jsonb_build_object('ok', false, 'status', 404, 'reason', 'unknown_witness'); end if;
  if w.retired_at is not null then perform public.attach_vault_refuse282('retired_witness'); return jsonb_build_object('ok', false, 'status', 403, 'reason', 'retired_witness'); end if;
  if coalesce(p_key_fp, '') <> w.key_fp then perform public.attach_vault_refuse282('fingerprint_differs'); return jsonb_build_object('ok', false, 'status', 403, 'reason', 'fingerprint_differs'); end if;
  if p_old is null or p_size is null or p_ts is null or p_old < 0 or p_size < 1 or p_old > p_size or coalesce(p_root256, '') !~ '^[0-9a-f]{64}$' then
    perform public.attach_vault_refuse282('bad_request'); return jsonb_build_object('ok', false, 'status', 400, 'reason', 'bad_request');
  end if;
  if coalesce(p_sig_ed, '') !~ '^[0-9a-f]{128}$' or not (length(coalesce(p_sig_pq, '')) = 6618 and p_sig_pq ~ '^[0-9a-f]+$') then
    perform public.attach_vault_refuse282('bad_signature_shape'); return jsonb_build_object('ok', false, 'status', 403, 'reason', 'bad_signature_shape');
  end if;
  now_s := floor(extract(epoch from public.attach_vault_now281()))::bigint;
  if abs(p_ts - now_s) > 600 then perform public.attach_vault_refuse282('stale'); return jsonb_build_object('ok', false, 'status', 422, 'reason', 'stale'); end if;
  -- one witness at a time (idempotent under a retry: the same head again is answered from the record)
  perform pg_advisory_xact_lock(hashtextextended('attach_vault_cosign282:' || w.witness, 0));
  select * into held from public.attach_vault_cosig282 where witness = w.witness order by size desc limit 1;
  if held.size is not null and held.size = p_size and held.root256 = p_root256 then
    return jsonb_build_object('ok', true, 'status', 200, 'witness', w.witness, 'size', p_size, 'root256', held.root256, 'written', false);
  end if;
  if coalesce(held.size, 0) <> p_old then
    perform public.attach_vault_refuse282('conflict'); return jsonb_build_object('ok', false, 'status', 409, 'reason', 'conflict', 'size', coalesce(held.size, 0));
  end if;
  if held.size is not null and p_size <= held.size then
    perform public.attach_vault_refuse282('smaller_than_held'); return jsonb_build_object('ok', false, 'status', 409, 'reason', 'smaller_than_held', 'size', held.size);
  end if;
  if p_size > public.attach_vault_size282() then
    perform public.attach_vault_refuse282('size_beyond_the_record'); return jsonb_build_object('ok', false, 'status', 422, 'reason', 'size_beyond_the_record');
  end if;
  -- the roots are worked out again from the record itself (stronger than trusting a proof)
  r256 := encode(public.attach_vault_mth282('sha256', public.attach_vault_leaves282('sha256', p_size)), 'hex');
  r512 := encode(public.attach_vault_mth282('sha512', public.attach_vault_leaves282('sha512', p_size)), 'hex');
  if r256 <> p_root256 then perform public.attach_vault_refuse282('root_differs'); return jsonb_build_object('ok', false, 'status', 422, 'reason', 'root_differs'); end if;
  if held.size is not null then
    old256 := encode(public.attach_vault_mth282('sha256', public.attach_vault_leaves282('sha256', held.size)), 'hex');
    if old256 <> held.root256 then
      perform set_config('anexo.e282_door', 'cosign', true);
      insert into public.attach_vault_split282 (witness, size, seen_root, log_root) values (w.witness, held.size, held.root256, old256);
      perform set_config('anexo.e282_door', '', true);
      perform public.attach_vault_refuse282('not_consistent');
      return jsonb_build_object('ok', false, 'status', 422, 'reason', 'not_consistent');
    end if;
  end if;
  t256 := encode(sha256(convert_to(public.attach_vault_cosig_text282(p_size, r256, p_ts), 'UTF8')), 'hex');
  perform set_config('anexo.e282_door', 'cosign', true);
  insert into public.attach_vault_cosig282 (witness, size, root256, root512, ts, sig_ed, sig_pq, key_fp, text256, prev256, prev512, row256, row512)
  values (w.witness, p_size, r256, r512, p_ts, p_sig_ed, p_sig_pq, w.key_fp, t256, held.row256, held.row512,
          public.attach_vault_cosig_row282(w.witness, p_size, r256, r512, p_ts, p_sig_ed, p_sig_pq, w.key_fp, t256, held.row256, held.row512, 'sha256'),
          public.attach_vault_cosig_row282(w.witness, p_size, r256, r512, p_ts, p_sig_ed, p_sig_pq, w.key_fp, t256, held.row256, held.row512, 'sha512'));
  perform set_config('anexo.e282_door', '', true);
  return jsonb_build_object('ok', true, 'status', 200, 'witness', w.witness, 'size', p_size, 'root256', r256, 'mark', public.attach_vault_mark282(r256),
                            'text', public.attach_vault_cosig_text282(p_size, r256, p_ts), 'written', true);
end
$f$
$s0035$;
  execute $s0036$-- every cosignature chain verifies (per witness, SHA-256 AND SHA-512); the first broken line is named
create or replace function public.attach_vault_cosig_verify282() returns jsonb
language plpgsql stable security definer set search_path = pg_catalog, public as $f$
declare r public.attach_vault_cosig282; prev public.attach_vault_cosig282; n int := 0; wname text := null;
begin
  for r in select * from public.attach_vault_cosig282 order by witness, size loop
    if wname is distinct from r.witness then prev := null; wname := r.witness; end if;
    n := n + 1;
    if r.prev256 is distinct from prev.row256 or r.prev512 is distinct from prev.row512
       or r.row256 <> public.attach_vault_cosig_row282(r.witness, r.size, r.root256, r.root512, r.ts, r.sig_ed, r.sig_pq, r.key_fp, r.text256, r.prev256, r.prev512, 'sha256')
       or r.row512 <> public.attach_vault_cosig_row282(r.witness, r.size, r.root256, r.root512, r.ts, r.sig_ed, r.sig_pq, r.key_fp, r.text256, r.prev256, r.prev512, 'sha512') then
      return jsonb_build_object('ok', false, 'broken_at', jsonb_build_object('witness', r.witness, 'size', r.size), 'lines', n);
    end if;
    prev := r;
  end loop;
  return jsonb_build_object('ok', true, 'lines', n);
end
$f$
$s0036$;
  execute $s0037$-- how many of our witnesses stand behind the newest head, and the newest head each one signed (numbers, sizes and marks only; the Hub may read it)
create or replace function public.attach_vault_witnessed282() returns jsonb
language plpgsql stable security definer set search_path = pg_catalog, public as $f$
declare v_n bigint := public.attach_vault_size282(); ck jsonb;
begin
  ck := public.attach_vault_checkpoint282(v_n);
  return jsonb_build_object('schema', 'e282.witnessed.v1', 'size', v_n, 'root256', ck ->> 'root256', 'mark', ck ->> 'mark',
    'witnesses', (select count(*) from public.org_witnesses224 w where w.retired_at is null),
    'witnessed_now', (select count(distinct c.witness) from public.attach_vault_cosig282 c join public.org_witnesses224 w on w.witness = c.witness and w.retired_at is null
                       where c.size = v_n and c.root256 = ck ->> 'root256'),
    'newest', (select coalesce(jsonb_agg(jsonb_build_object('witness', x.witness, 'kind', x.kind, 'size', x.size, 'mark', public.attach_vault_mark282(x.root256),
                                                           'at', to_char(x.at at time zone 'UTC', 'YYYY-MM-DD"T"HH24:MI:SS"Z"')) order by x.witness), '[]'::jsonb)
                 from (select distinct on (c.witness) c.witness, w.kind, c.size, c.root256, c.at from public.attach_vault_cosig282 c
                         join public.org_witnesses224 w on w.witness = c.witness order by c.witness, c.size desc) x),
    'split_views', (select count(*) from public.attach_vault_split282),
    'refused_today', (select coalesce(sum(r.n), 0) from public.attach_vault_refusal282 r where r.day = current_date),
    'chain', public.attach_vault_cosig_verify282() -> 'ok');
end
$f$
$s0037$;
  execute $s0038$-- 7) THE ALERT MAIL (V14-9 / B-20) --------------------------------------------------------------------------------------------------------------------------------------
-- the recipients: added or removed only through this door, dry run first; the reason is required; at most 5
create or replace function public.attach_vault_mailto_set282(p_add text[], p_remove text[], p_reason text, p_apply boolean default false) returns jsonb
language plpgsql security definer set search_path = pg_catalog, public as $f$
declare a text; now_list text[]; add_list text[] := '{}'; rem_list text[] := '{}';
begin
  if p_reason is null or length(btrim(p_reason)) not between 10 and 300 then return jsonb_build_object('ok', false, 'refused', 'reason_required'); end if;
  foreach a in array coalesce(p_add, '{}') loop
    a := lower(btrim(a));
    if a !~ '^[a-z0-9._%+-]{1,64}@[a-z0-9.-]{1,190}\.[a-z]{2,24}$' then return jsonb_build_object('ok', false, 'refused', 'address_shape', 'address', a); end if;
    add_list := add_list || a;
  end loop;
  foreach a in array coalesce(p_remove, '{}') loop rem_list := rem_list || lower(btrim(a)); end loop;
  select coalesce(array_agg(address order by address), '{}') into now_list from public.attach_vault_mailto282;
  if (select count(*) from (select unnest(now_list) except select unnest(rem_list) union select unnest(add_list)) z) > 5 then
    return jsonb_build_object('ok', false, 'refused', 'at_most_five');
  end if;
  if not p_apply then return jsonb_build_object('ok', true, 'dry_run', true, 'now', to_jsonb(now_list), 'add', to_jsonb(add_list), 'remove', to_jsonb(rem_list)); end if;
  perform pg_advisory_xact_lock(hashtext('attach_vault_mailto282'));
  perform set_config('anexo.e282_door', 'mailto', true);
  delete from public.attach_vault_mailto282 where address = any(rem_list);
  insert into public.attach_vault_mailto282 (address, reason) select x, btrim(p_reason) from unnest(add_list) x on conflict (address) do nothing;
  perform set_config('anexo.e282_door', '', true);
  if to_regprocedure('public.org_ledger_append225(text,text,jsonb)') is not null then
    execute 'select public.org_ledger_append225($1, $2, $3)' using 'vault.mailto282', 'E282',
      jsonb_build_object('added', jsonb_array_length(to_jsonb(add_list)), 'removed', jsonb_array_length(to_jsonb(rem_list)),
                         'list256', encode(sha256(convert_to(array_to_string(array(select address from public.attach_vault_mailto282 order by address), ','), 'UTF8')), 'hex'));
  end if;
  return jsonb_build_object('ok', true, 'dry_run', false, 'count', (select count(*) from public.attach_vault_mailto282));
end
$f$
$s0038$;
  execute $s0039$-- every alert opened by E281 that is not on the list yet is put on it with the head of THIS moment (idempotent: the alert id is unique)
create or replace function public.attach_vault_mail_queue282() returns int
language plpgsql security definer set search_path = pg_catalog, public as $f$
declare a record; ck jsonb; n int := 0; wnow int;
begin
  perform pg_advisory_xact_lock(hashtext('attach_vault_mail282'));
  for a in select al.id, al.kind, al.level from public.attach_vault_alert281 al
            where not exists (select 1 from public.attach_vault_mail282 m where m.alert_id = al.id)
              and al.opened_at > now() - interval '30 days'
            order by al.id limit 50 loop
    ck := coalesce(ck, public.attach_vault_checkpoint282(null));
    wnow := coalesce(wnow, ((public.attach_vault_witnessed282()) ->> 'witnessed_now')::int);
    perform set_config('anexo.e282_door', 'mail', true);
    insert into public.attach_vault_mail282 (alert_id, kind, level, head_size, head_root, head_mark, witnessed)
    values (a.id, a.kind, a.level, (ck ->> 'size')::bigint, ck ->> 'root256', ck ->> 'mark', wnow)
    on conflict (alert_id) do nothing;
    perform set_config('anexo.e282_door', '', true);
    n := n + 1;
  end loop;
  return n;
end
$f$
$s0039$;
  execute $s0040$-- the plain words of one mail (no technology word, no key, no address); the engine signs exactly this text
create or replace function public.attach_vault_mail_text282(p_id bigint) returns text
language sql stable security definer set search_path = pg_catalog, public as $f$
  select concat_ws(E'\n',
    'Anexomail attachment key copy: ' || case m.level when 'critical' then 'urgent notice' when 'high' then 'important notice' else 'notice' end,
    '',
    'What happened: ' || case m.kind
      when 'machine.enrolled' then 'a new server machine joined the key copy.'
      when 'machine.refused'  then 'a second server machine was refused.'
      when 'vault.read'       then 'the lock of the key copy was read.'
      when 'copy.missing'     then 'the key copy on the backup storage is missing.'
      when 'copy.mismatch'    then 'the key copy on the backup storage does not match.'
      when 'check.late'       then 'the daily check of the key copy is late.'
      when 'test.failed'      then 'the monthly open test of the key copy failed.'
      when 'test.late'        then 'the monthly open test of the key copy is late.'
      when 'rotate.due'       then 'the key copy is due for renewal.'
      when 'reads.limit'      then 'the daily read limit of the lock was reached.'
      when 'vault.missing'    then 'the lock store could not be reached.'
      else 'a key copy notice was opened.' end,
    'Notice number: ' || m.alert_id::text,
    'Record head number: ' || m.head_size::text,
    'Record mark: ' || m.head_mark,
    'Seen by our second machine: ' || m.witnessed::text || ' of ' || (select count(*) from public.org_witnesses224 w where w.retired_at is null)::text,
    'Time (UTC): ' || to_char(m.queued_at at time zone 'UTC', 'YYYY-MM-DD HH24:MI'),
    '',
    'Compare the head number and the mark with the Security Vault of the Resolution Hub. If they differ, the screen you are looking at is not the real record.')
    from public.attach_vault_mail282 m where m.id = p_id
$f$
$s0040$;
  execute $s0041$-- what the engine should send now: queued lines with their text, and the recipients
create or replace function public.attach_vault_mail_due282(p_limit int default 10) returns jsonb
language plpgsql security definer set search_path = pg_catalog, public as $f$
declare q int;
begin
  q := public.attach_vault_mail_queue282();
  return jsonb_build_object('ok', true, 'queued_now', q,
    'to', (select coalesce(jsonb_agg(address order by address), '[]'::jsonb) from public.attach_vault_mailto282),
    'mails', (select coalesce(jsonb_agg(jsonb_build_object('id', m.id, 'alert', m.alert_id, 'size', m.head_size, 'mark', m.head_mark, 'level', m.level,
                                                           'text', public.attach_vault_mail_text282(m.id)) order by m.id), '[]'::jsonb)
                from (select * from public.attach_vault_mail282 where state = 'queued' order by id limit greatest(1, least(coalesce(p_limit, 10), 50))) m));
end
$f$
$s0041$;
  execute $s0042$-- the engine reports one mail: sent (with the hashes of the exact signed text) or not sent; with no recipient yet the line STAYS queued (never faked as sent, never lost)
create or replace function public.attach_vault_mail_done282(p_id bigint, p_sent_to int, p_msg256 text, p_msg512 text, p_why text default null) returns jsonb
language plpgsql security definer set search_path = pg_catalog, public as $f$
declare m public.attach_vault_mail282; t text; new_state text;
begin
  perform pg_advisory_xact_lock(hashtext('attach_vault_mail282'));
  select * into m from public.attach_vault_mail282 where id = p_id for update;
  if not found then return jsonb_build_object('ok', false, 'refused', 'unknown_mail'); end if;
  if m.state <> 'queued' then return jsonb_build_object('ok', true, 'written', false, 'state', m.state); end if;
  t := public.attach_vault_mail_text282(p_id);
  if coalesce(p_sent_to, 0) >= 1 then
    if p_msg256 is distinct from encode(sha256(convert_to(t, 'UTF8')), 'hex') or p_msg512 is distinct from encode(sha512(convert_to(t, 'UTF8')), 'hex') then
      return jsonb_build_object('ok', false, 'refused', 'text_hash_differs');
    end if;
    new_state := 'sent';
  elsif not exists (select 1 from public.attach_vault_mailto282) then
    return jsonb_build_object('ok', true, 'written', false, 'state', 'queued', 'reason', 'no_recipient_yet');
  elsif m.tries + 1 >= 12 then
    new_state := 'failed';
  else
    perform set_config('anexo.e282_door', 'mail', true);
    update public.attach_vault_mail282 set tries = tries + 1, why = left(coalesce(p_why, 'not sent'), 120) where id = p_id;
    perform set_config('anexo.e282_door', '', true);
    return jsonb_build_object('ok', true, 'written', true, 'state', 'queued', 'tries', m.tries + 1);
  end if;
  perform set_config('anexo.e282_door', 'mail', true);
  update public.attach_vault_mail282
     set state = new_state, done_at = now(), sent_to = greatest(0, least(coalesce(p_sent_to, 0), 10)), tries = tries + 1,
         msg256 = case when new_state = 'sent' then p_msg256 end, msg512 = case when new_state = 'sent' then p_msg512 end,
         why = left(coalesce(p_why, new_state), 120)
   where id = p_id;
  perform set_config('anexo.e282_door', '', true);
  return jsonb_build_object('ok', true, 'written', true, 'state', new_state);
end
$f$
$s0042$;
  execute $s0043$-- 8) CENSUS, DRIFT, SELF-AUDIT ------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.attach_vault_census282() returns jsonb
language sql stable security definer set search_path = pg_catalog, public as $f$
  select jsonb_build_object(
    'cosignatures', (select count(*) from public.attach_vault_cosig282),
    'witnesses_signing', (select count(distinct witness) from public.attach_vault_cosig282),
    'split_views', (select count(*) from public.attach_vault_split282),
    'refusals_30d', (select coalesce(sum(n), 0) from public.attach_vault_refusal282 where day > current_date - 30),
    'mail', (select coalesce(jsonb_object_agg(state, n), '{}'::jsonb) from (select state, count(*) as n from public.attach_vault_mail282 group by state) s),
    'recipients', (select count(*) from public.attach_vault_mailto282))
$f$
$s0043$;
  execute $s0044$create or replace function public.attach_vault_drift282() returns table (what text, n bigint)
language plpgsql stable security definer set search_path = pg_catalog, public as $f$
begin
  return query
  select 'wall not ENABLE ALWAYS: ' || g.tgname, 1::bigint from pg_trigger g
   where g.tgrelid in (select c.oid from pg_class c where c.relnamespace = 'public'::regnamespace and c.relname in
                       ('attach_vault_cosig282', 'attach_vault_split282', 'attach_vault_mail282', 'attach_vault_mailto282', 'attach_vault_refusal282'))
     and not g.tgisinternal and g.tgenabled <> 'A'
  union all
  select 'row level security not forced: ' || c.relname, 1 from pg_class c
   where c.relnamespace = 'public'::regnamespace and c.relname in ('attach_vault_cosig282', 'attach_vault_split282', 'attach_vault_mail282', 'attach_vault_mailto282', 'attach_vault_refusal282')
     and not (c.relrowsecurity and c.relforcerowsecurity)
  union all
  select 'a client role has a right on ' || c.relname, 1 from pg_class c cross join (values ('anon'), ('authenticated')) r(role)
   where c.relnamespace = 'public'::regnamespace and c.relname in ('attach_vault_cosig282', 'attach_vault_split282', 'attach_vault_mail282', 'attach_vault_mailto282', 'attach_vault_refusal282')
     and exists (select 1 from pg_roles where rolname = r.role) and has_table_privilege(r.role, c.oid, 'select,insert,update,delete')
  union all
  select 'a client role may run ' || p.proname, 1 from pg_proc p cross join (values ('anon'), ('authenticated')) r(role)
   where p.pronamespace = 'public'::regnamespace and p.proname ~ '^attach_vault_[a-z_0-9]*282$'
     and exists (select 1 from pg_roles where rolname = r.role) and has_function_privilege(r.role, p.oid, 'execute')
  union all
  select 'a cosignature chain is broken', 1 where not (public.attach_vault_cosig_verify282() ->> 'ok')::boolean
  union all
  select 'a cosigned head is not in the record any more', count(*) from public.attach_vault_cosig282 c
   where c.size > public.attach_vault_size282()
  having count(*) > 0
  union all
  select 'a mail was marked sent without its text hashes', count(*) from public.attach_vault_mail282 where state = 'sent' and msg256 is null having count(*) > 0
  union all
  select 'an open E281 alert of the last day is not on the mail list', count(*) from public.attach_vault_alert281 a
   where a.opened_at between now() - interval '1 day' and now() - interval '30 minutes' and not exists (select 1 from public.attach_vault_mail282 m where m.alert_id = a.id)
  having count(*) > 0
  union all
  select 'an alert on the chart does not stand on the chained record, or the Hub count differs from the record', 1 where not (public.attach_vault_alerts_real282(30) ->> 'ok')::boolean
  union all
  select 'the DDL guard is not ENABLE ALWAYS', 1 where exists (select 1 from pg_event_trigger where evtname in ('attach_vault_ddl282', 'attach_vault_ddl282_drop') and evtenabled <> 'A');
end
$f$
$s0044$;
  execute $s0045$create or replace function public.attach_vault_audit282() returns jsonb
language sql stable security definer set search_path = pg_catalog, public as $f$
  select jsonb_build_object('ok', not exists (select 1 from public.attach_vault_drift282()),
                            'drift', (select coalesce(jsonb_agg(jsonb_build_object('what', what, 'n', n)), '[]'::jsonb) from public.attach_vault_drift282()),
                            'chain', public.attach_vault_cosig_verify282(), 'census', public.attach_vault_census282())
$f$
$s0045$;
  execute $s0046$-- 9) PARITY WITH THE HUB (AD85): the head this file gives a witness is the head the Hub card draws -----------------------------------------------------------------------
create or replace function public.attach_vault_hub_parity282() returns jsonb
language plpgsql stable security definer set search_path = pg_catalog, public as $f$
declare mine jsonb; hub jsonb;
begin
  if to_regprocedure('cp.key_copy_checkpoint85(timestamp with time zone,bigint)') is null then return jsonb_build_object('ok', true, 'hub', 'not_installed'); end if;
  mine := public.attach_vault_checkpoint282(null);
  execute 'select cp.key_copy_checkpoint85(now(), 0)' into hub;
  return jsonb_build_object('ok', (hub ->> 'size')::bigint = (mine ->> 'size')::bigint and hub ->> 'root256' = mine ->> 'root256' and hub ->> 'root512' = mine ->> 'root512'
                                  and hub ->> 'text' = mine ->> 'text' and hub ->> 'mark' = mine ->> 'mark',
                            'hub', 'installed', 'size', mine ->> 'size', 'mark', mine ->> 'mark');
end
$f$
$s0046$;
  execute $s0047$-- 9b) NO MADE-UP NUMBER ON THE ALERT CHART (his 26 Dec 2026 05:55 word: "YEH GRAPH FAKE MOCK DATA DIKHTA HAI DATABASE MAIN YEH LOCKED KERO KE NO FAKE NO
-- MOCK DATA ... USE KO VERIFY KIYA JAYE GA"): every alert the Hub chart counts must stand on the CHAINED E281 record (an alert.open line with its id, written by
-- attach_vault_alert_open281 in the same transaction); the day counts the Hub reads (AD84 cp.attach_vault_alerts) must equal a recount of the table; the answer
-- carries the SHA-256 AND SHA-512 of the alert ids it stands on, so a changed or invented row can not pass unseen.
create or replace function public.attach_vault_alerts_real282(p_days int default 30) returns jsonb
language plpgsql stable security definer set search_path = pg_catalog, public as $f$
declare ids text; unbacked bigint; days jsonb; hub jsonb; hub_days jsonb; same boolean := true;
begin
  if p_days is null or p_days not between 1 and 90 then return jsonb_build_object('ok', false, 'refused', 'days_out_of_range'); end if;
  select string_agg(a.id::text, ',' order by a.id) into ids from public.attach_vault_alert281 a where a.opened_at > now() - make_interval(days => p_days);
  select count(*) into unbacked from public.attach_vault_alert281 a
   where a.opened_at > now() - make_interval(days => p_days)
     and not exists (select 1 from public.attach_vault_ledger281 l where l.kind = 'alert.open' and l.detail ->> 'alert' = a.id::text and l.detail ->> 'kind' = a.kind);
  select coalesce(jsonb_object_agg(d, n order by d), '{}'::jsonb) into days
    from (select (a.opened_at at time zone 'UTC')::date::text as d, count(*) as n from public.attach_vault_alert281 a
           where a.opened_at > now() - make_interval(days => p_days) group by 1) x;
  if to_regprocedure('cp.attach_vault_alerts(integer)') is not null then
    execute 'select cp.attach_vault_alerts($1)' into hub using p_days;
    select coalesce(jsonb_object_agg(d, n order by d), '{}'::jsonb) into hub_days
      from (select r ->> 'day' as d, sum((r ->> 'opened')::bigint) as n from jsonb_array_elements(hub -> 'rows') r group by 1) y;
    same := hub_days = days;
  end if;
  return jsonb_build_object('ok', unbacked = 0 and same and (public.attach_vault_verify281() ->> 'ok')::boolean,
                            'days', days, 'total', (select coalesce(sum(value::bigint), 0) from jsonb_each_text(days)),
                            'unbacked', unbacked, 'hub_equal', same, 'record_verifies', (public.attach_vault_verify281() ->> 'ok')::boolean,
                            'ids256', encode(sha256(convert_to(coalesce(ids, ''), 'UTF8')), 'hex'), 'ids512', encode(sha512(convert_to(coalesce(ids, ''), 'UTF8')), 'hex'));
end
$f$
$s0047$;
  execute $s0048$-- 10) DDL GUARD: walls, forced RLS and doors can not be dropped or switched off outside this install --------------------------------------------------------------------
create or replace function public.attach_vault_guard282() returns event_trigger language plpgsql security definer set search_path = pg_catalog, public as $f$
declare r record;
begin
  if coalesce(current_setting('anexo.e282_install', true), '') = 'on' then return; end if;
  if tg_event = 'sql_drop' then
    for r in select * from pg_event_trigger_dropped_objects() loop
      if r.object_identity ~ 'attach_vault_[a-z_0-9]*282' then
        raise exception 'E282 guard: % may not be dropped (refused)', r.object_identity using errcode = 'P0E83';
      end if;
    end loop;
  elsif exists (select 1 from pg_trigger where tgname ~ '^attach_vault_[a-z_]*282_(wall|truncate)$' and tgenabled <> 'A')
     or exists (select 1 from pg_class where relname ~ '^attach_vault_[a-z_]*282$' and relkind = 'r' and relnamespace = 'public'::regnamespace and not (relrowsecurity and relforcerowsecurity))
     or exists (select 1 from pg_roles r2 where r2.rolname in ('anon', 'authenticated') and exists (select 1 from pg_class c where c.relname ~ '^attach_vault_[a-z_]*282$'
                and c.relkind = 'r' and c.relnamespace = 'public'::regnamespace and has_table_privilege(r2.rolname, c.oid, 'select'))) then
    raise exception 'E282 guard: the witness walls stay ENABLE ALWAYS, row level security stays forced and no client role gets a right (refused)' using errcode = 'P0E83';
  end if;
end
$f$
$s0048$;
  execute $s0049$do $g$
begin
  if not exists (select 1 from pg_event_trigger where evtname = 'attach_vault_ddl282') then
    begin
      create event trigger attach_vault_ddl282 on ddl_command_end when tag in ('ALTER TABLE', 'DROP TRIGGER', 'ALTER TRIGGER', 'GRANT') execute function public.attach_vault_guard282();
    exception when insufficient_privilege then raise notice 'E282: event triggers are not allowed for this role; walls and forced RLS still stand';
    end;
  end if;
  if not exists (select 1 from pg_event_trigger where evtname = 'attach_vault_ddl282_drop') then
    begin
      create event trigger attach_vault_ddl282_drop on sql_drop execute function public.attach_vault_guard282();
    exception when insufficient_privilege then null;
    end;
  end if;
end
$g$
$s0049$;
  execute $s0050$-- 11) RIGHTS (after the last function): nothing for clients; the engine (service_role) gets the doors, the Hub role cp_lookup may read the witnessed answer --------------
do $r$
declare f text; doors text[] := array[
  'public.attach_vault_witness_feed282(text)', 'public.attach_vault_cosign282(text,bigint,bigint,text,bigint,text,text,text)',
  'public.attach_vault_witnessed282()', 'public.attach_vault_mail_due282(integer)', 'public.attach_vault_mail_done282(bigint,integer,text,text,text)',
  'public.attach_vault_mailto_set282(text[],text[],text,boolean)', 'public.attach_vault_census282()', 'public.attach_vault_audit282()',
  'public.attach_vault_drift282()', 'public.attach_vault_checkpoint282(bigint)', 'public.attach_vault_consistency282(bigint,bigint)',
  'public.attach_vault_cosig_verify282()', 'public.attach_vault_hub_parity282()', 'public.attach_vault_alerts_real282(integer)'];
begin
  perform set_config('anexo.e282_install', 'on', false);
  for f in select p.oid::regprocedure::text from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname ~ '^attach_vault_[a-z_0-9]*282$' loop
    perform pg_temp.e282_ddl(format('revoke all on function %s from public', f));
    if exists (select 1 from pg_roles where rolname = 'anon') then perform pg_temp.e282_ddl(format('revoke all on function %s from anon', f)); end if;
    if exists (select 1 from pg_roles where rolname = 'authenticated') then perform pg_temp.e282_ddl(format('revoke all on function %s from authenticated', f)); end if;
    if exists (select 1 from pg_roles where rolname = 'service_role') then perform pg_temp.e282_ddl(format('revoke all on function %s from service_role', f)); end if;
  end loop;
  foreach f in array array['attach_vault_cosig282', 'attach_vault_split282', 'attach_vault_mail282', 'attach_vault_mailto282', 'attach_vault_refusal282'] loop
    perform pg_temp.e282_ddl(format('revoke all on table public.%I from public', f));
    if exists (select 1 from pg_roles where rolname = 'anon') then perform pg_temp.e282_ddl(format('revoke all on table public.%I from anon', f)); end if;
    if exists (select 1 from pg_roles where rolname = 'authenticated') then perform pg_temp.e282_ddl(format('revoke all on table public.%I from authenticated', f)); end if;
    if exists (select 1 from pg_roles where rolname = 'service_role') then perform pg_temp.e282_ddl(format('revoke all on table public.%I from service_role', f)); end if;
  end loop;
  if exists (select 1 from pg_roles where rolname = 'service_role') then
    foreach f in array doors loop perform pg_temp.e282_ddl(format('grant execute on function %s to service_role', f)); end loop;
  end if;
  if exists (select 1 from pg_roles where rolname = 'cp_lookup') then
    perform pg_temp.e282_ddl('grant execute on function public.attach_vault_witnessed282() to cp_lookup');
    perform pg_temp.e282_ddl('grant execute on function public.attach_vault_alerts_real282(integer) to cp_lookup');
  end if;
end
$r$
$s0050$;
  execute $s0051$-- the guard on again, ENABLE ALWAYS (it was switched off for this run at the top)
do $on$
begin
  if exists (select 1 from pg_event_trigger where evtname = 'attach_vault_ddl282') then execute 'alter event trigger attach_vault_ddl282 enable always'; end if;
  if exists (select 1 from pg_event_trigger where evtname = 'attach_vault_ddl282_drop') then execute 'alter event trigger attach_vault_ddl282_drop enable always'; end if;
end
$on$
$s0051$;
  execute $s0052$-- 12) THE INSTALL LINE on the E225 system ledger, once per body of this file --------------------------------------------------------------------------------------------
do $i$
declare b text; h256 text; h512 text; seen boolean;
begin
  select string_agg(p.proname || '(' || pg_get_function_identity_arguments(p.oid) || ')' || E'\n' || p.prosrc, E'\n' order by p.proname, p.oid) into b from pg_proc p
   where p.pronamespace = 'public'::regnamespace and p.proname ~ '^attach_vault_[a-z_0-9]*282$';
  h256 := encode(sha256(convert_to(b, 'UTF8')), 'hex');
  h512 := encode(sha512(convert_to(b, 'UTF8')), 'hex');
  if to_regprocedure('public.org_ledger_append225(text,text,jsonb)') is not null and to_regclass('public.org_system_ledger225') is not null then
    execute 'select exists (select 1 from public.org_system_ledger225 where kind = $1 and payload ->> ''body256'' = $2)' into seen using 'vault.witness282', h256;
    if not seen then
      execute 'select public.org_ledger_append225($1, $2, $3)' using 'vault.witness282', 'E282',
        jsonb_build_object('what', 'K11.1 V14-8 and V14-9: witness b cosigns the key copy head, the alert mail carries it (his 26 Dec 2026 05:36 word)', 'body256', h256, 'body512', h512);
    end if;
  end if;
end
$i$
$s0052$;
  execute $s0053$-- the alerts E281 already opened in the last 30 days go on the mail list now, with the head of this moment (the engine sends them once a recipient is set)
select public.attach_vault_mail_queue282()
$s0053$;
  execute $s0054$-- 13) SELFTEST (rolled back): known RFC answers, every pair of sizes up to 20 in both hashes, parity with the Hub, the whole cosign and mail story with refusals ------
do $st$
declare
  facts int := 0; refused int := 0; lv256 bytea[]; lv512 bytea[]; i int; m int; p bytea[]; r1 bytea; r2 bytea; j jsonb; wname text := 'witness-selftest.anexomail.com';
  ref text[] := array['', '00', '10', '2021', '3031', '40414243', '5051525354555657', '606162636465666768696a6b6c6d6e6f'];
  v_ts bigint; ck jsonb; mid bigint; t text; edsig text := repeat('a', 128); pqsig text := repeat('b', 6618); fp text := repeat('c', 32); v_alert bigint;
begin
  perform set_config('anexo.e282_install', 'off', true);

  -- KNOWN ANSWERS (RFC 6962 reference tree): the tree of this file is the RFC tree, not only a tree that agrees with itself
  select array_agg(public.attach_vault_leaf282('sha256', decode(x, 'hex')) order by o) into lv256 from unnest(ref) with ordinality u(x, o);
  if encode(public.attach_vault_mth282('sha256', lv256[1:1]), 'hex') <> '6e340b9cffb37a989ca544e6bb780a2c78901d3fb33738768511a30617afa01d' then raise exception 'E282 selftest: RFC tree of 1 leaf'; end if; facts := facts + 1;
  if encode(public.attach_vault_mth282('sha256', lv256[1:2]), 'hex') <> 'fac54203e7cc696cf0dfcb42c92a1d9dbaf70ad9e621f4bd8d98662f00e3c125' then raise exception 'E282 selftest: RFC tree of 2 leaves'; end if; facts := facts + 1;
  if encode(public.attach_vault_mth282('sha256', lv256[1:3]), 'hex') <> 'aeb6bcfe274b70a14fb067a5e5578264db0fa9b51af5e0ba159158f329e06e77' then raise exception 'E282 selftest: RFC tree of 3 leaves'; end if; facts := facts + 1;
  if encode(public.attach_vault_mth282('sha256', lv256), 'hex') <> '5dc9da79a70659a9ad559cb701ded9a2ab9d823aad2f4960cfe370eff4604328' then raise exception 'E282 selftest: RFC tree of 8 leaves'; end if; facts := facts + 1;
  if encode(public.attach_vault_mth282('sha256', '{}'), 'hex') <> 'e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855' then raise exception 'E282 selftest: the empty tree is SHA-256 of nothing'; end if; facts := facts + 1;

  -- PROPERTY PROOF: every inclusion proof and every consistency proof of every pair of sizes up to 20 verifies, in SHA-256 AND SHA-512, and a changed byte fails
  select array_agg(public.attach_vault_leaf282('sha256', convert_to('leaf ' || g, 'UTF8')) order by g),
         array_agg(public.attach_vault_leaf282('sha512', convert_to('leaf ' || g, 'UTF8')) order by g) into lv256, lv512 from generate_series(1, 20) g;
  for i in 1 .. 20 loop
    r1 := public.attach_vault_mth282('sha256', lv256[1:i]);
    r2 := public.attach_vault_mth282('sha512', lv512[1:i]);
    for m in 0 .. i - 1 loop
      if not public.attach_vault_incl_ok282('sha256', lv256[m + 1], m, i, r1, public.attach_vault_path282('sha256', lv256[1:i], m)) then raise exception 'E282 selftest: inclusion % of % (sha256)', m, i; end if;
      if not public.attach_vault_incl_ok282('sha512', lv512[m + 1], m, i, r2, public.attach_vault_path282('sha512', lv512[1:i], m)) then raise exception 'E282 selftest: inclusion % of % (sha512)', m, i; end if;
      facts := facts + 2;
    end loop;
    if i > 1 and public.attach_vault_incl_ok282('sha256', lv256[2], 0, i, r1, public.attach_vault_path282('sha256', lv256[1:i], 0)) then raise exception 'E282 selftest: a wrong leaf passed'; end if;
    for m in 1 .. i - 1 loop
      p := public.attach_vault_subproof282('sha256', lv256[1:i], m, true);
      if not public.attach_vault_cons_ok282('sha256', m, i, public.attach_vault_mth282('sha256', lv256[1:m]), r1, p) then raise exception 'E282 selftest: consistency % to % (sha256)', m, i; end if;
      p := public.attach_vault_subproof282('sha512', lv512[1:i], m, true);
      if not public.attach_vault_cons_ok282('sha512', m, i, public.attach_vault_mth282('sha512', lv512[1:m]), r2, p) then raise exception 'E282 selftest: consistency % to % (sha512)', m, i; end if;
      if public.attach_vault_cons_ok282('sha512', m, i, public.attach_vault_mth282('sha512', lv512[2:m + 1]), r2, p) then raise exception 'E282 selftest: a rewritten old tree passed % to %', m, i; end if;
      facts := facts + 3;
    end loop;
  end loop;

  -- THE CHECKPOINT: same text format as the Hub card; the cosignature text is C2SP cosignature/v1 over it
  if public.attach_vault_checkpoint_text282(3, repeat('0', 64)) <> E'anexomail.com/attachment-key-copy\n3\nAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA=\n' then raise exception 'E282 selftest: checkpoint text'; end if; facts := facts + 1;
  if public.attach_vault_cosig_text282(3, repeat('0', 64), 1798000000) <> E'cosignature/v1\ntime 1798000000\nanexomail.com/attachment-key-copy\n3\nAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA=\n' then raise exception 'E282 selftest: cosignature text'; end if; facts := facts + 1;
  if public.attach_vault_mark282(repeat('ab', 32)) <> 'ABAB ABAB ABAB ABAB' then raise exception 'E282 selftest: mark'; end if; facts := facts + 1;

  -- PARITY WITH THE HUB (AD85) where it is installed
  j := public.attach_vault_hub_parity282();
  if not (j ->> 'ok')::boolean then raise exception 'E282 selftest: the head differs from the Hub card head (AD85) %', j; end if; facts := facts + 1;

  -- THE STORY (inside this rolled-back block): a test witness, a record of at least two lines, cosign, grow, cosign again, every refusal
  insert into public.org_witnesses224 (witness, kind, host, key_fp, ed_pub, pq_pub) values (wname, 'own_server', 'witness-selftest.anexomail.com', fp, 'selftest-ed', 'selftest-pq');
  perform public.attach_vault_note281('policy.set', null, null, jsonb_build_object('why', 'E282 selftest line one'));
  perform public.attach_vault_note281('policy.set', null, null, jsonb_build_object('why', 'E282 selftest line two'));
  v_ts := floor(extract(epoch from public.attach_vault_now281()))::bigint;
  j := public.attach_vault_witness_feed282(wname);
  if not (j ->> 'ok')::boolean or (j ->> 'old')::bigint <> 0 then raise exception 'E282 selftest: feed of a new witness %', j; end if; facts := facts + 1;
  ck := public.attach_vault_checkpoint282((j ->> 'size')::bigint - 1);
  j := public.attach_vault_cosign282(wname, 0, (ck ->> 'size')::bigint, ck ->> 'root256', v_ts, edsig, pqsig, fp);
  if not (j ->> 'ok')::boolean or not (j ->> 'written')::boolean then raise exception 'E282 selftest: first cosignature %', j; end if; facts := facts + 1;
  j := public.attach_vault_cosign282(wname, 0, (ck ->> 'size')::bigint, ck ->> 'root256', v_ts, edsig, pqsig, fp);
  if not (j ->> 'ok')::boolean or (j ->> 'written')::boolean then raise exception 'E282 selftest: the same head again must be answered without a second line %', j; end if; facts := facts + 1;
  j := public.attach_vault_witness_feed282(wname);
  if (j ->> 'old')::bigint <> (ck ->> 'size')::bigint or j -> 'consistency' is null or not ((j -> 'consistency') ->> 'ok')::boolean then raise exception 'E282 selftest: feed after one cosignature %', j; end if; facts := facts + 1;
  -- the witness checks the growth proof the feed gives (as the program does) before it signs the bigger head
  if not public.attach_vault_cons_ok282('sha256', (j ->> 'old')::bigint, (j ->> 'size')::bigint, decode(j ->> 'old_root256', 'hex'), decode(j ->> 'root256', 'hex'),
                                        array(select decode(x, 'hex') from jsonb_array_elements_text((j -> 'consistency') -> 'path256') x)) then
    raise exception 'E282 selftest: the feed growth proof does not verify';
  end if; facts := facts + 1;
  j := public.attach_vault_cosign282(wname, (ck ->> 'size')::bigint, (j ->> 'size')::bigint, j ->> 'root256', v_ts, edsig, pqsig, fp);
  if not (j ->> 'ok')::boolean or not (j ->> 'written')::boolean then raise exception 'E282 selftest: the bigger head %', j; end if; facts := facts + 1;
  if not (public.attach_vault_cosig_verify282() ->> 'ok')::boolean or (public.attach_vault_cosig_verify282() ->> 'lines')::int < 2 then raise exception 'E282 selftest: the cosignature chain'; end if; facts := facts + 1;
  if ((public.attach_vault_witnessed282()) ->> 'witnessed_now')::int < 1 then raise exception 'E282 selftest: witnessed now'; end if; facts := facts + 1;

  -- REFUSALS of the door (answered, counted, never written)
  j := public.attach_vault_cosign282('nobody.anexomail.com', 0, 1, repeat('0', 64), v_ts, edsig, pqsig, fp);
  if (j ->> 'reason') = 'unknown_witness' then refused := refused + 1; else raise exception 'E282 selftest: unknown witness %', j; end if;
  j := public.attach_vault_cosign282(wname, 99, 100, repeat('0', 64), v_ts, edsig, pqsig, fp);
  if (j ->> 'reason') = 'conflict' then refused := refused + 1; else raise exception 'E282 selftest: conflict %', j; end if;
  j := public.attach_vault_cosign282(wname, public.attach_vault_size282(), public.attach_vault_size282() + 5, repeat('0', 64), v_ts, edsig, pqsig, fp);
  if (j ->> 'reason') = 'size_beyond_the_record' then refused := refused + 1; else raise exception 'E282 selftest: beyond the record %', j; end if;
  j := public.attach_vault_cosign282(wname, public.attach_vault_size282(), public.attach_vault_size282(), repeat('0', 64), v_ts - 4000, edsig, pqsig, fp);
  if (j ->> 'reason') = 'stale' then refused := refused + 1; else raise exception 'E282 selftest: stale %', j; end if;
  j := public.attach_vault_cosign282(wname, public.attach_vault_size282(), public.attach_vault_size282(), repeat('0', 64), v_ts, 'zz', pqsig, fp);
  if (j ->> 'reason') = 'bad_signature_shape' then refused := refused + 1; else raise exception 'E282 selftest: signature shape %', j; end if;
  j := public.attach_vault_cosign282(wname, public.attach_vault_size282(), public.attach_vault_size282(), repeat('0', 64), v_ts, edsig, pqsig, repeat('d', 32));
  if (j ->> 'reason') = 'fingerprint_differs' then refused := refused + 1; else raise exception 'E282 selftest: fingerprint %', j; end if;
  perform public.attach_vault_note281('policy.set', null, null, jsonb_build_object('why', 'E282 selftest line three'));
  j := public.attach_vault_cosign282(wname, public.attach_vault_size282() - 1, public.attach_vault_size282(), repeat('0', 64), v_ts, edsig, pqsig, fp);
  if (j ->> 'reason') = 'root_differs' then refused := refused + 1; else raise exception 'E282 selftest: root differs %', j; end if;
  if (select coalesce(sum(n), 0) from public.attach_vault_refusal282 where day = current_date) < 7 then raise exception 'E282 selftest: refusals are not counted'; end if; facts := facts + 1;

  -- REFUSALS of the walls
  begin insert into public.attach_vault_cosig282 (witness, size, root256, root512, ts, sig_ed, sig_pq, key_fp, text256, row256, row512)
        values (wname, 999, repeat('0', 64), repeat('0', 128), v_ts, edsig, pqsig, fp, repeat('0', 64), repeat('0', 64), repeat('0', 128));
        raise exception 'E282 selftest: no refusal of a cosignature written past the door';
  exception when sqlstate 'P0E83' then refused := refused + 1; end;
  begin update public.attach_vault_cosig282 set ts = ts + 1 where witness = wname; raise exception 'E282 selftest: no refusal of a changed cosignature';
  exception when sqlstate 'P0E83' then refused := refused + 1; end;
  begin delete from public.attach_vault_cosig282 where witness = wname; raise exception 'E282 selftest: no refusal of a removed cosignature';
  exception when sqlstate 'P0E83' then refused := refused + 1; end;
  begin truncate public.attach_vault_split282; raise exception 'E282 selftest: no refusal of a truncate';
  exception when sqlstate 'P0E83' then refused := refused + 1; end;

  -- THE MAIL (V14-9): an alert of E281 goes on the list with the head of this moment; the text carries the head number and the mark; a sent line stays sent
  v_alert := public.attach_vault_alert_open281('vault.read', 'high', jsonb_build_object('why', 'E282 selftest'));
  j := public.attach_vault_mail_due282(10);
  select m2.id into mid from public.attach_vault_mail282 m2 where m2.alert_id = v_alert order by m2.id desc limit 1;
  if mid is null then raise exception 'E282 selftest: the alert was not put on the mail list'; end if; facts := facts + 1;
  t := public.attach_vault_mail_text282(mid);
  if position('Record head number: ' || public.attach_vault_size282()::text in t) = 0 or position('Record mark: ' || public.attach_vault_mark282((public.attach_vault_checkpoint282(null)) ->> 'root256') in t) = 0 then
    raise exception 'E282 selftest: the mail does not carry the head number and the mark of the card';
  end if; facts := facts + 1;
  if t ~* '(sha-?256|sha-?512|ed25519|ml-dsa|rfc|merkle|checkpoint|postgres|supabase|rust)' then raise exception 'E282 selftest: a technology word in the mail text'; end if; facts := facts + 1;
  j := public.attach_vault_mail_done282(mid, 1, repeat('0', 64), repeat('0', 128), null);
  if (j ->> 'refused') = 'text_hash_differs' then refused := refused + 1; else raise exception 'E282 selftest: a wrong text hash was accepted %', j; end if;
  perform set_config('anexo.e282_door', 'mailto', true);
  insert into public.attach_vault_mailto282 (address, reason) values ('selftest@anexomail.com', 'E282 selftest recipient');
  perform set_config('anexo.e282_door', '', true);
  j := public.attach_vault_mail_done282(mid, 1, encode(sha256(convert_to(t, 'UTF8')), 'hex'), encode(sha512(convert_to(t, 'UTF8')), 'hex'), null);
  if (j ->> 'state') <> 'sent' then raise exception 'E282 selftest: a sent mail %', j; end if; facts := facts + 1;
  begin
    perform set_config('anexo.e282_door', 'mail', true);
    update public.attach_vault_mail282 set state = 'queued', done_at = null where id = mid;
    perform set_config('anexo.e282_door', '', true);
    raise exception 'E282 selftest: no refusal, a sent mail went back to queued';
  exception when sqlstate 'P0E83' then refused := refused + 1; perform set_config('anexo.e282_door', '', true); end;
  begin delete from public.attach_vault_mail282 where id = mid; raise exception 'E282 selftest: no refusal of a removed mail line';
  exception when sqlstate 'P0E83' then refused := refused + 1; end;
  j := public.attach_vault_mailto_set282(array['not an address'], null, 'E282 selftest refusal', false);
  if (j ->> 'refused') = 'address_shape' then refused := refused + 1; else raise exception 'E282 selftest: a bad address was accepted %', j; end if;
  j := public.attach_vault_mailto_set282(array['a@anexomail.com'], null, 'short', false);
  if (j ->> 'refused') = 'reason_required' then refused := refused + 1; else raise exception 'E282 selftest: a missing reason was accepted %', j; end if;
  j := public.attach_vault_mailto_set282(array['a@anexomail.com'], null, 'E282 selftest dry run of the recipients', false);
  if not (j ->> 'dry_run')::boolean or exists (select 1 from public.attach_vault_mailto282 where address = 'a@anexomail.com') then raise exception 'E282 selftest: the dry run wrote'; end if; facts := facts + 1;

  -- NO MADE-UP NUMBER: the alert just opened stands on the chained record and is counted; an alert row written past the door (an invented number) is caught
  j := public.attach_vault_alerts_real282(30);
  if not (j ->> 'ok')::boolean or (j ->> 'unbacked')::bigint <> 0 or (j ->> 'total')::bigint < 1 then raise exception 'E282 selftest: the alert chart proof %', j; end if; facts := facts + 1;
  perform set_config('anexo.e281_door', 'on', true);
  insert into public.attach_vault_alert281 (kind, level, detail) values ('test.late', 'high', jsonb_build_object('why', 'E282 selftest invented row'));
  perform set_config('anexo.e281_door', 'off', true);
  j := public.attach_vault_alerts_real282(30);
  if (j ->> 'ok')::boolean or (j ->> 'unbacked')::bigint <> 1 then raise exception 'E282 selftest: an invented alert passed the proof %', j; end if; refused := refused + 1;
  if public.attach_vault_alerts_real282(0) ->> 'refused' <> 'days_out_of_range' then raise exception 'E282 selftest: days 0'; end if; refused := refused + 1;

  -- replica mode does not pass an ENABLE ALWAYS wall (a managed database may refuse the setting itself; the CHECK file still proves ALWAYS)
  begin
    perform set_config('session_replication_role', 'replica', true);
    begin update public.attach_vault_cosig282 set ts = ts + 1 where witness = wname; raise exception 'E282 selftest: no refusal in replica mode';
    exception when sqlstate 'P0E83' then refused := refused + 1; end;
    perform set_config('session_replication_role', 'origin', true);
  exception when insufficient_privilege then raise notice 'E282 selftest: replica mode is not allowed for this role; the walls are proven by the CHECK file';
  end;

  if (public.attach_vault_audit282() -> 'drift') @> '[{"what": "a cosignature chain is broken"}]'::jsonb then raise exception 'E282 selftest: drift found a broken chain'; end if; facts := facts + 1;
  if facts < 600 or refused < 15 then raise exception 'E282 selftest: only % facts and % refusals', facts, refused; end if;
  raise notice 'E282 selftest: ALL RULES PASSED (% facts incl. the RFC 6962 known answers and every pair of sizes up to 20 in SHA-256 and SHA-512, % refusals; Hub parity, cosign story, mail story)', facts, refused;
  raise exception 'E282 selftest rollback' using errcode = 'P0E84';
exception when sqlstate 'P0E84' then null;
end
$st$
$s0054$;
  execute $s0055$-- the install switch goes off: from here every wall and the DDL guard refuse
select set_config('anexo.e282_install', 'off', false)
$s0055$;
end
$one_e282$;
select 'E282 installed in one statement' as result;
