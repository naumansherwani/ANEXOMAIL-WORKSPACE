-- TARGET-DB: AWAM DATABASE (schema cp). NOT the Desk database: scripts/awam-sql.sh runs this file on the awam database; ad-auto.sh and ad-sql-run.sh skip every file with this line.
-- ANEXOMAIL RESOLUTION HUB AD85 (awam P7 K11.1 LV-13), 26 Dec 2026 PKT: the ONE answer of the attachment key copy card, with a proof that the record only grew, the benchmark and the footer promise as DATA that is checked.
--   His 26 Dec 2026 00:36 words: "SQL AD84 SE NAYA SQL LIKHO JO JODO AUR ESERIES WALA BHI CONNECT HOGA SQL AUR AD85NEW SQL LIKHO 1000+LINES MAIN JIS MAIN DUNIYA KI SARI TECHNOLOGY ADD KERO"
--   and "Gate: benchmark ki 18 ids ab ek alag file mein hain ... YEH MUJHE CODES MAIN CHAIYE HAIN" and "FOOTER TECHNOLOGY SE GATES MATCH KERAY GA".
--   His 25 Dec 2026 21:52 words on the benchmark: "YEH CLAIM NAHI HOGA YEH SACH HOGA".
-- CARRIED FORWARD: AD84 v2 (cp.attach_vault, cp.attach_vault_alerts, cp.attach_vault_as_of, cp.attach_vault_verify: asked, never copied and never changed; its names start with attach_vault, so
--   nothing here uses that prefix and the AD84 install line, drift census and DDL guard stay as they are), AD35 and AD45 (the RFC 9162 pattern of the Hub key log), AD23 and AD82 (read-only awam doors
--   for the role cp_lookup), AD21 (role cp_lookup, nologin, EXECUTE on cp doors only).
-- SCHEMA-FIRST: E281_attach_vault_copy.sql (attach_vault_ledger281 seq, row256, row512, kind, at; attach_vault_policy281; attach_vault_copy281; attach_vault_verify281(); attach_vault_hmac512_281(bytea,bytea);
--   attach_vault_commit281(text,text,text,text)), E279 (attach_seal_switch279, confirmed by E281), E275, E276 and E280 (transport_footer275 = the footer record, line by line), E225 (org_ledger_append225, the
--   install line with SHA-256 AND SHA-512). E275, E276, E279, E280, E281 and AD84 are installed files: read here, never edited.
-- ADVANCE-RESEARCH: [K11.1 LV-13] RFC 9162 section 2.1 (Merkle tree hash with 0x00 leaf and 0x01 node prefix, inclusion proof 2.1.3, consistency proof 2.1.4 with the two verify algorithms written here
--   again and used against the maker), RFC 6962 test tree of the Certificate Transparency code (eight known leaves and their known roots: known-answer test below), C2SP tlog-checkpoint (origin, size,
--   base64 root, one line each) and C2SP tlog-cosignature (a witness signs only a head that is consistent with the one it saw before; here the browser itself is that witness, the Storage Box witness b
--   joins with the engine half LV-14), IETF keytrans architecture draft 13 (the reader keeps its last head and demands growth), RFC 4231 case 2 (HMAC-SHA512 known answer), RFC 6234.
-- CHECK-FILE: docs/claude/anexomail-command-center/admin-desk/sql/checks/AD85-check.sql
-- WHY A NEW FILE (loophole found while the card was built): AD84 gives the number of ledger lines and the last chain hash. Somebody who holds the whole database could write the ledger again from line 1,
--   longer than before, with right hashes; a reader that only sees "more lines, chain verifies" would accept it. With a consistency proof the reader asks: is the ledger I saw last the beginning of
--   today's ledger? A rewritten line makes that proof impossible. The browser kernel checks the proof; this file only makes it.
-- PROVEN ON A SCRATCH DATABASE (26 Dec 2026): line 1 was changed past every wall and the whole ledger was chained again with right hashes. cp.attach_vault_verify() of AD84 still said ok; AD85 named the
--   broken anchors and counted ledger_rewritten_since_install, and a browser that had seen the old head gets no proof.
-- WHAT AD85 ADDS:
--   1. cp.key_copy_card(seen): ONE text with everything the card draws (the AD84 answer, 30 days of alerts, the checkpoint, the growth proof from the size the browser saw last, the benchmark, the footer
--      match), hashed as one body by SHA-256 AND SHA-512. STABLE: it can never write.
--   2. cp.key_copy_past(days): the AD84 look back in the same envelope, with the size and root the record had then and the proof that it is the beginning of today's record.
--   3. cp.key_copy_line_proof(line): the inclusion proof of one ledger line (number, day and kind only, never a detail).
--   4. The benchmark against Bitcoin key custody as DATA (cp.key_copy_bench85, B-1 to B-19): each row names its source and a PROBE that looks at the real E281 and AD84 objects now. A row is shown Live
--      only when its probe is true at that moment; a row that should be live and is not is shown as broken, critical, never hidden. No row can be typed Live.
--   5. The footer promise as DATA (cp.key_copy_footer85): which footer line each part of the card stands on, compared with the real footer record of E275.
--   5b. The anchors: every install writes the size and the head of the ledger into its own chained line; the drift census works them out again for ever.
--   6. Walls ENABLE ALWAYS, FORCE ROW LEVEL SECURITY with a RESTRICTIVE deny, append-only install ledger with SHA-256 AND SHA-512, DDL guard, drift census, self-audit, rights after the last function,
--      a property proof over every pair of tree sizes, known-answer tests, refusals, all rolled back.
-- ONE STATEMENT INSTALL (his 26 Dec 2026 05:15 word): every statement of this file runs in order inside the ONE DO block below,
-- so the install switch and the helpers live for the whole run in every road (Supabase SQL editor, psql, the Hub SQL line).
do $one_ad85$
begin
  execute $s0001$create schema if not exists cp
$s0001$;
  execute $s0002$do $$ begin if not exists (select 1 from pg_roles where rolname = 'cp_lookup') then create role cp_lookup nologin; end if; end $$
$s0002$;
  execute $s0003$do $$ begin
  if to_regprocedure('cp.attach_vault()') is null or to_regprocedure('cp.attach_vault_as_of(timestamp with time zone)') is null or to_regprocedure('cp.attach_vault_alerts(integer)') is null then
    raise exception 'AD85 needs AD84 on the awam database first (the Hub SQL line runs AD84, then AD85)';
  end if;
  if to_regclass('public.attach_vault_ledger281') is null or to_regprocedure('public.attach_vault_hmac512_281(bytea,bytea)') is null then
    raise exception 'AD85 needs E281 on the awam database first (the awam SQL line runs it)';
  end if;
end $$
$s0003$;
  execute $s0004$-- the install switch: walls and the DDL guard let changes pass only while this file runs
select set_config('anexo.ad85_install', 'on', false)
$s0004$;
  execute $s0005$-- ROOT FIX (his 26 Dec 2026 04:44 word, "ROOT SE FIX KERO SUPABASE SQL FAILED HAI"): the DDL guard of the last install is switched off for this run by its owner,
-- so no change of this file can be stopped by a guard that does not see the install switch (his Supabase editor did not keep it); ALTER EVENT TRIGGER is never
-- seen by an event trigger. Section 12 switches both guards on again, ENABLE ALWAYS, and the CHECK file proves it.
do $off$
begin
  if exists (select 1 from pg_event_trigger where evtname = 'key_copy_ddl85') then execute 'alter event trigger key_copy_ddl85 disable'; end if;
  if exists (select 1 from pg_event_trigger where evtname = 'key_copy_ddl85_drop') then execute 'alter event trigger key_copy_ddl85_drop disable'; end if;
exception when insufficient_privilege then raise notice 'AD85: this role does not own the DDL guard; the install switch is used instead';
end
$off$
$s0005$;
  execute $s0006$-- catalog race helper (the E275 lesson): wait and try again on "tuple concurrently updated", raise every other error at once
create or replace function pg_temp.ad85_ddl(p_sql text) returns void language plpgsql as $f$
declare tries int := 0;
begin
  loop
    begin
      execute p_sql;
      return;
    exception when others then
      if sqlerrm ilike '%tuple concurrently updated%' and tries < 30 then
        tries := tries + 1;
        perform pg_sleep(0.2 + random() * 0.3);
      else
        raise;
      end if;
    end;
  end loop;
end
$f$
$s0006$;
  execute $s0007$-- 1) THE MERKLE TREE OF THE LEDGER (RFC 9162 section 2.1), SHA-256 AND SHA-512 ---------------------------------------------------------------------------------
-- A leaf is one E281 ledger line: its number and both of its chain hashes. The line hashes already cover the time, the kind, the version, the detail and the line before, so no detail is needed here.
create or replace function cp.key_copy_leaf_data85(p_seq bigint, p_row256 text, p_row512 text) returns bytea
language sql immutable set search_path = pg_catalog as $f$
  select convert_to('anexo-key-copy-line-v1|' || p_seq::text || '|' || p_row256 || '|' || p_row512, 'UTF8')
$f$
$s0007$;
  execute $s0008$create or replace function cp.key_copy_h85(p_alg text, p_data bytea) returns bytea
language sql immutable strict set search_path = pg_catalog as $f$
  select case p_alg when 'sha256' then sha256(p_data) when 'sha512' then sha512(p_data) end
$f$
$s0008$;
  execute $s0009$-- RFC 9162: a leaf hash starts with 0x00 and a node hash with 0x01, so a node can never be passed off as a leaf (second preimage)
create or replace function cp.key_copy_leaf85(p_alg text, p_data bytea) returns bytea
language sql immutable strict set search_path = pg_catalog, cp as $f$
  select cp.key_copy_h85(p_alg, '\x00'::bytea || p_data)
$f$
$s0009$;
  execute $s0010$create or replace function cp.key_copy_node85(p_alg text, p_left bytea, p_right bytea) returns bytea
language sql immutable strict set search_path = pg_catalog, cp as $f$
  select cp.key_copy_h85(p_alg, '\x01'::bytea || p_left || p_right)
$f$
$s0010$;
  execute $s0011$-- the whole tree as a map "level:index" -> hex, worked out level by level; the last node of an odd level is carried up unchanged, which gives exactly the RFC 9162 tree head
create or replace function cp.key_copy_tree85(p_leaves bytea[], p_alg text) returns jsonb
language plpgsql immutable set search_path = pg_catalog, cp as $f$
declare cur bytea[] := coalesce(p_leaves, '{}'); nxt bytea[]; n bigint := coalesce(array_length(p_leaves, 1), 0); l int := 0; i int; m int; map jsonb := '{}'::jsonb; part jsonb;
begin
  if p_alg not in ('sha256', 'sha512') then raise exception 'AD85: the tree is SHA-256 or SHA-512 (refused: %)', p_alg using errcode = '22023'; end if;
  if n = 0 then return jsonb_build_object('size', 0, 'root', encode(cp.key_copy_h85(p_alg, '\x'::bytea), 'hex'), 'map', map); end if;
  loop
    m := array_length(cur, 1);
    select jsonb_object_agg(l::text || ':' || (o - 1)::text, encode(h, 'hex')) into part from unnest(cur) with ordinality as u(h, o);
    map := map || part;
    exit when m = 1;
    nxt := '{}';
    i := 1;
    while i <= m loop
      if i < m then nxt := nxt || cp.key_copy_node85(p_alg, cur[i], cur[i + 1]); else nxt := nxt || cur[i]; end if;
      i := i + 2;
    end loop;
    cur := nxt;
    l := l + 1;
  end loop;
  return jsonb_build_object('size', n, 'root', encode(cur[1], 'hex'), 'map', map);
end
$f$
$s0011$;
  execute $s0012$-- the head of the leaves from p_from up to (not including) p_to; every range the proofs ask for starts on its own power of two, so it is one node of the map
create or replace function cp.key_copy_range85(p_tree jsonb, p_from bigint, p_to bigint) returns text
language plpgsql immutable strict set search_path = pg_catalog as $f$
declare l int := 0; w bigint := p_to - p_from; r text;
begin
  if w < 1 then raise exception 'AD85: an empty range has no node (refused)' using errcode = '22023'; end if;
  while (1::bigint << l) < w loop l := l + 1; end loop;
  if p_from % (1::bigint << l) <> 0 then raise exception 'AD85: the range does not start on its own power of two (refused)' using errcode = '22023'; end if;
  r := p_tree -> 'map' ->> (l::text || ':' || (p_from >> l)::text);
  if r is null then raise exception 'AD85: the tree has no node for this range (refused)' using errcode = '22023'; end if;
  return r;
end
$f$
$s0012$;
  execute $s0013$-- 2) INCLUSION PROOF (RFC 9162 2.1.3.1) and its check (2.1.3.2) ----------------------------------------------------------------------------------------------
create or replace function cp.key_copy_inclusion85(p_tree jsonb, p_index bigint) returns text[]
language plpgsql immutable strict set search_path = pg_catalog as $f$
declare fn bigint := p_index; sn bigint := (p_tree ->> 'size')::bigint - 1; l int := 0; path text[] := '{}';
begin
  if p_index < 0 or p_index > sn then raise exception 'AD85: no such line in this tree (refused: %)', p_index using errcode = '22023'; end if;
  while sn > 0 loop
    if fn % 2 = 1 then path := path || (p_tree -> 'map' ->> (l::text || ':' || (fn - 1)::text));
    elsif fn < sn then path := path || (p_tree -> 'map' ->> (l::text || ':' || (fn + 1)::text));
    end if;   -- an even last node has no neighbour on this level: it is carried up
    fn := fn >> 1; sn := sn >> 1; l := l + 1;
  end loop;
  return path;
end
$f$
$s0013$;
  execute $s0014$create or replace function cp.key_copy_inclusion_ok85(p_alg text, p_leaf text, p_index bigint, p_size bigint, p_path text[], p_root text) returns boolean
language plpgsql immutable strict set search_path = pg_catalog, cp as $f$
declare fn bigint := p_index; sn bigint := p_size - 1; r bytea := decode(p_leaf, 'hex'); p text;
begin
  if p_index < 0 or p_index >= p_size then return false; end if;
  foreach p in array p_path loop
    if sn = 0 then return false; end if;
    if fn % 2 = 1 or fn = sn then
      r := cp.key_copy_node85(p_alg, decode(p, 'hex'), r);
      while fn % 2 = 0 and fn <> 0 loop fn := fn >> 1; sn := sn >> 1; end loop;
    else
      r := cp.key_copy_node85(p_alg, r, decode(p, 'hex'));
    end if;
    fn := fn >> 1; sn := sn >> 1;
  end loop;
  return sn = 0 and encode(r, 'hex') = p_root;
end
$f$
$s0014$;
  execute $s0015$-- 3) CONSISTENCY PROOF (RFC 9162 2.1.4.1, SUBPROOF) and its check (2.1.4.2) ------------------------------------------------------------------------------------
create or replace function cp.key_copy_subproof85(p_tree jsonb, p_m bigint, p_from bigint, p_to bigint, p_whole boolean) returns text[]
language plpgsql immutable strict set search_path = pg_catalog, cp as $f$
declare w bigint := p_to - p_from; k bigint := 1;
begin
  if p_m = w then
    return case when p_whole then '{}'::text[] else array[cp.key_copy_range85(p_tree, p_from, p_to)] end;
  end if;
  while k * 2 < w loop k := k * 2; end loop;   -- the largest power of two smaller than the width
  if p_m <= k then
    return cp.key_copy_subproof85(p_tree, p_m, p_from, p_from + k, p_whole) || cp.key_copy_range85(p_tree, p_from + k, p_to);
  end if;
  return cp.key_copy_subproof85(p_tree, p_m - k, p_from + k, p_to, false) || cp.key_copy_range85(p_tree, p_from, p_from + k);
end
$f$
$s0015$;
  execute $s0016$create or replace function cp.key_copy_consistency85(p_tree jsonb, p_old bigint) returns text[]
language plpgsql immutable strict set search_path = pg_catalog, cp as $f$
declare n bigint := (p_tree ->> 'size')::bigint;
begin
  if p_old < 1 or p_old > n then raise exception 'AD85: a growth proof needs an old size from 1 to the size now (refused: %)', p_old using errcode = '22023'; end if;
  if p_old = n then return '{}'::text[]; end if;
  return cp.key_copy_subproof85(p_tree, p_old, 0, n, true);
end
$f$
$s0016$;
  execute $s0017$create or replace function cp.key_copy_consistency_ok85(p_alg text, p_first bigint, p_second bigint, p_root1 text, p_root2 text, p_path text[]) returns boolean
language plpgsql immutable strict set search_path = pg_catalog, cp as $f$
declare fn bigint; sn bigint; fr bytea; sr bytea; path text[] := p_path; i int; c bytea;
begin
  if p_first < 1 or p_second < p_first then return false; end if;
  if p_first = p_second then return cardinality(p_path) = 0 and p_root1 = p_root2; end if;
  if cardinality(p_path) = 0 then return false; end if;
  -- step 2: when the old size is a power of two its own head starts the path
  if (p_first & (p_first - 1)) = 0 then path := array[p_root1] || path; end if;
  fn := p_first - 1; sn := p_second - 1;
  while fn % 2 = 1 loop fn := fn >> 1; sn := sn >> 1; end loop;
  fr := decode(path[1], 'hex'); sr := fr;
  for i in 2 .. cardinality(path) loop
    c := decode(path[i], 'hex');
    if sn = 0 then return false; end if;
    if fn % 2 = 1 or fn = sn then
      fr := cp.key_copy_node85(p_alg, c, fr);
      sr := cp.key_copy_node85(p_alg, c, sr);
      while fn % 2 = 0 and fn <> 0 loop fn := fn >> 1; sn := sn >> 1; end loop;
    else
      sr := cp.key_copy_node85(p_alg, sr, c);
    end if;
    fn := fn >> 1; sn := sn >> 1;
  end loop;
  return sn = 0 and encode(fr, 'hex') = p_root1 and encode(sr, 'hex') = p_root2;
end
$f$
$s0017$;
  execute $s0018$-- 4) THE LEDGER AS A TREE AND ITS CHECKPOINT ---------------------------------------------------------------------------------------------------------------------
create or replace function cp.key_copy_ledger_leaves85(p_alg text, p_upto timestamptz default null) returns bytea[]
language sql stable security definer set search_path = pg_catalog, cp as $f$
  select coalesce(array_agg(cp.key_copy_leaf85(p_alg, cp.key_copy_leaf_data85(l.seq, l.row256, l.row512)) order by l.seq), '{}')
    from public.attach_vault_ledger281 l
   where p_upto is null or l.seq <= coalesce((select max(x.seq) from public.attach_vault_ledger281 x where x.at <= p_upto), 0)
$f$
$s0018$;
  execute $s0019$-- C2SP tlog-checkpoint: origin, size, base64 root, each on its own line. The Hub signs the whole answer that carries this text with Ed25519 AND ML-DSA-65.
create or replace function cp.key_copy_checkpoint_text85(p_size bigint, p_root256 text) returns text
language sql immutable strict set search_path = pg_catalog as $f$
  select 'anexomail.com/attachment-key-copy' || E'\n' || p_size::text || E'\n' || translate(encode(decode(p_root256, 'hex'), 'base64'), E'\n', '') || E'\n'
$f$
$s0019$;
  execute $s0020$-- THE SHORT MARK for the second channel: the first 16 hex characters of the head in four groups, easy to read aloud. The card and the look line on the server show the same number and the same mark.
create or replace function cp.key_copy_mark85(p_root256 text) returns text
language sql immutable strict set search_path = pg_catalog as $f$
  select upper(substr(p_root256, 1, 4) || ' ' || substr(p_root256, 5, 4) || ' ' || substr(p_root256, 9, 4) || ' ' || substr(p_root256, 13, 4))
$f$
$s0020$;
  execute $s0021$-- 5) THE BENCHMARK AS DATA -----------------------------------------------------------------------------------------------------------------------------------------
-- stage 'now'    = the code of this row is in the database today; its probe must be true, otherwise the row is shown as broken
-- stage 'engine' = the engine half (LV-14) does it; the row turns live by itself when its probe sees the work in the ledger
-- stage 'card'   = the card itself does it in the browser (both signatures, both fingerprints, the growth proof); the kernel proves it at every look
create table if not exists cp.key_copy_bench85 (
  id          text primary key,
  sort        int  not null,
  what        text not null,
  bitcoin     text not null,
  source      text not null,
  ours        text not null,
  stage       text not null,
  probe       text not null,
  changed_at  timestamptz not null default now(),
  constraint key_copy_bench85_id     check (id ~ '^B-[0-9]{1,3}$'),
  constraint key_copy_bench85_sort   check (sort between 1 and 999),
  constraint key_copy_bench85_what   check (length(btrim(what)) between 8 and 120),
  constraint key_copy_bench85_btc    check (length(btrim(bitcoin)) between 10 and 400),
  constraint key_copy_bench85_ours   check (length(btrim(ours)) between 20 and 500),
  constraint key_copy_bench85_source check (source ~ '^https://[a-z0-9.-]+/'),
  constraint key_copy_bench85_stage  check (stage in ('now', 'engine', 'card')),
  constraint key_copy_bench85_probe  check (probe ~ '^[a-z_]{4,40}$')
)
$s0021$;
  execute $s0022$comment on table cp.key_copy_bench85 is 'AD85: the benchmark against Bitcoin key custody (B-1 to B-19). A row is shown Live only when its probe is true now; nobody can type Live.'
$s0022$;
  execute $s0023$-- 6) THE FOOTER PROMISE AS DATA ------------------------------------------------------------------------------------------------------------------------------------
create table if not exists cp.key_copy_footer85 (
  id          int primary key,
  line_name   text not null,
  needle      text not null,
  how         text not null,
  changed_at  timestamptz not null default now(),
  constraint key_copy_footer85_id     check (id between 1 and 99),
  constraint key_copy_footer85_name   check (length(btrim(line_name)) between 3 and 60),
  constraint key_copy_footer85_needle check (length(btrim(needle)) between 3 and 120 and needle !~* 'http/2|http/1'),
  constraint key_copy_footer85_how    check (length(btrim(how)) between 10 and 300),
  constraint key_copy_footer85_one    unique (line_name, needle)
)
$s0023$;
  execute $s0024$comment on table cp.key_copy_footer85 is 'AD85: which awam footer line each part of the key copy card stands on; compared with the real footer record (E275 transport_footer275).'
$s0024$;
  execute $s0025$-- 7) THE INSTALL LEDGER (APPEND-ONLY, SHA-256 AND SHA-512, worked out by the database when written) -----------------------------------------------------------------
create table if not exists cp.key_copy_install85 (
  seq      bigint primary key,
  at       timestamptz not null default now(),
  body256  text not null,
  body512  text not null,
  led_size bigint not null,          -- THE ANCHOR: how many E281 ledger lines existed at this install
  led_root text not null,            -- and the RFC 9162 head of exactly those lines; the drift census works it out again for ever
  prev256  text,
  prev512  text,
  row256   text not null,
  row512   text not null,
  constraint key_copy_install85_anchor check (led_size >= 0 and led_root ~ '^[0-9a-f]{64}$'),
  constraint key_copy_install85_hex  check (body256 ~ '^[0-9a-f]{64}$' and body512 ~ '^[0-9a-f]{128}$' and row256 ~ '^[0-9a-f]{64}$' and row512 ~ '^[0-9a-f]{128}$'),
  constraint key_copy_install85_prev check ((seq = 1 and prev256 is null and prev512 is null) or (seq > 1 and prev256 ~ '^[0-9a-f]{64}$' and prev512 ~ '^[0-9a-f]{128}$'))
)
$s0025$;
  execute $s0026$comment on table cp.key_copy_install85 is 'AD85: APPEND-ONLY install ledger, one line per new body (functions, benchmark rows, footer rows), chained SHA-256 AND SHA-512.'
$s0026$;
  execute $s0027$create or replace function cp.key_copy_row85(p_seq bigint, p_at timestamptz, p_b256 text, p_b512 text, p_size bigint, p_root text, p_p256 text, p_p512 text, p_alg text) returns text
language sql immutable set search_path = pg_catalog, cp as $f$
  select encode(cp.key_copy_h85(p_alg, convert_to(concat_ws('|', 'ad85', p_seq, to_char(p_at at time zone 'UTC', 'YYYY-MM-DD"T"HH24:MI:SS.US"Z"'),
                                                            p_b256, p_b512, p_size, p_root, coalesce(p_p256, '-'), coalesce(p_p512, '-')), 'UTF8')), 'hex')
$f$
$s0027$;
  execute $s0028$create or replace function cp.key_copy_install_wall85() returns trigger language plpgsql set search_path = pg_catalog, cp as $f$
declare last cp.key_copy_install85; t jsonb;
begin
  if tg_op = 'TRUNCATE' then raise exception 'cp.key_copy_install85 is APPEND-ONLY: no truncate (refused)' using errcode = 'P0A86'; end if;
  if tg_op in ('UPDATE', 'DELETE') then raise exception 'cp.key_copy_install85 is APPEND-ONLY: no % (refused)', lower(tg_op) using errcode = 'P0A86'; end if;
  if coalesce(current_setting('anexo.ad85_install', true), '') <> 'on' then
    raise exception 'cp.key_copy_install85: a line is written only by the AD85 install (refused)' using errcode = 'P0A86';
  end if;
  perform pg_advisory_xact_lock(hashtext('cp.key_copy_install85'));
  select * into last from cp.key_copy_install85 order by seq desc limit 1 for update;
  new.seq := coalesce(last.seq, 0) + 1;
  new.at := clock_timestamp();
  -- the anchor is worked out here, never taken from the caller
  t := cp.key_copy_tree85(cp.key_copy_ledger_leaves85('sha256', null), 'sha256');
  new.led_size := (t ->> 'size')::bigint;
  new.led_root := t ->> 'root';
  new.prev256 := last.row256;
  new.prev512 := last.row512;
  new.row256 := cp.key_copy_row85(new.seq, new.at, new.body256, new.body512, new.led_size, new.led_root, new.prev256, new.prev512, 'sha256');
  new.row512 := cp.key_copy_row85(new.seq, new.at, new.body256, new.body512, new.led_size, new.led_root, new.prev256, new.prev512, 'sha512');
  return new;
end
$f$
$s0028$;
  execute $s0029$-- one wall for both data tables: changed only while this file runs; a benchmark row is never deleted, not even by the install (rows only grow, his rule)
create or replace function cp.key_copy_data_wall85() returns trigger language plpgsql set search_path = pg_catalog, cp as $f$
begin
  if tg_op = 'TRUNCATE' then raise exception '% may not be truncated (refused)', tg_table_name using errcode = 'P0A86'; end if;
  if coalesce(current_setting('anexo.ad85_install', true), '') <> 'on' then
    raise exception '% is changed only by the AD85 install (refused: %)', tg_table_name, lower(tg_op) using errcode = 'P0A86';
  end if;
  if tg_op = 'DELETE' then raise exception '%: a row is never dropped, rows only grow (refused)', tg_table_name using errcode = 'P0A86'; end if;
  if tg_op = 'UPDATE' then
    if tg_table_name = 'key_copy_bench85' and new.id <> old.id then raise exception 'key_copy_bench85: an id never changes (refused)' using errcode = 'P0A86'; end if;
  end if;
  new.changed_at := now();
  return new;
end
$f$
$s0029$;
  execute $s0030$do $w$
declare t text;
begin
  execute 'drop trigger if exists key_copy_install85_wall on cp.key_copy_install85';
  execute 'create trigger key_copy_install85_wall before insert or update or delete on cp.key_copy_install85 for each row execute function cp.key_copy_install_wall85()';
  execute 'drop trigger if exists key_copy_install85_truncate on cp.key_copy_install85';
  execute 'create trigger key_copy_install85_truncate before truncate on cp.key_copy_install85 for each statement execute function cp.key_copy_install_wall85()';
  foreach t in array array['key_copy_bench85', 'key_copy_footer85'] loop
    execute format('drop trigger if exists %I on cp.%I', t || '_wall', t);
    execute format('create trigger %I before insert or update or delete on cp.%I for each row execute function cp.key_copy_data_wall85()', t || '_wall', t);
    execute format('drop trigger if exists %I on cp.%I', t || '_truncate', t);
    execute format('create trigger %I before truncate on cp.%I for each statement execute function cp.key_copy_data_wall85()', t || '_truncate', t);
  end loop;
end
$w$
$s0030$;
  execute $s0031$-- ENABLE ALWAYS: replica mode does not pass a wall
-- (26 Dec 2026 04:2x, his word "MUJHE AD 85 FIX KER KE DO": the install switch is set again before each guarded part, so an editor that keeps a fresh state per statement still installs)
do $w$
begin
  -- the switch is set in the SAME statement as the walls, so no editor or pool that loses session state between statements can stop them
  perform set_config('anexo.ad85_install', 'on', false);
  perform pg_temp.ad85_ddl('alter table cp.key_copy_install85 enable always trigger key_copy_install85_wall');
  perform pg_temp.ad85_ddl('alter table cp.key_copy_install85 enable always trigger key_copy_install85_truncate');
  perform pg_temp.ad85_ddl('alter table cp.key_copy_bench85   enable always trigger key_copy_bench85_wall');
  perform pg_temp.ad85_ddl('alter table cp.key_copy_bench85   enable always trigger key_copy_bench85_truncate');
  perform pg_temp.ad85_ddl('alter table cp.key_copy_footer85  enable always trigger key_copy_footer85_wall');
  perform pg_temp.ad85_ddl('alter table cp.key_copy_footer85  enable always trigger key_copy_footer85_truncate');
end
$w$
$s0031$;
  execute $s0032$-- FORCE ROW LEVEL SECURITY with a RESTRICTIVE deny (the E281 and AD84 way)
do $p$
declare t text;
begin
  perform set_config('anexo.ad85_install', 'on', false);
  foreach t in array array['key_copy_bench85', 'key_copy_footer85', 'key_copy_install85'] loop
    perform pg_temp.ad85_ddl(format('alter table cp.%I enable row level security', t));
    perform pg_temp.ad85_ddl(format('alter table cp.%I force row level security', t));
    if not exists (select 1 from pg_policies where schemaname = 'cp' and tablename = t and policyname = t || '_deny') then
      execute format('create policy %I on cp.%I as restrictive for all to public using (false) with check (false)', t || '_deny', t);
    end if;
  end loop;
end
$p$
$s0032$;
  execute $s0033$-- the 19 rows (upsert while the install switch is on). The words are the approved demo v2, word for word, except B-11 and B-17: the demo said the alert mail and witness b already carry the number; they do
-- not until the engine half, so those two rows say what is true now. B-19 is new (the growth proof of this file).
do $seed$
begin
  perform set_config('anexo.ad85_install', 'on', false);
insert into cp.key_copy_bench85 (id, sort, what, bitcoin, source, ours, stage, probe) values
  ('B-1', 1, 'One secret is a single point of failure',
     'A seed phrase in one place moves the funds on any device.',
     'https://cointelegraph.com/explained/uk-bitcoin-theft-seed-phrase-leak',
     'Three places: server key, sealed copy on the Storage Box, lock key in Supabase Vault. No one place opens the key alone.', 'now', 'three_places'),
  ('B-2', 2, 'Post-quantum signatures',
     'ECDSA and Schnorr only; BIP-360 adds no post-quantum signature.',
     'https://cointelegraph.com/learn/bitcoin-s-quantum-upgrade-path-what-bip-360-changes-and-what-it-does-not',
     'The engine machine proves itself with HMAC-SHA512 and the copy is bound by an HMAC-SHA512 commitment: hash-based, no curve for a quantum computer to break.', 'now', 'hmac_known_answer'),
  ('B-3', 3, 'Delay and cancel after a key compromise',
     'OP_VAULT (BIP-345) gives a delay and a recovery path, but its status is Closed; not on Bitcoin.',
     'https://bips.dev/345/',
     'A new engine machine waits 30 minutes and the Hub is told at once; a second machine is refused while the first still proves itself.', 'now', 'machine_hold'),
  ('B-4', 4, 'Wrong-key attack on the copy',
     'Not applicable: a seed restores whatever it encodes.',
     'https://www.rfc-editor.org/rfc/rfc10033.html',
     'HMAC-SHA512 key commitment: a lock key that does not commit to this copy is refused before use.', 'now', 'key_commitment'),
  ('B-5', 5, 'Every key event on a tamper-evident record',
     'The chain records coin moves, not who read or copied a key.',
     'https://www.ietf.org/archive/id/draft-ietf-keytrans-architecture-13.html',
     'Every enroll, read, check and test is a line chained by SHA-256 AND SHA-512, checked by the database when written.', 'now', 'ledger_chain'),
  ('B-6', 6, 'Read budget',
     'No limit on how often a seed is used once known.',
     'https://cointelegraph.com/explained/uk-bitcoin-theft-seed-phrase-leak',
     'At most 12 lock key reads in 24 hours; more are refused and open a critical alert.', 'now', 'read_budget'),
  ('B-7', 7, 'Snapshot proof versus continuous proof',
     'Merkle proof of reserves is a point-in-time snapshot.',
     'https://www.cobo.com/post/flaws-of-merkle-tree-proof-of-reserves-and-thoughts-on-improvement',
     'Daily hash check of the copy and a monthly full open test in memory.', 'engine', 'daily_check_seen'),
  ('B-8', 8, 'Backups tested by real recovery',
     'Many seed backups are never test-restored; RFC 10033 asks for practice recovery.',
     'https://www.rfc-editor.org/rfc/rfc10033.html',
     'Monthly open test result recorded; a late test opens an alert.', 'engine', 'monthly_test_seen'),
  ('B-9', 9, 'Owner sees state without holding a secret',
     'The owner must hold the seed to know it is safe.',
     'https://www.ietf.org/archive/id/draft-ietf-keytrans-architecture-13.html',
     'The Hub reads counts and states only, through a read-only door that can never write; the answer carries its SHA-256 and SHA-512.', 'now', 'read_only_door'),
  ('B-10', 10, 'Look back at an earlier state',
     'A block explorer shows coins at a block, not key custody.',
     'https://www.github.com/C2SP/C2SP/blob/main/tlog-cosignature.md',
     'AS OF a past time, rebuilt from the append-only ledger and alert times, up to 400 days.', 'now', 'look_back'),
  ('B-11', 11, 'Independent witness of the record',
     'Bitcoin consensus witnesses coin moves only.',
     'https://www.github.com/C2SP/C2SP/blob/main/tlog-cosignature.md',
     'Ledger heads cosigned by the existing Storage Box witness (b). It starts with the engine half; until then this browser is the witness (B-19).', 'engine', 'witness_seen'),
  ('B-12', 12, 'Card answer signed, checked by the browser kernel',
     'Not applicable.',
     'https://www.rfc-editor.org/rfc/rfc9591.html',
     'The card checks both signatures (Ed25519 AND ML-DSA-65) and both hashes before it draws; a failed check shows Data unavailable.', 'card', 'card_itself'),
  ('B-13', 13, 'Key made from a checked random source',
     'A 2021 firmware change left Coldcard seeds with about 40 bits of randomness; coins were swept in 2026.',
     'https://www.kucoin.com/blog/coldcard-seed-generation-flaw-bitcoin-security?lang=en_US',
     'The engine makes the vault key from the operating system''s random source and refuses to start if that source fails; no silent fallback.', 'engine', 'random_source_seen'),
  ('B-14', 14, 'Old copy removed only after the new one is proven',
     'A seed backup is replaced by hand; nothing stops deleting the only good copy (cloud vaults add soft delete for this).',
     'https://learn.microsoft.com/en-us/azure/key-vault/general/key-vault-recovery',
     'The old Vault secret is retired only after the new sealed copy is proven by the database itself.', 'now', 'retire_after_proof'),
  ('B-15', 15, 'Owner told at once of an unexpected key event',
     'A stolen seed is used silently; the owner learns only when coins move.',
     'https://blog.trailofbits.com/2025/12/12/catching-malicious-package-releases-using-a-transparency-log/',
     'A new engine machine, a refused proof and every lock key read open a Hub alert at once.', 'now', 'alert_on_event'),
  ('B-16', 16, 'Planned key renewal',
     'A Bitcoin key has no renewal; moving coins to a new key is manual.',
     'https://docs.aws.amazon.com/kms/latest/developerguide//rotate-keys.html',
     'The lock key is renewed every 180 days; the old one stays until the new copy is proven.', 'now', 'planned_renewal'),
  ('B-17', 17, 'Do not trust only what one screen shows',
     'Bybit lost about 1.5 billion dollars in 2025 because signers trusted a changed web screen.',
     'https://www.nccgroup.com/research/in-depth-technical-analysis-of-the-bybit-hack/',
     'The card shows the ledger head number and its short mark; the look line on your server reads the same two straight from the database, so a changed screen is caught on a second channel. The signed alert mail joins with LV-14.', 'card', 'card_itself'),
  ('B-18', 18, 'Ready for the 2035 quantum deadline',
     'Bitcoin signs only with ECDSA and Schnorr, which NIST will not allow after 2035.',
     'https://securityboulevard.com/2026/10/nist-finalizes-timeline-to-phase-out-quantum-vulnerable-cryptography/',
     'Every card answer signed by Ed25519 AND ML-DSA-65 together (hybrid, as Signal and Apple do), checked by the browser kernel.', 'card', 'card_itself'),
  ('B-19', 19, 'Proof that the record only grew',
     'The chain is append-only for coin moves; who read or copied a key is not on it.',
     'https://www.github.com/C2SP/C2SP/blob/main/tlog-cosignature.md',
     'This browser keeps the last ledger head it saw and asks for an RFC 9162 proof that today''s ledger starts with it; a shorter or rewritten ledger is refused.', 'card', 'card_itself')
on conflict (id) do update set sort = excluded.sort, what = excluded.what, bitcoin = excluded.bitcoin, source = excluded.source, ours = excluded.ours, stage = excluded.stage, probe = excluded.probe
  where (cp.key_copy_bench85.sort, cp.key_copy_bench85.what, cp.key_copy_bench85.bitcoin, cp.key_copy_bench85.source, cp.key_copy_bench85.ours, cp.key_copy_bench85.stage, cp.key_copy_bench85.probe)
        is distinct from (excluded.sort, excluded.what, excluded.bitcoin, excluded.source, excluded.ours, excluded.stage, excluded.probe);
end
$seed$
$s0033$;
  execute $s0034$do $seed$
begin
  perform set_config('anexo.ad85_install', 'on', false);
insert into cp.key_copy_footer85 (id, line_name, needle, how) values
  (1,  'Built into your browser', 'Rust WebAssembly kernel',            'The browser kernel checks both signatures, both fingerprints and the growth proof before the card draws.'),
  (2,  'Backend Engine',          'Rust + Tokio + Axum engine',         'The Hub door and the Control Plane door of this card run on Rust, Tokio and Axum.'),
  (3,  'Advance Network Layer',   'HTTP/3',                             'The Hub answers over HTTP/3 and asks the Control Plane over HTTP/3.'),
  (4,  'Advance Network Layer',   'RFC 9421',                           'Every call under the vault path is signed as an RFC 9421 message with HMAC-SHA-512.'),
  (5,  'Transport security',      'TLS 1.3 with AES-256-GCM',           'The Hub and the Control Plane accept TLS 1.3 with AES-256-GCM only.'),
  (6,  'Transport security',      'X25519MLKEM768',                     'The post-quantum key exchange is offered first on both hops.'),
  (7,  'Signatures',              'Ed25519 + ML-DSA hybrid signatures', 'The card answer carries both signatures over the same bytes and the kernel demands both.'),
  (8,  'Cryptographic proofs',    'SHA-256 + SHA-512 hash chains',      'The E281 ledger, this install ledger and the answer body.'),
  (9,  'Cryptographic proofs',    'Dual-signed responses',              'Ed25519 AND ML-DSA-65 on the card answer, checked in the browser.'),
  (10, 'Cryptographic proofs',    'Merkle logs (RFC 9162)',             'The ledger tree, its checkpoint, the inclusion proof and the growth proof of this file.'),
  (11, 'Sessions',                'Passkeys',                           'The Security Vault opens only with the Chairman''s passkey touch.'),
  (12, 'Sessions',                'DBSC device-bound sessions',         'The Hub session behind the vault is bound to the device.'),
  (13, 'Data',                    'row-level security',                 'Every table behind the card has forced row level security with a RESTRICTIVE deny.'),
  (14, 'Data',                    'Append-only audit tables',           'The E281 ledger and the install ledgers accept new lines only.'),
  (15, 'Files',                   'Hetzner Storage Box',                'The sealed copy of the vault key lives on the Storage Box.')
on conflict (id) do update set line_name = excluded.line_name, needle = excluded.needle, how = excluded.how
  where (cp.key_copy_footer85.line_name, cp.key_copy_footer85.needle, cp.key_copy_footer85.how) is distinct from (excluded.line_name, excluded.needle, excluded.how);
end
$seed$
$s0034$;
  execute $s0035$-- 8) THE PROBES: one closed list; each looks at the real objects NOW. An unknown probe is refused, so a row can never be shown on a word nobody checks ----------------------------
create or replace function cp.key_copy_src85(p_name text) returns text language sql stable security definer set search_path = pg_catalog as $f$
  select coalesce(string_agg(p.prosrc, E'\n' order by p.oid), '') from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname = p_name
$f$
$s0035$;
  execute $s0036$create or replace function cp.key_copy_probe85(p_probe text) returns boolean
language plpgsql stable security definer set search_path = pg_catalog, cp as $f$
declare s text; pol record; a int; b int; c int; k text := repeat('0b', 32); salt text := repeat('01', 32); kid text := repeat('02', 16); box text := repeat('03', 64);
begin
  select * into pol from public.attach_vault_policy281 where id = 1;
  case p_probe
    when 'three_places' then
      -- the copy row holds only a Vault reference (uuid) and the box path; no column can hold the key or the lock key itself
      return exists (select 1 from information_schema.columns where table_schema = 'public' and table_name = 'attach_vault_copy281' and column_name = 'lock_ref' and data_type = 'uuid')
         and exists (select 1 from information_schema.columns where table_schema = 'public' and table_name = 'attach_vault_copy281' and column_name = 'box_path')
         and not exists (select 1 from information_schema.columns where table_schema = 'public' and table_name ~ '^attach_vault_[a-z_]*281$'
                          and column_name ~ '(lock_hex|lock_key|vault_key|key_hex|secret_hex|private)');
    when 'hmac_known_answer' then
      -- RFC 4231 case 2 on the live function, and the machine proof and the commitment both use it
      return encode(public.attach_vault_hmac512_281(convert_to('Jefe', 'UTF8'), convert_to('what do ya want for nothing?', 'UTF8')), 'hex')
             = '164b7a7bfcf819e2e395fbe73b56e0a387bd64222e831fd610270cd7ea2505549758bf75c05a994a6d034f65f8f0e6fdcaeab1a34d4a6b4b636e070a38bce737'
         and cp.key_copy_src85('attach_vault_pop281') like '%attach_vault_hmac512_281%' and cp.key_copy_src85('attach_vault_commit281') like '%attach_vault_hmac512_281%';
    when 'machine_hold' then
      s := cp.key_copy_src85('attach_vault_enroll281');
      return pol.hold_minutes = 30 and s like '%pol.silent_hours%' and s like '%pol.hold_minutes%' and s like '%machine_alive%' and s like '%attach_vault_alert_open281(''machine.refused''%';
    when 'key_commitment' then
      -- the right lock key commits, any other does not, and both the put door and the read door ask
      return public.attach_vault_commit281(k, salt, kid, box) = public.attach_vault_commit281(k, salt, kid, box)
         and public.attach_vault_commit281(k, salt, kid, box) <> public.attach_vault_commit281(repeat('0c', 32), salt, kid, box)
         and public.attach_vault_commit281(k, salt, kid, box) <> public.attach_vault_commit281(k, salt, kid, repeat('04', 64))
         and cp.key_copy_src85('attach_vault_put281') like '%commitment_wrong%' and cp.key_copy_src85('attach_vault_read281') like '%lock_key_does_not_commit%';
    when 'ledger_chain' then
      return coalesce((public.attach_vault_verify281() ->> 'ok')::boolean, false)
         and (select count(*) = 2 from pg_trigger where tgrelid = 'public.attach_vault_ledger281'::regclass and not tgisinternal and tgenabled = 'A');
    when 'read_budget' then
      s := cp.key_copy_src85('attach_vault_read281');
      return pol.reads_per_day = 12 and position('reads.limit' in s) > 0 and position('reads_limit' in s) > 0
         and position('n >= pol.reads_per_day' in s) between 1 and position('attach_vault_secret_get281' in s);   -- the budget is asked before the lock key is touched
    when 'daily_check_seen' then
      return exists (select 1 from public.attach_vault_ledger281 where kind = 'check.daily' and at > now() - make_interval(hours => pol.check_hours * 2));
    when 'monthly_test_seen' then
      return exists (select 1 from public.attach_vault_ledger281 where kind = 'test.monthly' and at > now() - make_interval(days => pol.test_days));
    when 'read_only_door' then
      return (select count(*) = 1 from pg_proc where oid = 'cp.attach_vault()'::regprocedure and provolatile = 's')
         and (select count(*) = 1 from pg_proc where oid = 'cp.key_copy_card(bigint)'::regprocedure and provolatile = 's')
         and not has_function_privilege('cp_lookup', 'public.attach_vault_read281(uuid,text,text,text)', 'EXECUTE');
    when 'look_back' then
      return (cp.attach_vault_as_of(now() - interval '1 second') ->> 'outcome') in ('attention', 'watch', 'healthy', 'not_ready');
    when 'witness_seen' then
      return false;   -- no cosigned head is stored yet; the engine half brings the table and a later Hub file replaces this line with a look at it
    when 'random_source_seen' then
      return false;   -- the database cannot see how a key was made; the engine half reports it and a later Hub file reads that report
    when 'retire_after_proof' then
      s := cp.key_copy_src85('attach_vault_proven281');
      a := position('copy_not_the_same' in s); b := position('state = ''current'', proven_at' in s); c := position('attach_vault_secret_drop281' in s);
      return a > 0 and b > a and c > b;   -- compared first, then current, and only then the old secret goes
    when 'alert_on_event' then
      return cp.key_copy_src85('attach_vault_enroll281') like '%attach_vault_alert_open281(''machine.enrolled''%'
         and cp.key_copy_src85('attach_vault_read281') like '%attach_vault_alert_open281(''vault.read''%'
         and cp.key_copy_src85('attach_vault_read281') like '%attach_vault_alert_open281(''machine.refused''%';
    when 'planned_renewal' then
      return pol.rotate_days = 180 and cp.key_copy_src85('attach_vault_state281') like '%rotate_due%';
    when 'card_itself' then
      return null;   -- proven in the browser by the kernel, never claimed here
    else
      raise exception 'AD85: no probe named % (refused)', p_probe using errcode = '22023';
  end case;
end
$f$
$s0036$;
  execute $s0037$-- the benchmark as the card draws it: the state is worked out, never read from a column
create or replace function cp.key_copy_bench_rows85() returns table (id text, sort int, what text, bitcoin text, source text, ours text, state text)
language sql stable security definer set search_path = pg_catalog, cp as $f$
  select b.id, b.sort, b.what, b.bitcoin, b.source, b.ours,
         case when b.stage = 'card' then 'card'
              when coalesce(cp.key_copy_probe85(b.probe), false) then 'live'
              when b.stage = 'engine' then 'engine'
              else 'broken' end
    from cp.key_copy_bench85 b
$f$
$s0037$;
  execute $s0038$-- the footer match: 'match' = the needle stands in that footer line now, 'missing' = the footer record has no such words, 'no_record' = this database has no footer record (a test database)
create or replace function cp.key_copy_footer_rows85() returns table (id int, line_name text, needle text, how text, state text)
language plpgsql stable security definer set search_path = pg_catalog, cp as $f$
declare r record; hit boolean; has_table boolean := to_regclass('public.transport_footer275') is not null;
begin
  for r in select * from cp.key_copy_footer85 f order by f.id loop
    id := r.id; line_name := r.line_name; needle := r.needle; how := r.how;
    if not has_table then state := 'no_record';
    else
      execute 'select exists (select 1 from public.transport_footer275 t where t.where_text = $1 and position($2 in t.what_text) > 0)' into hit using r.line_name, r.needle;
      state := case when hit then 'match' else 'missing' end;
    end if;
    return next;
  end loop;
end
$f$
$s0038$;
  execute $s0039$-- 9) THE DOORS (STABLE, read only, 8 s statement and 1 s lock timeouts) ----------------------------------------------------------------------------------------------
-- the envelope: the text is what is hashed, signed and checked; the reader works on exactly these bytes
create or replace function cp.key_copy_envelope85(p_body jsonb) returns jsonb
language sql immutable strict set search_path = pg_catalog as $f$
  select jsonb_build_object('schema', p_body ->> 'schema', 'text', p_body::text,
                            'sha256', encode(sha256(convert_to(p_body::text, 'UTF8')), 'hex'),
                            'sha512', encode(sha512(convert_to(p_body::text, 'UTF8')), 'hex'))
$f$
$s0039$;
  execute $s0040$-- the checkpoint of a tree and the proof from an older size; seen = 0 means the reader has no older head
create or replace function cp.key_copy_checkpoint85(p_upto timestamptz, p_seen bigint) returns jsonb
language plpgsql stable security definer set search_path = pg_catalog, cp as $f$
declare t256 jsonb := cp.key_copy_tree85(cp.key_copy_ledger_leaves85('sha256', p_upto), 'sha256'); n bigint := (t256 ->> 'size')::bigint; r512 text;
begin
  r512 := cp.key_copy_tree85(cp.key_copy_ledger_leaves85('sha512', p_upto), 'sha512') ->> 'root';
  return jsonb_build_object(
    'origin', 'anexomail.com/attachment-key-copy', 'size', n, 'root256', t256 ->> 'root', 'root512', r512,
    'text', cp.key_copy_checkpoint_text85(n, t256 ->> 'root'), 'mark', cp.key_copy_mark85(t256 ->> 'root'),
    'seen', p_seen,
    -- a reader that saw MORE lines than exist now gets no proof: its kernel then says the record shrank
    'path', case when p_seen between 1 and n then to_jsonb(cp.key_copy_consistency85(t256, p_seen)) else '[]'::jsonb end);
end
$f$
$s0040$;
  execute $s0041$create or replace function cp.key_copy_card(p_seen bigint default 0) returns jsonb
language plpgsql stable security definer set search_path = pg_catalog, pg_temp set statement_timeout = '8s' set lock_timeout = '1s' as $f$
declare card jsonb; bench jsonb; foot jsonb; ck jsonb;
begin
  if p_seen is null or p_seen < 0 or p_seen > 1000000000 then
    raise exception 'AD85: the last seen size is a whole number from 0 (refused: %)', p_seen using errcode = '22023';
  end if;
  card := cp.attach_vault() - 'answer_sha256' - 'answer_sha512';
  ck := cp.key_copy_checkpoint85(null, p_seen);
  select jsonb_agg(jsonb_build_object('id', b.id, 'what', b.what, 'bitcoin', b.bitcoin, 'source', b.source, 'ours', b.ours, 'state', b.state) order by b.sort) into bench from cp.key_copy_bench_rows85() b;
  select jsonb_agg(jsonb_build_object('line', f.line_name, 'needle', f.needle, 'how', f.how, 'state', f.state) order by f.id) into foot from cp.key_copy_footer_rows85() f;
  return cp.key_copy_envelope85(jsonb_build_object(
    'schema', 'ad85.card.v1', 'card', card, 'alerts', cp.attach_vault_alerts(30), 'checkpoint', ck, 'benchmark', bench, 'footer', foot));
end
$f$
$s0041$;
  execute $s0042$create or replace function cp.key_copy_past(p_days int, p_seen bigint default 0) returns jsonb
language plpgsql stable security definer set search_path = pg_catalog, pg_temp set statement_timeout = '8s' set lock_timeout = '1s' as $f$
declare at_ timestamptz; past jsonb; ck jsonb; now_ck jsonb;
begin
  if p_days is null or p_days < 1 or p_days > 399 then
    raise exception 'AD85: a look back is given for 1 to 399 days (refused: %)', p_days using errcode = '22023';
  end if;
  at_ := now() - make_interval(days => p_days);
  past := cp.attach_vault_as_of(at_);
  ck := cp.key_copy_checkpoint85(at_, 0);
  -- the proof that the record of that day is the beginning of today's record
  now_ck := cp.key_copy_checkpoint85(null, (ck ->> 'size')::bigint);
  return cp.key_copy_envelope85(jsonb_build_object('schema', 'ad85.past.v1', 'days_back', p_days, 'past', past, 'then', ck, 'checkpoint', now_ck));
end
$f$
$s0042$;
  execute $s0043$create or replace function cp.key_copy_line_proof(p_line bigint) returns jsonb
language plpgsql stable security definer set search_path = pg_catalog, pg_temp set statement_timeout = '8s' set lock_timeout = '1s' as $f$
declare r record; t jsonb;
begin
  select l.seq, l.at, l.kind, l.row256, l.row512 into r from public.attach_vault_ledger281 l where l.seq = p_line;
  if not found then raise exception 'AD85: the ledger has no line % (refused)', p_line using errcode = '22023'; end if;
  t := cp.key_copy_tree85(cp.key_copy_ledger_leaves85('sha256', null), 'sha256');
  return cp.key_copy_envelope85(jsonb_build_object('schema', 'ad85.line.v1', 'line', r.seq, 'day', (r.at at time zone 'UTC')::date, 'kind', r.kind, 'row256', r.row256, 'row512', r.row512,
    'leaf', encode(cp.key_copy_leaf85('sha256', cp.key_copy_leaf_data85(r.seq, r.row256, r.row512)), 'hex'), 'size', t -> 'size', 'root256', t -> 'root',
    'path', to_jsonb(cp.key_copy_inclusion85(t, r.seq - 1))));
end
$f$
$s0043$;
  execute $s0044$-- THE SECOND CHANNEL: one plain line for the look script on the server. It is read by the owner of the database over his own shell, never through the Hub, so a changed Hub screen can not change it too.
-- It gives the same ledger number and the same short mark that the card shows, and how many benchmark rows are true now. Closed to every client role and to the Hub role.
create or replace function cp.key_copy_look85() returns text
language plpgsql stable security definer set search_path = pg_catalog, cp as $f$
declare ck jsonb := cp.key_copy_checkpoint85(null, 0); live_n bigint; broken_n bigint; breaks bigint;
begin
  select count(*) filter (where state = 'live'), count(*) filter (where state = 'broken') into live_n, broken_n from cp.key_copy_bench_rows85();
  select count(*) into breaks from cp.key_copy_anchor_breaks85();
  return 'ledger head ' || (ck ->> 'size') || '  mark ' || (ck ->> 'mark')
      || '  chain ' || case when (public.attach_vault_verify281() ->> 'ok')::boolean then 'verifies' else 'BROKEN' end
      || '  since installs ' || case when breaks = 0 then 'unchanged' else 'CHANGED' end
      || '  benchmark live ' || live_n::text || ' broken ' || broken_n::text;
end
$f$
$s0044$;
  execute $s0045$-- 10) VERIFY OF THE INSTALL LEDGER AND THE BODY THAT IT RECORDS -----------------------------------------------------------------------------------------------------------
create or replace function cp.key_copy_install_verify85() returns jsonb language plpgsql stable security definer set search_path = pg_catalog, cp as $f$
declare r record; p256 text; p512 text; n bigint := 0;
begin
  for r in select * from cp.key_copy_install85 order by seq loop
    n := n + 1;
    if r.seq <> n or r.prev256 is distinct from p256 or r.prev512 is distinct from p512 then return jsonb_build_object('ok', false, 'broken_at', r.seq, 'why', 'order'); end if;
    if r.row256 <> cp.key_copy_row85(r.seq, r.at, r.body256, r.body512, r.led_size, r.led_root, r.prev256, r.prev512, 'sha256') then return jsonb_build_object('ok', false, 'broken_at', r.seq, 'why', 'sha256'); end if;
    if r.row512 <> cp.key_copy_row85(r.seq, r.at, r.body256, r.body512, r.led_size, r.led_root, r.prev256, r.prev512, 'sha512') then return jsonb_build_object('ok', false, 'broken_at', r.seq, 'why', 'sha512'); end if;
    p256 := r.row256; p512 := r.row512;
  end loop;
  return jsonb_build_object('ok', true, 'lines', n, 'head256', p256, 'head512', p512);
end
$f$
$s0045$;
  execute $s0046$-- THE ANCHORS: at every install the head of the E281 ledger was written into this chained, append-only table. Today's ledger must still give each of those heads for its first lines. A ledger written
-- again by somebody who holds the database is caught here too, even when no browser ever looked at it before.
create or replace function cp.key_copy_anchor_breaks85() returns table (install_seq bigint, led_size bigint, why text)
language plpgsql stable security definer set search_path = pg_catalog, cp as $f$
declare r record; lv bytea[] := cp.key_copy_ledger_leaves85('sha256', null); n bigint := coalesce(array_length(lv, 1), 0);
begin
  for r in select i.seq, i.led_size as sz, i.led_root as rt from cp.key_copy_install85 i order by i.seq loop
    install_seq := r.seq; led_size := r.sz;
    if r.sz > n then why := 'the ledger is shorter than at the install'; return next;
    elsif cp.key_copy_tree85(lv[1:r.sz::int], 'sha256') ->> 'root' <> r.rt then why := 'a line from before the install was changed'; return next;
    end if;
  end loop;
end
$f$
$s0046$;
  execute $s0047$create or replace function cp.key_copy_body85() returns text language sql stable security definer set search_path = pg_catalog, cp as $f$
  select (select string_agg(p.proname || ':' || p.prosrc, E'\n' order by p.proname, p.oid) from pg_proc p where p.pronamespace = 'cp'::regnamespace and p.proname like 'key\_copy\_%')
      || E'\n' || (select string_agg(concat_ws('|', b.id, b.sort, b.what, b.bitcoin, b.source, b.ours, b.stage, b.probe), E'\n' order by b.sort) from cp.key_copy_bench85 b)
      || E'\n' || (select string_agg(concat_ws('|', f.id, f.line_name, f.needle, f.how), E'\n' order by f.id) from cp.key_copy_footer85 f)
$f$
$s0047$;
  execute $s0048$-- 11) DRIFT CENSUS: every way this file could become untrue or unsafe, counted --------------------------------------------------------------------------------------------
create or replace function cp.key_copy_drift85() returns table (what text, n bigint) language plpgsql stable security definer set search_path = pg_catalog, cp as $f$
declare c bigint; x text; r record;
        doors text[] := array['cp.key_copy_card(bigint)', 'cp.key_copy_past(integer,bigint)', 'cp.key_copy_line_proof(bigint)'];
begin
  foreach x in array doors loop
    if to_regprocedure(x) is null then what := 'door_missing:' || x; n := 1; return next; continue; end if;
    if not exists (select 1 from pg_proc p where p.oid = to_regprocedure(x) and p.prosecdef and p.provolatile = 's' and exists (select 1 from unnest(p.proconfig) g where g like 'search_path=%')) then
      what := 'door_shape:' || x; n := 1; return next;
    end if;
    if not has_function_privilege('cp_lookup', to_regprocedure(x), 'EXECUTE') then what := 'door_hub_missing:' || x; n := 1; return next; end if;
  end loop;
  -- nobody but cp_lookup runs a door, and nobody at all runs an inner function
  for r in select p.oid, p.oid::regprocedure::text as sig, ro.rolname from pg_proc p cross join (select rolname from pg_roles where rolname in ('anon', 'authenticated', 'cp_lookup', 'service_role') union all select 'public') ro
            where p.pronamespace = 'cp'::regnamespace and p.proname like 'key\_copy\_%' and has_function_privilege(ro.rolname, p.oid, 'EXECUTE') loop
    if not (r.rolname = 'cp_lookup' and r.oid = any (array(select to_regprocedure(d)::oid from unnest(doors) d))) then what := 'open_function:' || r.rolname || ':' || r.sig; n := 1; return next; end if;
  end loop;
  if exists (select 1 from pg_proc p where p.pronamespace = 'cp'::regnamespace and p.proname in ('key_copy_card', 'key_copy_past', 'key_copy_line_proof') and p.prosrc ~* '(\minsert\M|\mupdate\M|\mdelete\M|clocks281|alert_open281|secret_get281)') then
    what := 'door_writes_or_reads_the_lock'; n := 1; return next;
  end if;
  select count(*) into c from cp.key_copy_bench_rows85() b where b.state = 'broken';
  if c > 0 then what := 'benchmark_row_not_true_now'; n := c; return next; end if;
  select count(*) into c from cp.key_copy_bench85;
  if c < 19 then what := 'benchmark_row_dropped'; n := 19 - c; return next; end if;
  select count(*) into c from cp.key_copy_footer_rows85() f where f.state = 'missing';
  if c > 0 then what := 'footer_line_missing'; n := c; return next; end if;
  select count(*) into c from cp.key_copy_footer85;
  if c < 15 then what := 'footer_row_dropped'; n := 15 - c; return next; end if;
  select count(*) into c from pg_trigger where tgrelid in ('cp.key_copy_bench85'::regclass, 'cp.key_copy_footer85'::regclass, 'cp.key_copy_install85'::regclass) and not tgisinternal and tgenabled = 'A';
  if c <> 6 then what := 'wall_missing_or_not_always'; n := abs(6 - c); return next; end if;
  select count(*) into c from pg_class where oid in ('cp.key_copy_bench85'::regclass, 'cp.key_copy_footer85'::regclass, 'cp.key_copy_install85'::regclass) and not (relrowsecurity and relforcerowsecurity);
  if c > 0 then what := 'rls_not_forced'; n := c; return next; end if;
  select count(*) into c from pg_policies where schemaname = 'cp' and tablename in ('key_copy_bench85', 'key_copy_footer85', 'key_copy_install85') and permissive = 'RESTRICTIVE';
  if c < 3 then what := 'restrictive_missing'; n := 3 - c; return next; end if;
  select count(*) into c from pg_roles ro cross join (values ('cp.key_copy_bench85'), ('cp.key_copy_footer85'), ('cp.key_copy_install85')) t(tbl)
   where ro.rolname in ('cp_lookup', 'anon', 'authenticated', 'service_role') and has_table_privilege(ro.rolname, t.tbl, 'SELECT,INSERT,UPDATE,DELETE');
  if c > 0 then what := 'table_right_open'; n := c; return next; end if;
  if not (cp.key_copy_install_verify85() ->> 'ok')::boolean then what := 'install_chain_broken'; n := 1; return next; end if;
  select count(*) into c from cp.key_copy_anchor_breaks85();
  if c > 0 then what := 'ledger_rewritten_since_install'; n := c; return next; end if;
  if not exists (select 1 from cp.key_copy_install85 where body256 = encode(sha256(convert_to(cp.key_copy_body85(), 'UTF8')), 'hex')) then what := 'install_line_missing'; n := 1; return next; end if;
  select count(*) into c from cp.attach_vault_drift84();
  if c > 0 then what := 'ad84_drift'; n := c; return next; end if;
  if exists (select 1 from pg_event_trigger where evtname in ('key_copy_ddl85', 'key_copy_ddl85_drop') and evtenabled <> 'A') then what := 'guard_not_always'; n := 1; return next; end if;
end
$f$
$s0048$;
  execute $s0049$create or replace function cp.key_copy_audit85() returns jsonb language sql stable security definer set search_path = pg_catalog, cp as $f$
  select jsonb_build_object(
    'ok', not exists (select 1 from cp.key_copy_drift85()),
    'drift', coalesce((select jsonb_agg(jsonb_build_object('what', what, 'n', n)) from cp.key_copy_drift85()), '[]'::jsonb),
    'benchmark', (select jsonb_object_agg(state, n) from (select state, count(*) as n from cp.key_copy_bench_rows85() group by state) x),
    'footer', (select jsonb_object_agg(state, n) from (select state, count(*) as n from cp.key_copy_footer_rows85() group by state) x),
    'install', cp.key_copy_install_verify85())
$f$
$s0049$;
  execute $s0050$-- 12) DDL GUARD (ENABLE ALWAYS): doors, tables, walls and forced RLS can not be dropped, replaced or opened outside this install ---------------------------------------------
create or replace function cp.key_copy_guard85() returns event_trigger language plpgsql security definer set search_path = pg_catalog, cp as $f$
declare r record;
begin
  if coalesce(current_setting('anexo.ad85_install', true), '') = 'on' then return; end if;
  if tg_event = 'sql_drop' then
    for r in select * from pg_event_trigger_dropped_objects() loop
      if r.object_identity ~ '^cp\.key_copy_' or r.object_identity ~ ' on cp\.key_copy_' then
        raise exception 'AD85 guard: % may not be dropped outside the AD85 install (refused)', r.object_identity using errcode = 'P0A86';
      end if;
    end loop;
    return;
  end if;
  for r in select * from pg_event_trigger_ddl_commands() loop
    if r.command_tag in ('CREATE FUNCTION', 'ALTER FUNCTION', 'ALTER TABLE', 'CREATE TRIGGER', 'ALTER TRIGGER', 'CREATE POLICY', 'ALTER POLICY') and coalesce(r.object_identity, '') ~ '(^|\s)cp\.key_copy_' then
      raise exception 'AD85 guard: % may be changed only by the AD85 install (refused)', r.object_identity using errcode = 'P0A86';
    end if;
  end loop;
  -- a GRANT names no object here, so the rights themselves are looked at
  if exists (select 1 from pg_proc p cross join pg_roles ro where p.pronamespace = 'cp'::regnamespace and p.proname like 'key\_copy\_%' and ro.rolname in ('anon', 'authenticated', 'service_role') and has_function_privilege(ro.rolname, p.oid, 'EXECUTE'))
     or exists (select 1 from pg_roles ro cross join (values ('key_copy_bench85'), ('key_copy_footer85'), ('key_copy_install85')) t(tbl)
                 where ro.rolname in ('cp_lookup', 'anon', 'authenticated', 'service_role') and to_regclass('cp.' || t.tbl) is not null and has_table_privilege(ro.rolname, to_regclass('cp.' || t.tbl), 'SELECT,INSERT,UPDATE,DELETE')) then
    raise exception 'AD85 guard: no client role gets a right on the key copy card (refused)' using errcode = 'P0A86';
  end if;
end
$f$
$s0050$;
  execute $s0051$do $g$
begin
  if not exists (select 1 from pg_event_trigger where evtname = 'key_copy_ddl85') then
    begin
      create event trigger key_copy_ddl85 on ddl_command_end
        when tag in ('ALTER TABLE', 'CREATE TRIGGER', 'ALTER TRIGGER', 'GRANT', 'CREATE FUNCTION', 'ALTER FUNCTION', 'CREATE POLICY', 'ALTER POLICY')
        execute function cp.key_copy_guard85();
    exception when insufficient_privilege then raise notice 'AD85: event triggers are not allowed for this role; walls and forced RLS still stand';
    end;
  end if;
  if not exists (select 1 from pg_event_trigger where evtname = 'key_copy_ddl85_drop') then
    begin
      create event trigger key_copy_ddl85_drop on sql_drop execute function cp.key_copy_guard85();
    exception when insufficient_privilege then raise notice 'AD85: event triggers are not allowed for this role (drop guard)';
    end;
  end if;
  if exists (select 1 from pg_event_trigger where evtname = 'key_copy_ddl85') then execute 'alter event trigger key_copy_ddl85 enable always'; end if;
  if exists (select 1 from pg_event_trigger where evtname = 'key_copy_ddl85_drop') then execute 'alter event trigger key_copy_ddl85_drop enable always'; end if;
end
$g$
$s0051$;
  execute $s0052$comment on function cp.key_copy_card(bigint) is 'AD85: the ONE answer of the Hub key copy card, STABLE and read only: AD84 card, alerts, checkpoint, growth proof from the last seen size, benchmark, footer; one text, SHA-256 AND SHA-512.'
$s0052$;
  execute $s0053$comment on function cp.key_copy_past(int, bigint) is 'AD85: the look back (1 to 399 days) with the record head of that day and the proof that it is the beginning of today''s record.'
$s0053$;
  execute $s0054$comment on function cp.key_copy_line_proof(bigint) is 'AD85: RFC 9162 inclusion proof of one E281 ledger line; number, day, kind and hashes only.'
$s0054$;
  execute $s0055$comment on function cp.key_copy_probe85(text) is 'AD85: the closed list of benchmark probes; each looks at the real E281 and AD84 objects now.'
$s0055$;
  execute $s0056$-- 13) RIGHTS AFTER THE LAST FUNCTION: every function of this file is closed to everybody, then exactly three doors open to cp_lookup --------------------------------------------
do $r$
declare f text; client text; t text;
begin
  perform set_config('anexo.ad85_install', 'on', false);
  for f in select p.oid::regprocedure::text from pg_proc p where p.pronamespace = 'cp'::regnamespace and p.proname like 'key\_copy\_%' loop
    perform pg_temp.ad85_ddl(format('revoke all on function %s from public', f));
    foreach client in array array['anon', 'authenticated', 'cp_lookup', 'service_role'] loop
      if exists (select 1 from pg_roles where rolname = client) then perform pg_temp.ad85_ddl(format('revoke all on function %s from %I', f, client)); end if;
    end loop;
  end loop;
  foreach t in array array['key_copy_bench85', 'key_copy_footer85', 'key_copy_install85'] loop
    perform pg_temp.ad85_ddl(format('revoke all on table cp.%I from public', t));
    foreach client in array array['anon', 'authenticated', 'cp_lookup', 'service_role'] loop
      if exists (select 1 from pg_roles where rolname = client) then perform pg_temp.ad85_ddl(format('revoke all on table cp.%I from %I', t, client)); end if;
    end loop;
  end loop;
  perform pg_temp.ad85_ddl('grant usage on schema cp to cp_lookup');
  foreach f in array array['cp.key_copy_card(bigint)', 'cp.key_copy_past(integer,bigint)', 'cp.key_copy_line_proof(bigint)'] loop
    perform pg_temp.ad85_ddl(format('grant execute on function %s to cp_lookup', f));
  end loop;
end
$r$
$s0056$;
  execute $s0057$-- 14) THE INSTALL LINE: once per body here, and once on the E225 system ledger where that ledger exists --------------------------------------------------------------------------
do $i$
declare b text := cp.key_copy_body85(); h256 text; h512 text; seen boolean;
begin
  perform set_config('anexo.ad85_install', 'on', false);
  h256 := encode(sha256(convert_to(b, 'UTF8')), 'hex');
  h512 := encode(sha512(convert_to(b, 'UTF8')), 'hex');
  if not exists (select 1 from cp.key_copy_install85 where body256 = h256 and body512 = h512) then
    insert into cp.key_copy_install85 (seq, body256, body512, led_size, led_root, row256, row512) values (0, h256, h512, 0, repeat('0', 64), repeat('0', 64), repeat('0', 128));
  end if;
  if to_regprocedure('public.org_ledger_append225(text,text,jsonb)') is not null and to_regclass('public.org_system_ledger225') is not null then
    execute 'select exists (select 1 from public.org_system_ledger225 where kind = $1 and payload ->> ''body256'' = $2)' into seen using 'hub.keycopy85', h256;
    if not seen then
      execute 'select public.org_ledger_append225($1, $2, $3)' using 'hub.keycopy85', 'AD85', jsonb_build_object('what', 'K11.1 LV-13 Hub key copy card (his 26 Dec 2026 00:36 word)',
        'body256', h256, 'head256', cp.key_copy_install_verify85() ->> 'head256', 'head512', cp.key_copy_install_verify85() ->> 'head512');
    end if;
  end if;
end
$i$
$s0057$;
  execute $s0058$-- 15) SELFTEST (rolled back; the install switch is OFF inside it, so every wall and the guard are tried for real) ----------------------------------------------------------------
do $st$
declare
  facts int := 0; refused int := 0; e jsonb; b jsonb; t jsonb; t2 jsonb; lv bytea[]; i int; m int; q int; pr text[]; bad text[]; roots text[] := '{}'; ok boolean; r record; alg text;
  -- the eight leaves of the Certificate Transparency reference tree (RFC 6962 code) and the known heads of the trees of 1, 2, 3 and 8 leaves
  ref text[] := array['', '00', '10', '2021', '3031', '40414243', '5051525354555657', '606162636465666768696a6b6c6d6e6f'];
begin
  perform set_config('anexo.ad85_install', 'off', true);

  -- KNOWN ANSWERS: the tree of this file is the RFC tree, not only a tree that agrees with itself
  select array_agg(cp.key_copy_leaf85('sha256', decode(x, 'hex')) order by o) into lv from unnest(ref) with ordinality u(x, o);
  if cp.key_copy_tree85(lv[1:1], 'sha256') ->> 'root' <> '6e340b9cffb37a989ca544e6bb780a2c78901d3fb33738768511a30617afa01d' then raise exception 'AD85 selftest: RFC tree of 1 leaf'; end if; facts := facts + 1;
  if cp.key_copy_tree85(lv[1:2], 'sha256') ->> 'root' <> 'fac54203e7cc696cf0dfcb42c92a1d9dbaf70ad9e621f4bd8d98662f00e3c125' then raise exception 'AD85 selftest: RFC tree of 2 leaves'; end if; facts := facts + 1;
  if cp.key_copy_tree85(lv[1:3], 'sha256') ->> 'root' <> 'aeb6bcfe274b70a14fb067a5e5578264db0fa9b51af5e0ba159158f329e06e77' then raise exception 'AD85 selftest: RFC tree of 3 leaves'; end if; facts := facts + 1;
  if cp.key_copy_tree85(lv, 'sha256') ->> 'root' <> '5dc9da79a70659a9ad559cb701ded9a2ab9d823aad2f4960cfe370eff4604328' then raise exception 'AD85 selftest: RFC tree of 8 leaves'; end if; facts := facts + 1;
  if cp.key_copy_tree85('{}', 'sha256') ->> 'root' <> 'e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855' then raise exception 'AD85 selftest: the empty tree head is SHA-256 of nothing'; end if; facts := facts + 1;

  -- PROPERTY PROOF with both algorithms: every tree of 1 to 20 leaves, every line, every pair of sizes; a changed path, leaf, size or head never verifies
  foreach alg in array array['sha256', 'sha512'] loop
    select array_agg(cp.key_copy_leaf85(alg, convert_to('line ' || g, 'UTF8')) order by g) into lv from generate_series(1, 20) g;
    roots := '{}';
    for i in 1 .. 20 loop
      t := cp.key_copy_tree85(lv[1:i], alg);
      roots := roots || (t ->> 'root');
      for m in 0 .. i - 1 loop
        pr := cp.key_copy_inclusion85(t, m);
        if not cp.key_copy_inclusion_ok85(alg, encode(lv[m + 1], 'hex'), m, i, pr, roots[i]) then raise exception 'AD85 property: inclusion % of % (%)', m, i, alg; end if;
        if cp.key_copy_inclusion_ok85(alg, encode(cp.key_copy_h85(alg, 'x'), 'hex'), m, i, pr, roots[i]) then raise exception 'AD85 property: a foreign line was proven inside the tree'; end if;
        facts := facts + 1;
      end loop;
      for m in 1 .. i loop
        pr := cp.key_copy_consistency85(t, m);
        if not cp.key_copy_consistency_ok85(alg, m, i, roots[m], roots[i], pr) then raise exception 'AD85 property: growth % to % (%)', m, i, alg; end if;
        if m < i then
          if cp.key_copy_consistency_ok85(alg, m, i, encode(cp.key_copy_h85(alg, 'y'), 'hex'), roots[i], pr) then raise exception 'AD85 property: a rewritten old head was accepted (% to %)', m, i; end if;
          bad := pr; bad[cardinality(bad)] := encode(cp.key_copy_h85(alg, 'z'), 'hex');
          if cp.key_copy_consistency_ok85(alg, m, i, roots[m], roots[i], bad) then raise exception 'AD85 property: a changed path was accepted (% to %)', m, i; end if;
        end if;
        facts := facts + 1;
      end loop;
    end loop;
  end loop;
  -- THE ATTACK THIS FILE EXISTS FOR: a ledger written again from line 3, longer than before, can not be shown as grown
  select array_agg(cp.key_copy_leaf85('sha256', convert_to(case when g = 3 then 'line three, rewritten' else 'line ' || g end, 'UTF8')) order by g) into lv from generate_series(1, 12) g;
  t2 := cp.key_copy_tree85(lv, 'sha256');
  select array_agg(cp.key_copy_leaf85('sha256', convert_to('line ' || g, 'UTF8')) order by g) into lv from generate_series(1, 7) g;
  t := cp.key_copy_tree85(lv, 'sha256');
  if cp.key_copy_consistency_ok85('sha256', 7, 12, t ->> 'root', t2 ->> 'root', cp.key_copy_consistency85(t2, 7)) then raise exception 'AD85 selftest: a rewritten, longer ledger passed as grown'; end if; facts := facts + 1;

  -- THE CARD: one text, both hashes, the real AD84 answer inside, no secret word, the checkpoint equal to the ledger
  e := cp.key_copy_card(0); b := (e ->> 'text')::jsonb;
  if e ->> 'sha256' <> encode(sha256(convert_to(e ->> 'text', 'UTF8')), 'hex') or e ->> 'sha512' <> encode(sha512(convert_to(e ->> 'text', 'UTF8')), 'hex') then raise exception 'AD85 selftest: the hashes of the card text'; end if; facts := facts + 1;
  if b ->> 'schema' <> 'ad85.card.v1' or not (b ?& array['card', 'alerts', 'checkpoint', 'benchmark', 'footer']) then raise exception 'AD85 selftest: the card body'; end if; facts := facts + 1;
  if ((b -> 'card') - array['as_of', 'clocks']) <> (cp.attach_vault() - array['as_of', 'clocks', 'answer_sha256', 'answer_sha512']) then raise exception 'AD85 selftest: PARITY, the card must be the AD84 answer'; end if; facts := facts + 1;
  if e::text ~* '\\"(lock|lock_hex|secret|secret_hex|nonce|proof|key_hex|box_path|machine_fp|copy_key_id)\\"' then raise exception 'AD85 selftest: a secret word reached the card'; end if; facts := facts + 1;
  if (b -> 'checkpoint' ->> 'size')::bigint <> (select count(*) from public.attach_vault_ledger281) or (b -> 'checkpoint' ->> 'size') <> (b -> 'card' -> 'ledger' ->> 'lines') then raise exception 'AD85 selftest: the checkpoint size'; end if; facts := facts + 1;
  if (b -> 'checkpoint' ->> 'text') <> 'anexomail.com/attachment-key-copy' || E'\n' || (b -> 'checkpoint' ->> 'size') || E'\n' || encode(decode(b -> 'checkpoint' ->> 'root256', 'hex'), 'base64') || E'\n' then raise exception 'AD85 selftest: the C2SP checkpoint text'; end if; facts := facts + 1;
  if replace(lower(b -> 'checkpoint' ->> 'mark'), ' ', '') <> left(b -> 'checkpoint' ->> 'root256', 16) then raise exception 'AD85 selftest: the short mark is the head''s own beginning'; end if; facts := facts + 1;
  if length(b -> 'checkpoint' ->> 'root512') <> 128 then raise exception 'AD85 selftest: the SHA-512 head'; end if; facts := facts + 1;
  -- the growth proof the browser asks for, from every size the real ledger ever had (at most the last 25), against heads worked out alone
  t := cp.key_copy_tree85(cp.key_copy_ledger_leaves85('sha256', null), 'sha256'); q := (t ->> 'size')::int;
  for i in greatest(1, q - 24) .. q loop
    b := (cp.key_copy_card(i) ->> 'text')::jsonb -> 'checkpoint';
    pr := array(select jsonb_array_elements_text(b -> 'path'));
    if not cp.key_copy_consistency_ok85('sha256', i, q, cp.key_copy_tree85((cp.key_copy_ledger_leaves85('sha256', null))[1:i], 'sha256') ->> 'root', b ->> 'root256', pr) then raise exception 'AD85 selftest: the real ledger could not prove its growth from line %', i; end if;
    facts := facts + 1;
  end loop;
  if jsonb_array_length((cp.key_copy_card(q + 5) ->> 'text')::jsonb -> 'checkpoint' -> 'path') <> 0 then raise exception 'AD85 selftest: a reader that saw more lines must get no proof'; end if; facts := facts + 1;
  if q > 0 then
    b := (cp.key_copy_line_proof(1) ->> 'text')::jsonb;
    if not cp.key_copy_inclusion_ok85('sha256', b ->> 'leaf', 0, (b ->> 'size')::bigint, array(select jsonb_array_elements_text(b -> 'path')), b ->> 'root256') then raise exception 'AD85 selftest: the proof of ledger line 1'; end if; facts := facts + 1;
  end if;
  b := (cp.key_copy_past(1) ->> 'text')::jsonb;
  if b ->> 'schema' <> 'ad85.past.v1' or (b ->> 'days_back')::int <> 1 or (b -> 'past' ->> 'outcome') not in ('attention', 'watch', 'healthy', 'not_ready') then raise exception 'AD85 selftest: the look back'; end if; facts := facts + 1;

  -- THE SECOND CHANNEL says the same number and the same mark as the card, and nobody but the owner can ask it
  b := (cp.key_copy_card(0) ->> 'text')::jsonb -> 'checkpoint';
  if position('ledger head ' || (b ->> 'size') || '  mark ' || (b ->> 'mark') in cp.key_copy_look85()) <> 1 then raise exception 'AD85 selftest: the look line and the card must show one number and one mark'; end if; facts := facts + 1;
  if has_function_privilege('cp_lookup', 'cp.key_copy_look85()', 'EXECUTE') then raise exception 'AD85 selftest: the second channel must not run through the Hub role'; end if; facts := facts + 1;

  -- THE ANCHORS: today's ledger still gives every head written at an install; a ledger line changed past its walls is caught (tried here on a copy of the rule, the real ledger is never touched)
  if exists (select 1 from cp.key_copy_anchor_breaks85()) then raise exception 'AD85 selftest: the ledger is not the one of the last install'; end if; facts := facts + 1;
  if not exists (select 1 from cp.key_copy_install85 where led_size > 0) and q > 0 then raise exception 'AD85 selftest: the install line has no anchor'; end if; facts := facts + 1;
  lv := cp.key_copy_ledger_leaves85('sha256', null);
  if q > 0 then
    m := (select max(i85.led_size)::int from cp.key_copy_install85 i85);
    lv[1] := cp.key_copy_leaf85('sha256', convert_to('another first line', 'UTF8'));
    if cp.key_copy_tree85(lv[1:m], 'sha256') ->> 'root' = (select i85.led_root from cp.key_copy_install85 i85 where i85.led_size = m limit 1) then raise exception 'AD85 selftest: a changed first line kept the anchor'; end if; facts := facts + 1;
  end if;

  -- THE BENCHMARK: 19 rows, no broken row, engine rows not claimed without a line in the ledger, card rows never claimed here
  if (select count(*) from cp.key_copy_bench_rows85()) < 19 then raise exception 'AD85 selftest: the benchmark lost a row'; end if; facts := facts + 1;
  if exists (select 1 from cp.key_copy_bench_rows85() where state = 'broken') then raise exception 'AD85 selftest: not true now: %', (select string_agg(id, ', ') from cp.key_copy_bench_rows85() where state = 'broken'); end if; facts := facts + 1;
  for r in select x.id, x.state from cp.key_copy_bench_rows85() x where x.id in ('B-7', 'B-8') loop
    if (r.state = 'live') <> exists (select 1 from public.attach_vault_ledger281 where kind = case r.id when 'B-7' then 'check.daily' else 'test.monthly' end and at > now() - case r.id when 'B-7' then interval '48 hours' else interval '30 days' end) then
      raise exception 'AD85 selftest: % must be live exactly when the ledger shows the work', r.id;
    end if; facts := facts + 1;
  end loop;
  if exists (select 1 from cp.key_copy_bench85 k join cp.key_copy_bench_rows85() x on x.id = k.id where k.stage = 'card' and x.state <> 'card') then raise exception 'AD85 selftest: a card row was claimed by the database'; end if; facts := facts + 1;
  if exists (select 1 from cp.key_copy_footer_rows85() where state = 'missing') then raise exception 'AD85 selftest: the footer record does not carry: %', (select string_agg(needle, ', ') from cp.key_copy_footer_rows85() where state = 'missing'); end if; facts := facts + 1;
  if exists (select 1 from cp.key_copy_drift85()) then raise exception 'AD85 selftest: drift census is not empty: %', (select string_agg(what, ', ') from cp.key_copy_drift85()); end if; facts := facts + 1;
  if not (cp.key_copy_audit85() ->> 'ok')::boolean then raise exception 'AD85 selftest: self-audit'; end if; facts := facts + 1;
  if exists (select 1 from cp.attach_vault_drift84()) then raise exception 'AD85 selftest: AD84 must stay whole beside AD85'; end if; facts := facts + 1;

  -- REFUSALS
  begin perform cp.key_copy_card(-1); raise exception 'AD85 selftest: no refusal of a negative size'; exception when sqlstate '22023' then refused := refused + 1; end;
  begin perform cp.key_copy_card(null); raise exception 'AD85 selftest: no refusal of an unknown size'; exception when sqlstate '22023' then refused := refused + 1; end;
  begin perform cp.key_copy_past(0); raise exception 'AD85 selftest: no refusal of 0 days'; exception when sqlstate '22023' then refused := refused + 1; end;
  begin perform cp.key_copy_past(400); raise exception 'AD85 selftest: no refusal of 400 days'; exception when sqlstate '22023' then refused := refused + 1; end;
  begin perform cp.key_copy_line_proof(0); raise exception 'AD85 selftest: no refusal of line 0'; exception when sqlstate '22023' then refused := refused + 1; end;
  begin perform cp.key_copy_probe85('always_true'); raise exception 'AD85 selftest: no refusal of an unknown probe'; exception when sqlstate '22023' then refused := refused + 1; end;
  begin perform cp.key_copy_tree85('{}', 'md5'); raise exception 'AD85 selftest: no refusal of a weak hash'; exception when sqlstate '22023' then refused := refused + 1; end;
  begin update cp.key_copy_bench85 set stage = 'now', probe = 'ledger_chain' where id = 'B-7'; raise exception 'AD85 selftest: no refusal, a row was typed live'; exception when sqlstate 'P0A86' then refused := refused + 1; end;
  begin delete from cp.key_copy_bench85 where id = 'B-7'; raise exception 'AD85 selftest: no refusal, a benchmark row was dropped'; exception when sqlstate 'P0A86' then refused := refused + 1; end;
  begin truncate cp.key_copy_bench85; raise exception 'AD85 selftest: no refusal of a truncate'; exception when sqlstate 'P0A86' then refused := refused + 1; end;
  begin update cp.key_copy_footer85 set needle = 'anything' where id = 1; raise exception 'AD85 selftest: no refusal of a footer change'; exception when sqlstate 'P0A86' then refused := refused + 1; end;
  begin update cp.key_copy_install85 set body256 = repeat('a', 64); raise exception 'AD85 selftest: no refusal of an install line change'; exception when sqlstate 'P0A86' then refused := refused + 1; end;
  begin delete from cp.key_copy_install85; raise exception 'AD85 selftest: no refusal of an install line delete'; exception when sqlstate 'P0A86' then refused := refused + 1; end;
  begin insert into cp.key_copy_install85 (seq, body256, body512, led_size, led_root, row256, row512) values (0, repeat('b', 64), repeat('b', 128), 0, repeat('0', 64), repeat('0', 64), repeat('0', 128)); raise exception 'AD85 selftest: no refusal of a forged install line'; exception when sqlstate 'P0A86' then refused := refused + 1; end;
  -- even with the switch on, a benchmark row can not be dropped
  perform set_config('anexo.ad85_install', 'on', true);
  begin delete from cp.key_copy_bench85 where id = 'B-19'; raise exception 'AD85 selftest: no refusal, the install dropped a row'; exception when sqlstate 'P0A86' then refused := refused + 1; end;
  perform set_config('anexo.ad85_install', 'off', true);
  -- ROOT FIX (his 26 Dec 2026 04:36 word): the selftest makes NO DDL at all. A DDL probe inside a rolled-back block was caught by plain PostgreSQL and by psql,
  -- but his Supabase SQL editor stopped the whole run on it. The DDL guard is proven by the CHECK file instead: both event triggers exist, are ENABLE ALWAYS
  -- and call cp.key_copy_guard85; the walls are proven by the DML refusals below and above, which every road catches.
  -- replica mode does not pass an ENABLE ALWAYS wall (a managed database may refuse the setting itself; the CHECK file still proves ALWAYS)
  begin
    perform set_config('session_replication_role', 'replica', true);
    begin update cp.key_copy_bench85 set ours = 'A changed claim written in replica mode' where id = 'B-1'; raise exception 'AD85 selftest: no refusal in replica mode'; exception when sqlstate 'P0A86' then refused := refused + 1; end;
    perform set_config('session_replication_role', 'origin', true);
  exception when insufficient_privilege then raise notice 'AD85 selftest: replica mode is not allowed for this role; the walls are proven by the CHECK file';
  end;
  if refused < 15 then raise exception 'AD85 selftest: only % refusals answered', refused; end if;

  raise notice 'AD85 selftest: ALL RULES PASSED (% facts incl. known RFC trees and every pair of sizes up to 20 in SHA-256 and SHA-512, % refusals; door STABLE, growth proof, benchmark probed, footer matched, drift empty)', facts, refused;
  raise exception 'AD85 selftest rollback' using errcode = 'P0A87';
exception when sqlstate 'P0A87' then null;
end
$st$
$s0058$;
  execute $s0059$-- the install switch goes off: from here every wall and the DDL guard refuse
select set_config('anexo.ad85_install', 'off', false)
$s0059$;
end
$one_ad85$;
select 'AD85 installed in one statement' as result;
