-- TARGET-DB: AWAM DATABASE (schema cp). NOT the Desk database: scripts/awam-sql.sh runs this file on the awam database; ad-auto.sh and ad-sql-run.sh skip every file with this line.
-- ANEXOMAIL RESOLUTION HUB AD86 (awam P7 K11.1, the three places of the key copy), 26 Dec 2026 PKT: when the founder makes his server or his backup storage BIGGER (a rescale at his
--   provider), the Hub accepts it by itself; anything that is not a plain growth of the SAME server or the SAME storage is held and the Hub is told.
--   His 26 Dec 2026 02:30 words: "STROAGE BOX KE SAATH CONNECT KERO JAB BHI STORAGE BOX HETZNER RESALE KERNA HO TOH HUB MERA USE KO AUTO ACCEPT KARAY SAMJHAY YEHI HETZNER PE BHI HAI KAL KO MERE
--   PASS USER ZEDIA AYA TOH MAIN STORAGE BOX AUR SERVER KO RESCALE KER SAKTA HOON. TEENO MAIN SQL EK LIKHO OLD SQL SE CONNECT KERO OLD SQL RETIRED NAHI HAI WOH IN KE SAATH MIL KE EK LOHA BANAO
--   DUNIYA KI ADVANCE SQL LIKHO 400+LINES KI ABHI KE ABHI."
--   His 26 Dec 2026 03:41 words (the MOVE, this edit): "Bilkul nayi machine lena (swap). Aap purana server chhod kar naya server lete hain, ya naya Storage Box. Hub ke liye yeh ek anjaan
--   machine hai LEKIN SYSTEM USE KO QABOOL KARAY GA DATA MIGRATE HOJAYE GA HASHES KE SAATH KE SAATH HER WOH TECHNOLOGY HOGI SAMJHAY FUTURE MAIN MAINAY KHUD KA SERVER LENA HAI TOH KYA MAIN PHASS
--   JAUN SAARA SYSTEM BANA KE SYSTEM KO FLIXBILE KERO. EDIT KERO SQL. GATES MEIN FOUNDER CHAIRMAN KA HUKAM HAI EK YEH SQL EDIT KERNI HAI AUR YEH LOOPHOLE KO KHATHAM KERO ... SAB KUCH AUTO
--   CHALAY GA JAHAN BHI JAUN GA SYSTEM AUTO RAHY GA YEH FASILA HAI CHABI AUTO CHALY GI. JIS MARZI SERVER YA DATABASE MAIN JAYE GI. NEW SQL AGAR HOGI OLD SQL SE CONNECT KERO YEH QANOON HAI."
--   -> section 13 (the move): a new server or a new backup storage is ACCEPTED BY ITSELF as soon as it PROVES, through the E281 key copy record, that it holds the SAME key (and, for a new
--   storage, that every stored file was copied and checked by its hashes). Nothing is in his hands. A machine that cannot prove it stays held, exactly as before.
-- E-SERIES-READ: E281 (attach_vault_ledger281, attach_vault_policy281, attach_vault_machine281: the three places and the one engine machine), E225 (org_ledger_append, install line with SHA-256
--   AND SHA-512), E279 (attach_seal_switch279). AD84 v2 (cp.attach_vault: the Hub reads counts and states only) and AD85 (cp.key_copy_card: one hashed answer) are asked, never copied, never changed.
-- CARRIED FORWARD: the three places of his 25 Dec 19:14 word stay as they are: the key on his server, the sealed copy on his backup storage, the lock in the lock store. AD86 adds one thing: the SIZE
--   of the server and of the backup storage, with one rule that tells a rescale (accepted by itself) from a swap (held). Names start with rescale86_ so the AD84 guard (attach_vault prefix) and the
--   AD85 guard (key_copy prefix) stay exactly as they are and never see this file.
-- SCHEMA-FIRST: cp schema and role cp_lookup (AD21); service_role (the engine, LV-14, is the only reporter); public.attach_vault_ledger281 (read only, for the cross-check of the server identity).
-- ADVANCE-RESEARCH: [BL-HUB-RESCALE] 26 Dec 2026, 7 pages read; each finding below is in this file as a rule, a column or a refusal:
--   [R1] docs.hetzner.com/cloud/servers/faq: a rescale moves "up- and downgrade to another plan"; only to a plan whose disk is "equal to or larger than the current disk"; the CPU type "may change
--        during a rescale"; after a rescale the partition must be resized by hand. -> a SMALLER server disk is impossible at the provider (verdict impossible, held, critical); cores and memory
--        may go down (shrank_ok); the identity is the server id only, never the CPU; the size the file system really has is reported too (fs_gb) and the Hub shows "resize pending".
--   [R2] docs.ansible.com hetzner.hcloud server module: the numeric id is the identifier of a server, server_type is not; upgrade_disk resizes the disk and should be false if a later downgrade
--        is wanted. -> identity256 = SHA-256 of the numeric server id; a disk that grew stays the floor for ever.
--   [R3] docs.hetzner.com/storage/storage-box/faq: an upgrade keeps all data ("you do not have to transfer your data") and "takes place without downtime"; boxes can be moved between projects.
--        -> a bigger backup storage with the same identity is accepted by itself; moving it to another project is not a swap because the identity is the box name, not the project.
--   [R4] docs.hetzner.com/storage/storage-box/general: access by the name uXXXXX.your-storagebox.de; the IP addresses "can change"; sub-accounts have their own name uXXXXX-subX and share the
--        space; snapshots are saved on the box and use its space. -> identity256 = SHA-256 of the main box name (never an IP, never a sub-account); used_gb counts snapshots too.
--   [R5] NIST SP 800-53 Rev 5 CM-3 (csf.tools): determine and document the types of changes that are controlled; document the decisions; retain the records; monitor. Enhancements CM-3(1)
--        automated documentation, notification and prohibition, CM-3(5) automated security response. -> the kinds of change are DATA (cp.rescale86_kind), every decision is one chained line
--        that is never changed, an unexpected change is prohibited by itself (held) and the Hub is told.
--   [R6] NIST CM-8 and CM-8(3) (csf.tools, tenable.com): the inventory reflects the system; an unauthorized component may be quarantined. -> a swapped server or box is held apart: it never
--        becomes the accepted place.
--   [R7] NIST SP 800-53 Rev 5 CM-3(5) automated security response and CM-8(3) automated unauthorized component detection: a new component is quarantined UNTIL it is authorized; here the
--        authorization is automatic and only by proof (the same vault key shown by a daily check on the new server, a proven copy written and read back on the new storage), never by a word.
--   [R8] NIST SP 800-57 Part 1 Rev 5, 5.3 and 6 (key states and continuity): a key moved to a new place keeps its identity; a move that brings a NEW key is a new key, not the same system. ->
--        a move is accepted only when the key id after the move equals the key id proven before it.
--   [R9] NIST SP 800-88 Rev 1 and ISO/IEC 27040 (storage migration): data moved to new media is verified against its recorded hashes before the old media is trusted less. -> a new storage is
--        accepted only when the count of files copied and checked (SHA-256 AND SHA-512 per file, by the engine) covers EVERY file the database itself counts, with one root fingerprint.
--   NOT FOUND ON THE PAGES READ, SO NOT CLAIMED: whether a backup storage can be made smaller and under which condition; here a smaller storage is accepted only with 20 percent room.
-- CHECK-FILE: docs/claude/anexomail-command-center/admin-desk/sql/checks/AD86-check.sql
-- THE RULE (pure, IMMUTABLE, proven over a grid below; the same list stands as data in cp.rescale86_kind):
--   first      = the first report of a place: accepted, it becomes the place.
--   same       = same identity, same numbers: no new line (idempotent), nothing to accept.
--   grew       = same identity, no number smaller, at least one bigger: ACCEPTED BY ITSELF (his rescale), info.
--   resized    = same identity and sizes, only the file system size changed (the partition was grown after a rescale): accepted, info.
--   shrank_ok  = server: fewer cores or less memory (a plan downgrade, [R1]); storage: smaller but still at least 20 percent above what is in use: accepted, watch.
--   too_small  = a SMALLER size that leaves less than 20 percent room above what is in use: NOT accepted, high; the old size stays the accepted one. (A place that only fills up is
--                not a change: no line is written and the Hub shows it as filling, from free_percent; review fix 26 Dec 02:4x.)
--   impossible = a server disk smaller than before: the provider never does that ([R1]), so this is another machine or a wrong report: NOT accepted, critical.
--   swapped    = another identity for the same place (another server, another box): held apart ([R6]), critical, UNTIL it proves itself (section 13). A swap never passes as a rescale.
--   moved      = (written only by section 13) the held new server or storage PROVED the same key (and, for storage, every file by its hashes): ACCEPTED BY ITSELF, watch, it becomes the place.
-- DATABASE MOVE: the key copy follows any database by itself: the key stays on the server and the sealed copy on the backup storage; on a new database the engine finds no copy and puts a fresh
--   one with a fresh lock (E281 put, proven), no hand needed. A size line is written in the database the engine talks to.
-- IDENTITY: the engine sends only SHA-256 of the server id or of the box host and user (64 hex), never the plain value. Numbers are whole gigabytes and cores within safe limits.
-- ONE STATEMENT INSTALL (his 26 Dec 2026 05:15 word): every statement of this file runs in order inside the ONE DO block below,
-- so the install switch and the helpers live for the whole run in every road (Supabase SQL editor, psql, the Hub SQL line).
do $one_ad86$
begin
  execute $s0001$create schema if not exists cp
$s0001$;
  execute $s0002$do $$ begin if not exists (select 1 from pg_roles where rolname = 'cp_lookup') then create role cp_lookup nologin; end if; end $$
$s0002$;
  execute $s0003$do $$ begin if not exists (select 1 from pg_roles where rolname = 'service_role') then create role service_role nologin; end if; end $$
$s0003$;
  execute $s0004$create or replace function pg_temp.ad86_ddl(p_sql text) returns void language plpgsql as $f$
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
$s0004$;
  execute $s0005$select set_config('anexo.ad86_install', 'on', false)
$s0005$;
  execute $s0006$-- 1. The places and the size lines -----------------------------------------------------------------------------------------------------
create table if not exists cp.rescale86_line (
  seq          bigint primary key,
  at           timestamptz not null default now(),
  place        text not null check (place in ('server', 'storage')),
  identity256  text not null check (identity256 ~ '^[0-9a-f]{64}$'),
  cores        int  check (cores is null or cores between 1 and 1024),
  memory_gb    int  check (memory_gb is null or memory_gb between 1 and 65536),
  disk_gb      int  check (disk_gb is null or disk_gb between 1 and 1048576),
  used_gb      int  not null check (used_gb between 0 and 1048576),
  fs_gb        int  check (fs_gb is null or fs_gb between 1 and 1048576),
  verdict      text not null check (verdict in ('first', 'grew', 'resized', 'shrank_ok', 'too_small', 'impossible', 'swapped', 'moved')),
  accepted     boolean not null,
  level        text not null check (level in ('info', 'watch', 'high', 'critical')),
  prev256      text not null check (prev256 ~ '^[0-9a-f]{64}$'),
  row256       text not null unique check (row256 ~ '^[0-9a-f]{64}$'),
  row512       text not null unique check (row512 ~ '^[0-9a-f]{128}$'),
  check (place <> 'server' or (cores is not null and memory_gb is not null and disk_gb is not null)),
  check (place <> 'storage' or (cores is null and memory_gb is null and disk_gb is not null)),
  check (place <> 'storage' or fs_gb is null),
  check (accepted = (verdict in ('first', 'grew', 'resized', 'shrank_ok', 'moved'))),
  check (level = case verdict when 'first' then 'info' when 'grew' then 'info' when 'resized' then 'info' when 'shrank_ok' then 'watch' when 'moved' then 'watch' when 'too_small' then 'high' else 'critical' end)
)
$s0006$;
  execute $s0007$-- 1-move. A database installed before the move edit: the three checks of the line that name the kinds are replaced by named ones that know 'moved' (only inside this install).
do $$ declare c record; begin
  if not exists (select 1 from pg_constraint where conname = 'rescale86_line_verdict_v2') then
    for c in select conname from pg_constraint where conrelid = 'cp.rescale86_line'::regclass and contype = 'c' and pg_get_constraintdef(oid) ~ 'verdict' loop
      execute format('alter table cp.rescale86_line drop constraint %I', c.conname);
    end loop;
    alter table cp.rescale86_line add constraint rescale86_line_verdict_v2 check (verdict in ('first', 'grew', 'resized', 'shrank_ok', 'too_small', 'impossible', 'swapped', 'moved'));
    alter table cp.rescale86_line add constraint rescale86_line_accepted_v2 check (accepted = (verdict in ('first', 'grew', 'resized', 'shrank_ok', 'moved')));
    alter table cp.rescale86_line add constraint rescale86_line_level_v2 check (level = case verdict when 'first' then 'info' when 'grew' then 'info' when 'resized' then 'info' when 'shrank_ok' then 'watch' when 'moved' then 'watch' when 'too_small' then 'high' else 'critical' end);
  end if;
end $$
$s0007$;
  execute $s0008$create index if not exists rescale86_line_place on cp.rescale86_line (place, seq desc)
$s0008$;
  execute $s0009$create table if not exists cp.rescale86_install (
  seq bigint primary key, at timestamptz not null default now(), body256 text not null check (body256 ~ '^[0-9a-f]{64}$'),
  prev256 text not null, row256 text not null unique, row512 text not null unique
)
$s0009$;
  execute $s0010$-- 1b. The kinds of change as DATA ([R5] CM-3: the types of controlled changes are determined and documented). The Hub shows these plain words, never a database word.
create table if not exists cp.rescale86_kind (
  verdict  text primary key check (verdict in ('first', 'same', 'grew', 'resized', 'shrank_ok', 'too_small', 'impossible', 'swapped', 'moved')),
  accepted boolean not null,
  level    text not null check (level in ('info', 'watch', 'high', 'critical')),
  sort     int not null unique,
  title    text not null check (length(title) between 3 and 80),
  meaning  text not null check (length(meaning) between 10 and 300),
  todo     text not null check (length(todo) between 10 and 300),
  check (accepted or level in ('high', 'critical'))
)
$s0010$;
  execute $s0011$do $$ declare c record; begin
  if not exists (select 1 from pg_constraint where conname = 'rescale86_kind_verdict_v2') then
    for c in select conname from pg_constraint where conrelid = 'cp.rescale86_kind'::regclass and contype = 'c' and pg_get_constraintdef(oid) ~ 'swapped' loop
      execute format('alter table cp.rescale86_kind drop constraint %I', c.conname);
    end loop;
    alter table cp.rescale86_kind add constraint rescale86_kind_verdict_v2 check (verdict in ('first', 'same', 'grew', 'resized', 'shrank_ok', 'too_small', 'impossible', 'swapped', 'moved'));
  end if;
end $$
$s0011$;
  execute $s0012$insert into cp.rescale86_kind (verdict, accepted, level, sort, title, meaning, todo) values
  ('first',      true,  'info',     10, 'First report',           'This place was seen for the first time and is now the one on record.', 'Nothing to do.'),
  ('same',       true,  'info',     20, 'No change',              'The size is the same as on record.', 'Nothing to do.'),
  ('grew',       true,  'info',     30, 'Made bigger',            'The same place was made bigger. It was accepted by itself.', 'Nothing to do. If the disk grew, the system grows the usable space next.'),
  ('resized',    true,  'info',     40, 'Usable space grown',     'The usable space now matches the bigger disk.', 'Nothing to do.'),
  ('shrank_ok',  true,  'watch',    50, 'Made smaller, with room','The same place was made smaller and still has enough free room.', 'Check that this was planned.'),
  ('too_small',  false, 'high',     60, 'Too small for the data', 'The new size leaves less than a fifth free above what is in use. It was not accepted.', 'Make it bigger again before it fills up.'),
  ('impossible', false, 'critical', 70, 'Size that cannot be',    'The disk of the server looks smaller than before, which the provider never does. It was not accepted.', 'Check on your server that this is really your machine.'),
  ('swapped',    false, 'critical', 80, 'A different machine',    'Another server or another storage answered in this place. It is held apart until it proves it carries your key and all your files.', 'Nothing to do if you moved on purpose: it is accepted by itself once proven. If you did not move, treat it as an intrusion.'),
  ('moved',      true,  'watch',    90, 'Moved to a new machine', 'A new server or a new storage took this place. It proved it carries your key and every file, so it was accepted by itself.', 'Nothing to do. Check that this move was planned.')
on conflict (verdict) do update set accepted = excluded.accepted, level = excluded.level, sort = excluded.sort, title = excluded.title, meaning = excluded.meaning, todo = excluded.todo
$s0012$;
  execute $s0013$-- 1c. Every size line names a kind that exists (FOREIGN KEY): a verdict outside the documented list can never be written.
do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'rescale86_line_kind_fk') then
    alter table cp.rescale86_line add constraint rescale86_line_kind_fk foreign key (verdict) references cp.rescale86_kind (verdict);
  end if;
end $$
$s0013$;
  execute $s0014$-- 2. The pure rule ----------------------------------------------------------------------------------------------------------------------
create or replace function cp.rescale86_rule(p_place text, p_prev jsonb, p_next jsonb) returns text
language sql immutable parallel safe set search_path = pg_catalog as $$
  select case
    when p_prev is null then 'first'
    when p_prev ->> 'identity256' is distinct from p_next ->> 'identity256' then 'swapped'
    when p_place = 'server' and (p_next ->> 'disk_gb')::int < (p_prev ->> 'disk_gb')::int then 'impossible'
    when (p_next ->> 'disk_gb')::int < (p_prev ->> 'disk_gb')::int and (p_next ->> 'disk_gb')::int < ceil(1.2 * (p_next ->> 'used_gb')::int) then 'too_small'
    when p_place = 'server' and ((p_next ->> 'memory_gb')::int < (p_prev ->> 'memory_gb')::int or (p_next ->> 'cores')::int < (p_prev ->> 'cores')::int) then 'shrank_ok'
    when p_place = 'storage' and (p_next ->> 'disk_gb')::int < (p_prev ->> 'disk_gb')::int then 'shrank_ok'
    when (p_next ->> 'disk_gb')::int = (p_prev ->> 'disk_gb')::int
         and (p_place = 'storage' or ((p_next ->> 'memory_gb')::int = (p_prev ->> 'memory_gb')::int and (p_next ->> 'cores')::int = (p_prev ->> 'cores')::int))
      then case when p_place = 'server' and (p_next ->> 'fs_gb') is distinct from (p_prev ->> 'fs_gb') then 'resized' else 'same' end
    else 'grew'
  end
$$
$s0014$;
  execute $s0015$create or replace function cp.rescale86_level(p_verdict text) returns text
language sql immutable parallel safe set search_path = pg_catalog as $$
  select case p_verdict when 'first' then 'info' when 'grew' then 'info' when 'resized' then 'info' when 'shrank_ok' then 'watch' when 'moved' then 'watch' when 'too_small' then 'high' when 'impossible' then 'critical' when 'swapped' then 'critical' else null end
$$
$s0015$;
  execute $s0016$-- 3. The accepted state of a place: the last ACCEPTED line, never a held one --------------------------------------------------------------
create or replace function cp.rescale86_accepted(p_place text) returns jsonb
language sql stable set search_path = pg_catalog, cp as $$
  select jsonb_build_object('identity256', identity256, 'cores', cores, 'memory_gb', memory_gb, 'disk_gb', disk_gb, 'used_gb', used_gb, 'fs_gb', fs_gb, 'seq', seq, 'at', at)
    from cp.rescale86_line where place = p_place and accepted order by seq desc limit 1
$$
$s0016$;
  execute $s0017$-- 3b. THE MOVE (his 26 Dec 2026 03:41 word): a held new server or new storage is accepted by itself ONLY by proof -------------------------------
-- The move record: append-only, chained SHA-256 AND SHA-512, checked by the database when written. Events: opened (a new identity was seen), files (the engine copied and checked
-- stored files to the new storage), proven (the proof held and the new place was accepted). No key, no lock, no secret, no file name: only counts, identities as SHA-256 and fingerprints.
create table if not exists cp.rescale86_move (
  seq           bigint primary key,
  at            timestamptz not null default now(),
  place         text not null check (place in ('server', 'storage')),
  event         text not null check (event in ('opened', 'files', 'proven')),
  from256       text check (from256 is null or from256 ~ '^[0-9a-f]{64}$'),
  to256         text not null check (to256 ~ '^[0-9a-f]{64}$'),
  files_total   int  check (files_total is null or files_total between 0 and 2000000000),
  files_proven  int  check (files_proven is null or files_proven between 0 and 2000000000),
  bytes_proven  bigint check (bytes_proven is null or bytes_proven >= 0),
  root256       text check (root256 is null or root256 ~ '^[0-9a-f]{64}$'),
  proof256      text check (proof256 is null or proof256 ~ '^[0-9a-f]{64}$'),
  proof512      text check (proof512 is null or proof512 ~ '^[0-9a-f]{128}$'),
  prev256       text not null check (prev256 ~ '^[0-9a-f]{64}$'),
  row256        text not null unique check (row256 ~ '^[0-9a-f]{64}$'),
  row512        text not null unique check (row512 ~ '^[0-9a-f]{128}$'),
  check (event <> 'files' or (place = 'storage' and files_total is not null and files_proven is not null and bytes_proven is not null and root256 is not null)),
  check (event <> 'proven' or (proof256 is not null and proof512 is not null)),
  check (event = 'files' or (files_total is null and files_proven is null and bytes_proven is null and root256 is null) or event = 'proven')
)
$s0017$;
  execute $s0018$create index if not exists rescale86_move_to on cp.rescale86_move (place, to256, seq desc)
$s0018$;
  execute $s0019$create or replace function cp.rescale86_move_body(r cp.rescale86_move) returns text
language sql immutable parallel safe set search_path = pg_catalog as $$
  select concat_ws('|', r.seq, r.place, r.event, coalesce(r.from256, '-'), r.to256, coalesce(r.files_total::text, '-'), coalesce(r.files_proven::text, '-'), coalesce(r.bytes_proven::text, '-'),
                   coalesce(r.root256, '-'), coalesce(r.proof256, '-'), coalesce(r.proof512, '-'), r.prev256)
$$
$s0019$;
  execute $s0020$create or replace function cp.rescale86_move_write(p_place text, p_event text, p_from text, p_to text, p_total int, p_proven int, p_bytes bigint, p_root text, p_proof jsonb) returns bigint
language plpgsql set search_path = pg_catalog, cp as $$
declare r cp.rescale86_move; v_text text;
begin
  perform pg_advisory_xact_lock(hashtext('cp.rescale86_move'));
  select coalesce(max(seq), 0) + 1 into r.seq from cp.rescale86_move;
  r.prev256 := coalesce((select row256 from cp.rescale86_move order by seq desc limit 1), repeat('0', 64));
  r.place := p_place; r.event := p_event; r.from256 := p_from; r.to256 := p_to; r.files_total := p_total; r.files_proven := p_proven; r.bytes_proven := p_bytes; r.root256 := p_root; r.at := now();
  if p_proof is not null then v_text := p_proof::text; r.proof256 := encode(sha256(convert_to(v_text, 'UTF8')), 'hex'); r.proof512 := encode(sha512(convert_to(v_text, 'UTF8')), 'hex'); end if;
  r.row256 := encode(sha256(convert_to(cp.rescale86_move_body(r), 'UTF8')), 'hex');
  r.row512 := encode(sha512(convert_to(cp.rescale86_move_body(r), 'UTF8')), 'hex');
  insert into cp.rescale86_move values (r.*);
  return r.seq;
end
$$
$s0020$;
  execute $s0021$create or replace function cp.rescale86_move_verify() returns jsonb
language plpgsql stable set search_path = pg_catalog, cp as $$
declare r cp.rescale86_move; v_prev text := repeat('0', 64); v_n bigint := 0;
begin
  for r in select * from cp.rescale86_move order by seq loop
    v_n := v_n + 1;
    if r.seq <> v_n or r.prev256 <> v_prev then return jsonb_build_object('ok', false, 'broken_at', r.seq, 'why', 'order'); end if;
    if r.row256 <> encode(sha256(convert_to(cp.rescale86_move_body(r), 'UTF8')), 'hex') then return jsonb_build_object('ok', false, 'broken_at', r.seq, 'why', 'sha256'); end if;
    if r.row512 <> encode(sha512(convert_to(cp.rescale86_move_body(r), 'UTF8')), 'hex') then return jsonb_build_object('ok', false, 'broken_at', r.seq, 'why', 'sha512'); end if;
    v_prev := r.row256;
  end loop;
  return jsonb_build_object('ok', true, 'lines', v_n);
end
$$
$s0021$;
  execute $s0022$-- The open move of a new identity: the last 'opened' line for it with no 'proven' after it.
create or replace function cp.rescale86_move_open(p_place text, p_to text) returns cp.rescale86_move
language sql stable set search_path = pg_catalog, cp as $$
  select o.* from cp.rescale86_move o
   where o.place = p_place and o.to256 = p_to and o.event = 'opened'
     and not exists (select 1 from cp.rescale86_move x where x.place = p_place and x.to256 = p_to and x.event = 'proven' and x.seq > o.seq)
   order by o.seq desc limit 1
$$
$s0022$;
  execute $s0023$-- The facts of a proof, read ONLY from the E281 key copy record (append-only, chained) and, for storage, from the move record and the database's own count of stored files.
-- [R7] [R8] [R9]. Nothing here is supplied by the caller; the engine can only make the facts true by really doing the work.
create or replace function cp.rescale86_move_facts(p_place text, p_since timestamptz, p_to text) returns jsonb
language plpgsql stable set search_path = pg_catalog, cp, public as $$
declare v jsonb := '{}'::jsonb; e record; c record; k_before text; k_after text; f record; v_total int := 0;
begin
  if to_regclass('public.attach_vault_ledger281') is null then return jsonb_build_object('key_copy', false); end if;
  v := v || jsonb_build_object('key_copy', true);
  execute $q$select detail ->> 'key_id' from public.attach_vault_ledger281 where kind = 'copy.proven' and at < $1 order by seq desc limit 1$q$ into k_before using p_since;
  if p_place = 'server' then
    -- a machine enrolled AFTER the new server was seen, never retired or refused since, whose hold has passed, and whose daily check found the SAME key, the box and the lock
    execute $q$select l.machine_fp, l.at, coalesce((l.detail ->> 'hold_minutes')::int, 0) as hold from public.attach_vault_ledger281 l
                where l.kind = 'machine.enroll' and l.at >= $1
                  and not exists (select 1 from public.attach_vault_ledger281 x where x.machine_fp = l.machine_fp and x.kind in ('machine.retire', 'machine.refused') and x.seq > l.seq)
                order by l.seq desc limit 1$q$ into e using p_since;
    v := v || jsonb_build_object('enrolled_after', e.machine_fp is not null);
    if e.machine_fp is not null then
      v := v || jsonb_build_object('hold_passed', now() >= e.at + make_interval(mins => e.hold));
      execute $q$select l.version, l.at from public.attach_vault_ledger281 l
                  where l.kind = 'check.daily' and l.machine_fp = $1 and l.at >= $2
                    and (l.detail ->> 'key_same')::boolean and (l.detail ->> 'box_same')::boolean and coalesce((l.detail ->> 'lock_present')::boolean, false)
                  order by l.seq desc limit 1$q$ into c using e.machine_fp, e.at + make_interval(mins => e.hold);
      v := v || jsonb_build_object('check_ok', c.version is not null, 'version', c.version);
      if c.version is not null then
        execute $q$select detail ->> 'key_id' from public.attach_vault_ledger281 where kind = 'copy.proven' and version = $1 order by seq desc limit 1$q$ into k_after using c.version;
      end if;
      -- a copy proven on the new server after its hold also proves it (a server that had to make the copy again)
      if c.version is null then
        execute $q$select l.version, l.detail ->> 'key_id' as key_id from public.attach_vault_ledger281 l
                    where l.kind = 'copy.proven' and l.machine_fp = $1 and l.at >= $2 order by l.seq desc limit 1$q$ into f using e.machine_fp, e.at + make_interval(mins => e.hold);
        if f.version is not null then v := v || jsonb_build_object('check_ok', true, 'version', f.version); k_after := f.key_id; end if;
      end if;
    end if;
  else
    -- a NEW copy written to the new storage, read back and proven after the new storage was seen
    execute $q$select l.version, l.detail ->> 'key_id' as key_id from public.attach_vault_ledger281 l where l.kind = 'copy.proven' and l.at >= $1 order by l.seq desc limit 1$q$ into f using p_since;
    v := v || jsonb_build_object('copy_proven_after', f.version is not null, 'version', f.version);
    k_after := f.key_id;
    -- every stored file copied and checked by the engine: the database counts the files itself, the engine only reports how many it proved
    if to_regclass('public.org_attachment_blobs') is not null then execute 'select count(*)::int from public.org_attachment_blobs' into v_total; end if;
    select m.files_proven, m.files_total, m.root256 into c from cp.rescale86_move m
     where m.place = 'storage' and m.to256 = p_to and m.event = 'files' and m.at >= p_since order by m.seq desc limit 1;
    v := v || jsonb_build_object('files_total', v_total, 'files_proven', coalesce(c.files_proven, 0), 'files_root', c.root256);
  end if;
  v := v || jsonb_build_object('key_before', k_before is not null, 'key_continuous', case when k_before is null then null when k_after is null then null else k_before = k_after end);
  return v;
end
$$
$s0023$;
  execute $s0024$-- The pure rule of a move (IMMUTABLE, proven over a grid in the selftest): 'proven' or the plain reason it waits.
create or replace function cp.rescale86_move_rule(p_place text, f jsonb) returns text
language sql immutable parallel safe set search_path = pg_catalog as $$
  select case
    when not coalesce((f ->> 'key_copy')::boolean, false) then 'waiting_for_key_copy'
    when (f ->> 'key_continuous') = 'false' then 'key_not_the_same'
    when p_place = 'server' and not coalesce((f ->> 'enrolled_after')::boolean, false) then 'waiting_for_machine'
    when p_place = 'server' and not coalesce((f ->> 'hold_passed')::boolean, false) then 'waiting_for_hold'
    when p_place = 'server' and not coalesce((f ->> 'check_ok')::boolean, false) then 'waiting_for_check'
    when p_place = 'storage' and not coalesce((f ->> 'copy_proven_after')::boolean, false) then 'waiting_for_copy'
    when p_place = 'storage' and coalesce((f ->> 'files_proven')::int, 0) < coalesce((f ->> 'files_total')::int, 0) then 'waiting_for_files'
    when (f ->> 'key_before') = 'true' and (f ->> 'key_continuous') is null then 'waiting_for_check'
    else 'proven'
  end
$$
$s0024$;
  execute $s0025$-- The plain words of a waiting move (the Hub shows these; no backend word).
create or replace function cp.rescale86_move_words(p_reason text) returns text
language sql immutable parallel safe set search_path = pg_catalog as $$
  select case p_reason
    when 'proven' then 'The new machine proved itself and was accepted.'
    when 'waiting_for_key_copy' then 'Waiting for the key copy to be set up.'
    when 'key_not_the_same' then 'The new machine does not carry your key. It stays held.'
    when 'waiting_for_machine' then 'Waiting for the new server to join.'
    when 'waiting_for_hold' then 'The new server joined. It waits its safety time.'
    when 'waiting_for_check' then 'Waiting for the new server to show it carries your key.'
    when 'waiting_for_copy' then 'Waiting for a copy to be written and read back on the new storage.'
    when 'waiting_for_files' then 'Copying your files to the new storage and checking each one.'
    else 'Waiting.' end
$$
$s0025$;
  execute $s0026$-- One step of a move, run by the report door every time a new identity reports: open it once, then accept by proof.
create or replace function cp.rescale86_move_step(p_place text, p_from text, p_to text) returns jsonb
language plpgsql set search_path = pg_catalog, cp as $$
declare o cp.rescale86_move; f jsonb; v_reason text;
begin
  o := cp.rescale86_move_open(p_place, p_to);
  if o.seq is null then
    perform cp.rescale86_move_write(p_place, 'opened', p_from, p_to, null, null, null, null, null);
    o := cp.rescale86_move_open(p_place, p_to);
  end if;
  f := cp.rescale86_move_facts(p_place, o.at, p_to);
  v_reason := cp.rescale86_move_rule(p_place, f);
  if v_reason = 'proven' then
    perform cp.rescale86_move_write(p_place, 'proven', p_from, p_to, null, null, null, null, f || jsonb_build_object('opened_seq', o.seq, 'from256', p_from, 'to256', p_to));
  end if;
  return jsonb_build_object('proven', v_reason = 'proven', 'reason', v_reason, 'opened_at', o.at);
end
$$
$s0026$;
  execute $s0027$-- The engine's second door (service_role): how many stored files it copied to the NEW storage and checked by their hashes, with one root fingerprint of the checked list.
create or replace function cp.rescale86_files_report(p_to256 text, p_proven int, p_bytes bigint, p_root256 text) returns jsonb
language plpgsql security definer set search_path = pg_catalog, cp, public as $$
declare o cp.rescale86_move; v_total int := 0; v_last record;
begin
  if p_to256 is null or p_to256 !~ '^[0-9a-f]{64}$' then return jsonb_build_object('ok', false, 'refused', 'identity_not_a_sha256'); end if;
  if p_root256 is null or p_root256 !~ '^[0-9a-f]{64}$' then return jsonb_build_object('ok', false, 'refused', 'root_not_a_sha256'); end if;
  if p_proven is null or p_proven < 0 or p_bytes is null or p_bytes < 0 then return jsonb_build_object('ok', false, 'refused', 'count_out_of_range'); end if;
  o := cp.rescale86_move_open('storage', p_to256);
  if o.seq is null then return jsonb_build_object('ok', false, 'refused', 'no_open_move'); end if;
  if to_regclass('public.org_attachment_blobs') is not null then execute 'select count(*)::int from public.org_attachment_blobs' into v_total; end if;
  if p_proven > v_total then return jsonb_build_object('ok', false, 'refused', 'more_files_than_exist'); end if;
  select files_proven, root256 into v_last from cp.rescale86_move where place = 'storage' and to256 = p_to256 and event = 'files' and seq > o.seq order by seq desc limit 1;
  if v_last.root256 = p_root256 and v_last.files_proven = p_proven then return jsonb_build_object('ok', true, 'written', false, 'files_total', v_total, 'files_proven', p_proven); end if;
  perform cp.rescale86_move_write('storage', 'files', null, p_to256, v_total, p_proven, p_bytes, p_root256, null);
  return jsonb_build_object('ok', true, 'written', true, 'files_total', v_total, 'files_proven', p_proven);
end
$$
$s0027$;
  execute $s0028$-- 4. The one door of the engine (service_role): a size report -----------------------------------------------------------------------------
create or replace function cp.rescale86_report(p_place text, p_identity256 text, p_cores int, p_memory_gb int, p_disk_gb int, p_used_gb int, p_fs_gb int default null) returns jsonb
language plpgsql security definer set search_path = pg_catalog, cp as $$
declare
  v_prev jsonb; v_next jsonb; v_verdict text; v_last record; v_seq bigint; v_prev256 text; v_body text; v_256 text; v_512 text; v_move jsonb;
begin
  if p_place not in ('server', 'storage') then return jsonb_build_object('ok', false, 'refused', 'place_unknown'); end if;
  if p_identity256 is null or p_identity256 !~ '^[0-9a-f]{64}$' then return jsonb_build_object('ok', false, 'refused', 'identity_not_a_sha256'); end if;
  if p_used_gb is null or p_used_gb < 0 or p_used_gb > 1048576 or p_disk_gb is null or p_disk_gb < 1 or p_disk_gb > 1048576 then return jsonb_build_object('ok', false, 'refused', 'size_out_of_range'); end if;
  if p_place = 'server' and (p_cores is null or p_cores not between 1 and 1024 or p_memory_gb is null or p_memory_gb not between 1 and 65536) then return jsonb_build_object('ok', false, 'refused', 'server_needs_cores_and_memory'); end if;
  if p_place = 'storage' and (p_cores is not null or p_memory_gb is not null or p_fs_gb is not null) then return jsonb_build_object('ok', false, 'refused', 'storage_has_no_cores'); end if;
  if p_fs_gb is not null and (p_fs_gb < 1 or p_fs_gb > p_disk_gb) then return jsonb_build_object('ok', false, 'refused', 'usable_space_out_of_range'); end if;
  perform pg_advisory_xact_lock(hashtext('cp.rescale86_line'));
  v_prev := cp.rescale86_accepted(p_place);
  v_next := jsonb_build_object('identity256', p_identity256, 'cores', p_cores, 'memory_gb', p_memory_gb, 'disk_gb', p_disk_gb, 'used_gb', p_used_gb, 'fs_gb', p_fs_gb);
  v_verdict := cp.rescale86_rule(p_place, v_prev, v_next);
  -- his 03:41 word: a new machine is accepted by itself once it PROVES the same key (and every file); until then it stays held as before
  if v_verdict = 'swapped' then
    v_move := cp.rescale86_move_step(p_place, v_prev ->> 'identity256', p_identity256);
    if (v_move ->> 'proven')::boolean then v_verdict := 'moved'; end if;
  end if;
  if v_verdict = 'same' then
    return jsonb_build_object('ok', true, 'verdict', 'same', 'accepted', true, 'written', false);
  end if;
  -- the same held report again does not grow the record (a swap or a too small size is told once until something changes)
  select * into v_last from cp.rescale86_line where place = p_place order by seq desc limit 1;
  if found and not v_last.accepted and v_last.verdict = v_verdict and v_last.identity256 = p_identity256 and v_last.disk_gb = p_disk_gb
     and v_last.cores is not distinct from p_cores and v_last.memory_gb is not distinct from p_memory_gb then
    return jsonb_build_object('ok', true, 'verdict', v_verdict, 'accepted', false, 'written', false, 'held_since', v_last.at, 'move', v_move ->> 'reason');
  end if;
  select coalesce(max(seq), 0) + 1, coalesce((select row256 from cp.rescale86_line order by seq desc limit 1), repeat('0', 64)) into v_seq, v_prev256 from cp.rescale86_line;
  v_body := concat_ws('|', v_seq, p_place, p_identity256, coalesce(p_cores::text, '-'), coalesce(p_memory_gb::text, '-'), p_disk_gb, p_used_gb, coalesce(p_fs_gb::text, '-'), v_verdict, v_prev256);
  v_256 := encode(sha256(convert_to(v_body, 'UTF8')), 'hex');
  v_512 := encode(sha512(convert_to(v_body, 'UTF8')), 'hex');
  insert into cp.rescale86_line (seq, place, identity256, cores, memory_gb, disk_gb, used_gb, fs_gb, verdict, accepted, level, prev256, row256, row512)
  values (v_seq, p_place, p_identity256, p_cores, p_memory_gb, p_disk_gb, p_used_gb, p_fs_gb, v_verdict, v_verdict in ('first', 'grew', 'resized', 'shrank_ok', 'moved'), cp.rescale86_level(v_verdict), v_prev256, v_256, v_512);
  return jsonb_build_object('ok', true, 'verdict', v_verdict, 'accepted', v_verdict in ('first', 'grew', 'resized', 'shrank_ok', 'moved'), 'written', true, 'seq', v_seq, 'level', cp.rescale86_level(v_verdict), 'move', v_move ->> 'reason');
end
$$
$s0028$;
  execute $s0029$-- 5. The chain check: every line again from the first ----------------------------------------------------------------------------------
create or replace function cp.rescale86_verify() returns jsonb
language plpgsql stable set search_path = pg_catalog, cp as $$
declare r record; v_prev text := repeat('0', 64); v_n bigint := 0; v_body text;
begin
  for r in select * from cp.rescale86_line order by seq loop
    v_n := v_n + 1;
    if r.seq <> v_n or r.prev256 <> v_prev then return jsonb_build_object('ok', false, 'broken_at', r.seq, 'why', 'order'); end if;
    v_body := concat_ws('|', r.seq, r.place, r.identity256, coalesce(r.cores::text, '-'), coalesce(r.memory_gb::text, '-'), r.disk_gb, r.used_gb, coalesce(r.fs_gb::text, '-'), r.verdict, r.prev256);
    if r.row256 <> encode(sha256(convert_to(v_body, 'UTF8')), 'hex') then return jsonb_build_object('ok', false, 'broken_at', r.seq, 'why', 'sha256'); end if;
    if r.row512 <> encode(sha512(convert_to(v_body, 'UTF8')), 'hex') then return jsonb_build_object('ok', false, 'broken_at', r.seq, 'why', 'sha512'); end if;
    v_prev := r.row256;
  end loop;
  return jsonb_build_object('ok', true, 'lines', v_n);
end
$$
$s0029$;
  execute $s0030$-- 6. The Hub door (cp_lookup): what the founder sees, counts and states only, hashed as one text ------------------------------------------
create or replace function cp.rescale86_state() returns jsonb
language plpgsql stable security definer set search_path = pg_catalog, cp set statement_timeout = '5s' as $$
declare v_body jsonb; v_text text; v_places jsonb := '[]'::jsonb; p text; v_acc jsonb; v_last record;
begin
  foreach p in array array['server', 'storage'] loop
    v_acc := cp.rescale86_accepted(p);
    select verdict, accepted, level, at into v_last from cp.rescale86_line where place = p order by seq desc limit 1;
    v_places := v_places || jsonb_build_array(jsonb_build_object(
      'place', p,
      'reported', v_acc is not null or v_last.verdict is not null,
      'accepted_size', case when v_acc is null then null else v_acc - 'identity256' - 'seq' end,
      'last_verdict', v_last.verdict, 'last_accepted', v_last.accepted, 'last_level', v_last.level, 'last_at', v_last.at,
      'last_title', (select title from cp.rescale86_kind k where k.verdict = v_last.verdict), 'last_meaning', (select meaning from cp.rescale86_kind k where k.verdict = v_last.verdict), 'last_todo', (select todo from cp.rescale86_kind k where k.verdict = v_last.verdict),
      'resize_pending', coalesce(p = 'server' and (v_acc ->> 'fs_gb') is not null and (v_acc ->> 'fs_gb')::int < 0.9 * (v_acc ->> 'disk_gb')::int, false),
      'filling', coalesce((v_acc ->> 'disk_gb')::int < ceil(1.2 * (v_acc ->> 'used_gb')::int), false),
      'free_percent', case when v_acc is null then null else greatest(0, round(100 - 100.0 * (v_acc ->> 'used_gb')::int / (v_acc ->> 'disk_gb')::int)) end,
      'held', coalesce(not v_last.accepted, false),
      'rescales_accepted', (select count(*) from cp.rescale86_line where place = p and verdict = 'grew'),
      'held_total', (select count(*) from cp.rescale86_line where place = p and not accepted),
      'moves_accepted', (select count(*) from cp.rescale86_line where place = p and verdict = 'moved'),
      'move', (select case when o.seq is null then null else jsonb_build_object(
                 'waiting', cp.rescale86_move_words(cp.rescale86_move_rule(p, cp.rescale86_move_facts(p, o.at, o.to256))),
                 'since', o.at,
                 'files_total', (select files_total from cp.rescale86_move m where m.place = p and m.to256 = o.to256 and m.event = 'files' and m.seq > o.seq order by m.seq desc limit 1),
                 'files_proven', (select files_proven from cp.rescale86_move m where m.place = p and m.to256 = o.to256 and m.event = 'files' and m.seq > o.seq order by m.seq desc limit 1)) end
                 from (select * from cp.rescale86_move o2 where o2.place = p and o2.event = 'opened'
                         and not exists (select 1 from cp.rescale86_move x where x.place = p and x.to256 = o2.to256 and x.event = 'proven' and x.seq > o2.seq)
                       order by o2.seq desc limit 1) o right join (select 1) one on true)));
  end loop;
  v_body := jsonb_build_object('schema', 'ad86.v2', 'as_of', now(), 'places', v_places, 'record', cp.rescale86_verify(), 'moves', cp.rescale86_move_verify());
  v_text := v_body::text;
  return jsonb_build_object('text', v_text, 'sha256', encode(sha256(convert_to(v_text, 'UTF8')), 'hex'), 'sha512', encode(sha512(convert_to(v_text, 'UTF8')), 'hex'));
end
$$
$s0030$;
  execute $s0031$-- 6b. AS OF a past time: what was accepted for each place then, rebuilt from the APPEND-ONLY record (nothing is guessed: before the first line the answer says not reported).
create or replace function cp.rescale86_as_of(p_at timestamptz) returns jsonb
language sql stable security definer set search_path = pg_catalog, cp as $$
  select jsonb_build_object('schema', 'ad86.as_of.v1', 'as_of', p_at, 'places', jsonb_agg(x order by x ->> 'place'))
    from (select jsonb_build_object('place', pl,
                   'reported', exists (select 1 from cp.rescale86_line l where l.place = pl and l.at <= p_at),
                   'accepted_size', (select jsonb_build_object('cores', cores, 'memory_gb', memory_gb, 'disk_gb', disk_gb, 'used_gb', used_gb, 'fs_gb', fs_gb, 'at', at)
                                       from cp.rescale86_line l where l.place = pl and l.accepted and l.at <= p_at order by seq desc limit 1),
                   'held_then', coalesce((select not accepted from cp.rescale86_line l where l.place = pl and l.at <= p_at order by seq desc limit 1), false)) x
            from unnest(array['server', 'storage']) pl) q
$$
$s0031$;
  execute $s0032$-- 6c. Self-audit: one answer that says whether this file still stands as written (record, walls, rights, kinds, guard).
create or replace function cp.rescale86_audit() returns jsonb
language plpgsql stable set search_path = pg_catalog, cp as $$
begin
  -- plpgsql: the drift census is made further down this file, the body is checked when it runs.
  return jsonb_build_object('ok', not exists (select 1 from cp.rescale86_drift()), 'drift', coalesce((select jsonb_agg(what) from cp.rescale86_drift()), '[]'::jsonb),
                            'record', cp.rescale86_verify(), 'moves', cp.rescale86_move_verify(), 'kinds', (select count(*) from cp.rescale86_kind),
                            'guard', (select count(*) from pg_event_trigger where evtname in ('rescale86_ddl', 'rescale86_ddl_drop') and evtenabled = 'A'));
end
$$
$s0032$;
  execute $s0033$-- 7. Walls: the record only grows; a written line is never changed or removed, also in replica mode ---------------------------------------
create or replace function cp.rescale86_wall() returns trigger language plpgsql set search_path = pg_catalog as $$
begin
  raise exception 'AD86: the size record only grows; % on % is refused', tg_op, tg_table_name using errcode = 'P0A87';
end
$$
$s0033$;
  execute $s0034$create or replace function cp.rescale86_insert_wall() returns trigger language plpgsql set search_path = pg_catalog, cp as $$
declare v_expected bigint; v_prev text;
begin
  select coalesce(max(seq), 0) + 1, coalesce((select row256 from cp.rescale86_line order by seq desc limit 1), repeat('0', 64)) into v_expected, v_prev from cp.rescale86_line;
  if new.seq <> v_expected or new.prev256 <> v_prev then raise exception 'AD86: a size line must follow the last line (seq %, expected %)', new.seq, v_expected using errcode = 'P0A87'; end if;
  if new.row256 <> encode(sha256(convert_to(concat_ws('|', new.seq, new.place, new.identity256, coalesce(new.cores::text, '-'), coalesce(new.memory_gb::text, '-'), new.disk_gb, new.used_gb, coalesce(new.fs_gb::text, '-'), new.verdict, new.prev256), 'UTF8')), 'hex')
     or new.row512 <> encode(sha512(convert_to(concat_ws('|', new.seq, new.place, new.identity256, coalesce(new.cores::text, '-'), coalesce(new.memory_gb::text, '-'), new.disk_gb, new.used_gb, coalesce(new.fs_gb::text, '-'), new.verdict, new.prev256), 'UTF8')), 'hex') then
    raise exception 'AD86: the fingerprints of a size line do not match its words' using errcode = 'P0A87';
  end if;
  return new;
end
$$
$s0034$;
  execute $s0035$create or replace function cp.rescale86_move_wall() returns trigger language plpgsql set search_path = pg_catalog, cp as $$
declare v_expected bigint; v_prev text;
begin
  select coalesce(max(seq), 0) + 1, coalesce((select row256 from cp.rescale86_move order by seq desc limit 1), repeat('0', 64)) into v_expected, v_prev from cp.rescale86_move;
  if new.seq <> v_expected or new.prev256 <> v_prev then raise exception 'AD86: a move line must follow the last line (seq %, expected %)', new.seq, v_expected using errcode = 'P0A87'; end if;
  if new.row256 <> encode(sha256(convert_to(cp.rescale86_move_body(new), 'UTF8')), 'hex') or new.row512 <> encode(sha512(convert_to(cp.rescale86_move_body(new), 'UTF8')), 'hex') then
    raise exception 'AD86: the fingerprints of a move line do not match its words' using errcode = 'P0A87';
  end if;
  if new.event in ('files', 'proven') and (cp.rescale86_move_open(new.place, new.to256)).seq is null then
    raise exception 'AD86: no open move for this machine' using errcode = 'P0A87';
  end if;
  -- a proven line is written only when the rule says proven from the E281 record right now (never by hand)
  if new.event = 'proven' and cp.rescale86_move_rule(new.place, cp.rescale86_move_facts(new.place, (cp.rescale86_move_open(new.place, new.to256)).at, new.to256)) <> 'proven' then
    raise exception 'AD86: a move is accepted only by proof' using errcode = 'P0A87';
  end if;
  return new;
end
$$
$s0035$;
  execute $s0036$create or replace function cp.rescale86_kind_wall() returns trigger language plpgsql set search_path = pg_catalog as $$
begin
  if current_setting('anexo.ad86_install', true) = 'on' then return coalesce(new, old); end if;
  raise exception 'AD86: the kinds of change are written only by the install; % is refused', tg_op using errcode = 'P0A87';
end
$$
$s0036$;
  execute $s0037$do $$ begin
  if not exists (select 1 from pg_trigger where tgname = 'rescale86_line_nochange') then
    create trigger rescale86_line_nochange before update or delete on cp.rescale86_line for each row execute function cp.rescale86_wall(); end if;
  if not exists (select 1 from pg_trigger where tgname = 'rescale86_line_notruncate') then
    create trigger rescale86_line_notruncate before truncate on cp.rescale86_line for each statement execute function cp.rescale86_wall(); end if;
  if not exists (select 1 from pg_trigger where tgname = 'rescale86_line_chain') then
    create trigger rescale86_line_chain before insert on cp.rescale86_line for each row execute function cp.rescale86_insert_wall(); end if;
  if not exists (select 1 from pg_trigger where tgname = 'rescale86_install_nochange') then
    create trigger rescale86_install_nochange before update or delete on cp.rescale86_install for each row execute function cp.rescale86_wall(); end if;
  if not exists (select 1 from pg_trigger where tgname = 'rescale86_install_notruncate') then
    create trigger rescale86_install_notruncate before truncate on cp.rescale86_install for each statement execute function cp.rescale86_wall(); end if;
  if not exists (select 1 from pg_trigger where tgname = 'rescale86_kind_install_only') then
    create trigger rescale86_kind_install_only before insert or update or delete on cp.rescale86_kind for each row execute function cp.rescale86_kind_wall(); end if;
  if not exists (select 1 from pg_trigger where tgname = 'rescale86_move_nochange') then
    create trigger rescale86_move_nochange before update or delete on cp.rescale86_move for each row execute function cp.rescale86_wall(); end if;
  if not exists (select 1 from pg_trigger where tgname = 'rescale86_move_notruncate') then
    create trigger rescale86_move_notruncate before truncate on cp.rescale86_move for each statement execute function cp.rescale86_wall(); end if;
  if not exists (select 1 from pg_trigger where tgname = 'rescale86_move_chain') then
    create trigger rescale86_move_chain before insert on cp.rescale86_move for each row execute function cp.rescale86_move_wall(); end if;
  if not exists (select 1 from pg_trigger where tgname = 'rescale86_kind_notruncate') then
    create trigger rescale86_kind_notruncate before truncate on cp.rescale86_kind for each statement execute function cp.rescale86_wall(); end if;
end $$
$s0037$;
  execute $s0038$alter table cp.rescale86_kind enable always trigger rescale86_kind_install_only
$s0038$;
  execute $s0039$alter table cp.rescale86_kind enable always trigger rescale86_kind_notruncate
$s0039$;
  execute $s0040$alter table cp.rescale86_line enable always trigger rescale86_line_nochange
$s0040$;
  execute $s0041$alter table cp.rescale86_line enable always trigger rescale86_line_notruncate
$s0041$;
  execute $s0042$alter table cp.rescale86_line enable always trigger rescale86_line_chain
$s0042$;
  execute $s0043$alter table cp.rescale86_install enable always trigger rescale86_install_nochange
$s0043$;
  execute $s0044$alter table cp.rescale86_install enable always trigger rescale86_install_notruncate
$s0044$;
  execute $s0045$alter table cp.rescale86_move enable always trigger rescale86_move_nochange
$s0045$;
  execute $s0046$alter table cp.rescale86_move enable always trigger rescale86_move_notruncate
$s0046$;
  execute $s0047$alter table cp.rescale86_move enable always trigger rescale86_move_chain
$s0047$;
  execute $s0048$-- 8. Row level security forced, a RESTRICTIVE deny for every client role ------------------------------------------------------------------
do $$ declare t text; begin
  foreach t in array array['rescale86_line', 'rescale86_install', 'rescale86_kind', 'rescale86_move'] loop
    perform pg_temp.ad86_ddl(format('alter table cp.%I enable row level security', t));
    perform pg_temp.ad86_ddl(format('alter table cp.%I force row level security', t));
    if not exists (select 1 from pg_policies where schemaname = 'cp' and tablename = t and policyname = t || '_deny_clients') then
      perform pg_temp.ad86_ddl(format('create policy %I on cp.%I as restrictive for all to public using (false) with check (false)', t || '_deny_clients', t));
    end if;
  end loop;
end $$
$s0048$;
  execute $s0049$-- 9. Drift census: anything not as written here is named -------------------------------------------------------------------------------
create or replace function cp.rescale86_drift() returns table (what text) language sql stable set search_path = pg_catalog, cp as $$
  select 'record broken' where not (cp.rescale86_verify() ->> 'ok')::boolean
  union all select 'move record broken' where not (cp.rescale86_move_verify() ->> 'ok')::boolean
  union all select 'a move was accepted without its proven line' from cp.rescale86_line l where l.verdict = 'moved' and not exists (select 1 from cp.rescale86_move m where m.place = l.place and m.to256 = l.identity256 and m.event = 'proven' and m.at <= l.at)
  union all select 'the engine cannot report copied files' where exists (select 1 from pg_roles where rolname = 'service_role') and not has_function_privilege('service_role', 'cp.rescale86_files_report(text,integer,bigint,text)', 'EXECUTE')
  union all select 'the Hub can report copied files' where exists (select 1 from pg_roles where rolname = 'cp_lookup') and has_function_privilege('cp_lookup', 'cp.rescale86_files_report(text,integer,bigint,text)', 'EXECUTE')
  union all select 'wall ' || t || ' is not ENABLE ALWAYS' from unnest(array['rescale86_line_nochange', 'rescale86_line_notruncate', 'rescale86_line_chain', 'rescale86_install_nochange', 'rescale86_install_notruncate', 'rescale86_kind_install_only', 'rescale86_kind_notruncate', 'rescale86_move_nochange', 'rescale86_move_notruncate', 'rescale86_move_chain']) t
    where not exists (select 1 from pg_trigger where tgname = t and tgenabled = 'A')
  union all select 'row level security not forced on ' || c.relname from pg_class c where c.relnamespace = 'cp'::regnamespace and c.relname in ('rescale86_line', 'rescale86_install', 'rescale86_kind', 'rescale86_move') and not (c.relrowsecurity and c.relforcerowsecurity)
  union all select 'a client role can read or change ' || t from unnest(array['rescale86_line', 'rescale86_install', 'rescale86_kind', 'rescale86_move']) t cross join unnest(array['anon', 'authenticated', 'cp_lookup', 'service_role']) r
    where exists (select 1 from pg_roles where rolname = r) and (has_table_privilege(r, 'cp.' || t, 'SELECT') or has_table_privilege(r, 'cp.' || t, 'INSERT') or has_table_privilege(r, 'cp.' || t, 'UPDATE') or has_table_privilege(r, 'cp.' || t, 'DELETE'))
  union all select 'the Hub can report a size' where exists (select 1 from pg_roles where rolname = 'cp_lookup') and has_function_privilege('cp_lookup', 'cp.rescale86_report(text,text,integer,integer,integer,integer,integer)', 'EXECUTE')
  union all select 'the engine cannot report a size' where exists (select 1 from pg_roles where rolname = 'service_role') and not has_function_privilege('service_role', 'cp.rescale86_report(text,text,integer,integer,integer,integer,integer)', 'EXECUTE')
  union all select 'the Hub cannot read the sizes' where exists (select 1 from pg_roles where rolname = 'cp_lookup') and not has_function_privilege('cp_lookup', 'cp.rescale86_state()', 'EXECUTE')
  union all select 'a client role can run a rescale86 door it should not' from unnest(array['anon', 'authenticated']) r
    where exists (select 1 from pg_roles where rolname = r) and (has_function_privilege(r, 'cp.rescale86_report(text,text,integer,integer,integer,integer,integer)', 'EXECUTE') or has_function_privilege(r, 'cp.rescale86_state()', 'EXECUTE'))
  union all select 'the kinds of change and the rule disagree on ' || k.verdict from cp.rescale86_kind k where k.verdict <> 'same' and (k.level is distinct from cp.rescale86_level(k.verdict) or k.accepted is distinct from (k.verdict in ('first', 'grew', 'resized', 'shrank_ok', 'moved')))
  union all select 'the kinds of change are not the nine' where (select count(*) from cp.rescale86_kind) <> 9
  union all select 'a backend word in the plain words of ' || k.verdict from cp.rescale86_kind k where (k.title || ' ' || k.meaning || ' ' || k.todo) ~* '(hetzner|supabase|storage box|sha-?256|sha-?512|ledger|engine|rfc|postgres|sql)'
  union all select 'search_path not pinned on ' || p.proname from pg_proc p where p.pronamespace = 'cp'::regnamespace and p.proname like 'rescale86\_%' and not exists (select 1 from unnest(coalesce(p.proconfig, '{}')) c where c like 'search_path=%')
$$
$s0049$;
  execute $s0050$-- 10. The DDL guard: these objects change only inside this install ---------------------------------------------------------------------
create or replace function cp.rescale86_guard() returns event_trigger language plpgsql set search_path = pg_catalog as $f$
declare r record;
begin
  if current_setting('anexo.ad86_install', true) = 'on' then return; end if;
  if tg_event = 'sql_drop' then
    for r in select * from pg_event_trigger_dropped_objects() loop
      if coalesce(r.object_identity, '') ~ '(^|\s)cp\.rescale86_' then raise exception 'AD86 guard: % may be dropped only by the AD86 install (refused)', r.object_identity using errcode = 'P0A87'; end if;
    end loop;
    return;
  end if;
  for r in select * from pg_event_trigger_ddl_commands() loop
    if coalesce(r.object_identity, '') ~ '(^|\s)cp\.rescale86_' then raise exception 'AD86 guard: % may be changed only by the AD86 install (refused)', r.object_identity using errcode = 'P0A87'; end if;
  end loop;
  if exists (select 1 from cp.rescale86_drift() where what like 'a client role%' or what like 'the Hub can report%') then
    raise exception 'AD86 guard: no client role gets a right on the size record (refused)' using errcode = 'P0A87';
  end if;
end
$f$
$s0050$;
  execute $s0051$do $g$ begin
  if not exists (select 1 from pg_event_trigger where evtname = 'rescale86_ddl') then
    begin
      create event trigger rescale86_ddl on ddl_command_end when tag in ('ALTER TABLE', 'CREATE TRIGGER', 'ALTER TRIGGER', 'GRANT', 'CREATE FUNCTION', 'ALTER FUNCTION', 'CREATE POLICY', 'ALTER POLICY') execute function cp.rescale86_guard();
    exception when insufficient_privilege then raise notice 'AD86: event triggers are not allowed for this role; walls and forced RLS still stand';
    end;
  end if;
  if not exists (select 1 from pg_event_trigger where evtname = 'rescale86_ddl_drop') then
    begin
      create event trigger rescale86_ddl_drop on sql_drop execute function cp.rescale86_guard();
    exception when insufficient_privilege then raise notice 'AD86: event triggers are not allowed for this role (drop guard)';
    end;
  end if;
  if exists (select 1 from pg_event_trigger where evtname = 'rescale86_ddl') then execute 'alter event trigger rescale86_ddl enable always'; end if;
  if exists (select 1 from pg_event_trigger where evtname = 'rescale86_ddl_drop') then execute 'alter event trigger rescale86_ddl_drop enable always'; end if;
end $g$
$s0051$;
  execute $s0052$-- 11. Rights, after the last function: the engine reports, the Hub reads, nobody else ---------------------------------------------------
do $$ declare f text; begin
  for f in select p.oid::regprocedure::text from pg_proc p where p.pronamespace = 'cp'::regnamespace and p.proname like 'rescale86\_%' loop
    perform pg_temp.ad86_ddl(format('revoke all on function %s from public', f));
    if exists (select 1 from pg_roles where rolname = 'anon') then perform pg_temp.ad86_ddl(format('revoke all on function %s from anon', f)); end if;
    if exists (select 1 from pg_roles where rolname = 'authenticated') then perform pg_temp.ad86_ddl(format('revoke all on function %s from authenticated', f)); end if;
    perform pg_temp.ad86_ddl(format('revoke all on function %s from cp_lookup', f));
    perform pg_temp.ad86_ddl(format('revoke all on function %s from service_role', f));
  end loop;
  perform pg_temp.ad86_ddl('revoke all on table cp.rescale86_line, cp.rescale86_install, cp.rescale86_kind, cp.rescale86_move from public');
  perform pg_temp.ad86_ddl('revoke all on table cp.rescale86_line, cp.rescale86_install, cp.rescale86_kind, cp.rescale86_move from cp_lookup, service_role');
  if exists (select 1 from pg_roles where rolname = 'anon') then perform pg_temp.ad86_ddl('revoke all on table cp.rescale86_line, cp.rescale86_install, cp.rescale86_kind, cp.rescale86_move from anon'); end if;
  if exists (select 1 from pg_roles where rolname = 'authenticated') then perform pg_temp.ad86_ddl('revoke all on table cp.rescale86_line, cp.rescale86_install, cp.rescale86_kind, cp.rescale86_move from authenticated'); end if;
  perform pg_temp.ad86_ddl('grant usage on schema cp to cp_lookup, service_role');
  perform pg_temp.ad86_ddl('grant execute on function cp.rescale86_report(text,text,integer,integer,integer,integer,integer) to service_role');
  perform pg_temp.ad86_ddl('grant execute on function cp.rescale86_state() to cp_lookup');
  perform pg_temp.ad86_ddl('grant execute on function cp.rescale86_files_report(text,integer,bigint,text) to service_role');
  perform pg_temp.ad86_ddl('grant execute on function cp.rescale86_as_of(timestamp with time zone) to cp_lookup');
end $$
$s0052$;
  execute $s0053$-- 12. Selftest: the whole story on this database, then rolled back; refusals must be refused ---------------------------------------------
do $t$
declare
  s1 text := encode(sha256('AD86 selftest server one'::bytea), 'hex'); s2 text := encode(sha256('AD86 selftest server two'::bytea), 'hex'); b1 text := encode(sha256('AD86 selftest storage one'::bytea), 'hex'); b2 text := encode(sha256('AD86 selftest storage two'::bytea), 'hex'); r jsonb; v_n int := 0; ok_refused boolean;
  p jsonb; n jsonb; c int; m int; d int; u int; v text;
begin
  begin
    -- the property proof over a grid: a swap is never accepted, a growth of the same place always is, too small is never accepted
    for c in 1..4 loop for m in 1..4 loop for d in 1..4 loop for u in 0..3 loop
      p := jsonb_build_object('identity256', s1, 'cores', 2, 'memory_gb', 2, 'disk_gb', 2 * 10, 'used_gb', 5);
      n := jsonb_build_object('identity256', s1, 'cores', c, 'memory_gb', m, 'disk_gb', d * 10, 'used_gb', u * 5);
      v := cp.rescale86_rule('server', p, n);
      if d < 2 and v <> 'impossible' then raise exception 'AD86 selftest: a smaller server disk must be impossible, got %', v; end if;
      if v = 'too_small' then raise exception 'AD86 selftest: a server never gets too_small (its disk cannot shrink), got it for % % % %', c, m, d, u; end if;
      if d >= 2 and (c < 2 or m < 2) and v <> 'shrank_ok' then raise exception 'AD86 selftest: fewer cores or less memory must be shrank_ok, got %', v; end if;
      if cp.rescale86_rule('storage', p - 'cores' - 'memory_gb', jsonb_build_object('identity256', s1, 'disk_gb', 20, 'used_gb', u * 5)) not in ('same') then raise exception 'AD86 selftest: a storage that only fills up is no change'; end if;
      if d < 2 and u * 5 * 1.2 > d * 10 and cp.rescale86_rule('storage', p - 'cores' - 'memory_gb', jsonb_build_object('identity256', s1, 'disk_gb', d * 10, 'used_gb', u * 5)) <> 'too_small' then raise exception 'AD86 selftest: a smaller storage without room must be too_small'; end if;
      if c >= 2 and m >= 2 and d >= 2 and (c > 2 or m > 2 or d > 2) and v <> 'grew' then raise exception 'AD86 selftest: growth must be grew, got %', v; end if;
      if cp.rescale86_rule('server', p, n || jsonb_build_object('identity256', s2)) <> 'swapped' then raise exception 'AD86 selftest: another identity must be swapped'; end if;
      v_n := v_n + 1;
    end loop; end loop; end loop; end loop;
    if v_n <> 256 then raise exception 'AD86 selftest: grid incomplete %', v_n; end if;
    -- the move rule over every fact combination: proven only when every fact holds; another key is never proven; files must cover every stored file
    declare a boolean; b boolean; cc boolean; dd boolean; kk text; ff int; w text; mv int := 0; begin
      foreach a in array array[true, false] loop foreach b in array array[true, false] loop foreach cc in array array[true, false] loop foreach dd in array array[true, false] loop
      foreach kk in array array['true', 'false', 'null'] loop foreach ff in array array[0, 1, 2] loop
        w := cp.rescale86_move_rule('server', jsonb_build_object('key_copy', a, 'enrolled_after', b, 'hold_passed', cc, 'check_ok', dd, 'key_before', kk <> 'null', 'key_continuous', case kk when 'null' then null else kk::boolean end));
        if (w = 'proven') <> (a and b and cc and dd and kk <> 'false') then raise exception 'AD86 selftest: server move rule wrong for % % % % % -> %', a, b, cc, dd, kk, w; end if;
        if kk = 'false' and w = 'proven' then raise exception 'AD86 selftest: a new server with ANOTHER key must never be accepted'; end if;
        w := cp.rescale86_move_rule('storage', jsonb_build_object('key_copy', a, 'copy_proven_after', b, 'files_total', 2, 'files_proven', ff, 'key_before', kk <> 'null', 'key_continuous', case kk when 'null' then null else kk::boolean end));
        if w = 'proven' and (not a or not b or ff < 2 or kk = 'false') then raise exception 'AD86 selftest: storage move proven without its proof (% % % %)', a, b, ff, kk; end if;
        if a and b and ff = 2 and kk = 'true' and w <> 'proven' then raise exception 'AD86 selftest: a fully proven storage move must be accepted, got %', w; end if;
        mv := mv + 1;
      end loop; end loop; end loop; end loop; end loop; end loop;
      if mv <> 144 then raise exception 'AD86 selftest: move grid incomplete %', mv; end if;
      if cp.rescale86_move_rule('server', jsonb_build_object('key_copy', true, 'enrolled_after', true, 'hold_passed', true, 'check_ok', true, 'key_before', true)) <> 'waiting_for_check' then
        raise exception 'AD86 selftest: a key that was there before must be shown again before a move is accepted'; end if;
      if cp.rescale86_move_words('waiting_for_files') ~* '(hetzner|supabase|storage box|sha-?256|sha-?512|ledger|engine|rfc|postgres|sql)' then raise exception 'AD86 selftest: a backend word in the move words'; end if;
    end;
    if cp.rescale86_rule('storage', null, jsonb_build_object('identity256', b1, 'disk_gb', 1000, 'used_gb', 10)) <> 'first' then raise exception 'AD86 selftest: first'; end if;

    -- the story: first report, his rescale up, the same again, a shrink with room, too small, a swap
    -- (run through the real door only while the record is empty; on a database that already holds real size lines the door story is skipped, the rule above and the CHECK file prove it there)
    if not exists (select 1 from cp.rescale86_line) then
      r := cp.rescale86_report('server', s1, 4, 8, 80, 30, 80); if r ->> 'verdict' <> 'first' or not (r ->> 'accepted')::boolean then raise exception 'AD86 selftest: server first %', r; end if;
      r := cp.rescale86_report('server', s1, 8, 16, 160, 30, 80); if r ->> 'verdict' <> 'grew' or not (r ->> 'accepted')::boolean then raise exception 'AD86 selftest: server rescale must be accepted by itself %', r; end if;
      if not (((cp.rescale86_state() ->> 'text')::jsonb -> 'places' -> 0 ->> 'resize_pending')::boolean) then raise exception 'AD86 selftest: after a rescale the usable space is still the old one, the Hub must say resize pending'; end if;
      r := cp.rescale86_report('server', s1, 8, 16, 160, 31, 80); if r ->> 'verdict' <> 'same' or (r ->> 'written')::boolean then raise exception 'AD86 selftest: the same size writes no line %', r; end if;
      r := cp.rescale86_report('server', s1, 8, 16, 160, 31, 160); if r ->> 'verdict' <> 'resized' or not (r ->> 'accepted')::boolean then raise exception 'AD86 selftest: the grown usable space must be one accepted line %', r; end if;
      if ((cp.rescale86_state() ->> 'text')::jsonb -> 'places' -> 0 ->> 'resize_pending')::boolean then raise exception 'AD86 selftest: resize pending must clear'; end if;
      r := cp.rescale86_report('server', s1, 4, 16, 160, 31, 160); if r ->> 'verdict' <> 'shrank_ok' or not (r ->> 'accepted')::boolean then raise exception 'AD86 selftest: a plan with fewer cores and the same disk is allowed %', r; end if;
      r := cp.rescale86_report('server', s1, 4, 16, 80, 31, 80);  if r ->> 'verdict' <> 'impossible' or (r ->> 'accepted')::boolean then raise exception 'AD86 selftest: a smaller server disk must be held %', r; end if;
      if (cp.rescale86_accepted('server') ->> 'disk_gb')::int <> 160 then raise exception 'AD86 selftest: an impossible size must not become the accepted one'; end if;
      r := cp.rescale86_report('storage', b1, null, null, 1000, 200); if r ->> 'verdict' <> 'first' then raise exception 'AD86 selftest: storage first %', r; end if;
      r := cp.rescale86_report('storage', b1, null, null, 5000, 200); if r ->> 'verdict' <> 'grew' or not (r ->> 'accepted')::boolean then raise exception 'AD86 selftest: storage rescale must be accepted %', r; end if;
      r := cp.rescale86_report('storage', b1, null, null, 2000, 200); if r ->> 'verdict' <> 'shrank_ok' or not (r ->> 'accepted')::boolean then raise exception 'AD86 selftest: shrink with room %', r; end if;
      r := cp.rescale86_report('storage', b1, null, null, 230, 200);  if r ->> 'verdict' <> 'too_small' or (r ->> 'accepted')::boolean then raise exception 'AD86 selftest: too small must be held %', r; end if;
      r := cp.rescale86_report('storage', b1, null, null, 230, 200);  if (r ->> 'written')::boolean then raise exception 'AD86 selftest: the same held report is told once %', r; end if;
      if (cp.rescale86_accepted('storage') ->> 'disk_gb')::int <> 2000 then raise exception 'AD86 selftest: a held size must not become the accepted one'; end if;
      r := cp.rescale86_report('storage', b2, null, null, 9000, 10); if r ->> 'verdict' <> 'swapped' or (r ->> 'accepted')::boolean then raise exception 'AD86 selftest: another box must be held %', r; end if;
      r := cp.rescale86_report('server', s2, 16, 32, 320, 30, 320); if r ->> 'verdict' <> 'swapped' or (r ->> 'accepted')::boolean then raise exception 'AD86 selftest: another server must be held, never a rescale %', r; end if;
      if cp.rescale86_accepted('server') ->> 'identity256' <> s1 then raise exception 'AD86 selftest: a swap must not replace the accepted server'; end if;
      if not (cp.rescale86_verify() ->> 'ok')::boolean then raise exception 'AD86 selftest: record does not verify %', cp.rescale86_verify(); end if;
      if (cp.rescale86_as_of(now() - interval '1 day') -> 'places' -> 0 ->> 'reported')::boolean then raise exception 'AD86 selftest: before the first line nothing was reported'; end if;
      if (cp.rescale86_as_of(now()) -> 'places' -> 0 -> 'accepted_size' ->> 'disk_gb')::int <> 160 then raise exception 'AD86 selftest: as of now the accepted server disk is 160'; end if;
      if (cp.rescale86_state() ->> 'sha256') <> encode(sha256(convert_to(cp.rescale86_state() ->> 'text', 'UTF8')), 'hex') then raise exception 'AD86 selftest: the Hub answer fingerprint'; end if;
      if (cp.rescale86_state() ->> 'text') ~ s1 then raise exception 'AD86 selftest: the Hub answer must not carry an identity'; end if;
      -- the move (his 03:41 word): each held new machine opened ONE move; without proof it stays held; a forged acceptance is refused
      if (select count(*) from cp.rescale86_move where event = 'opened') <> 2 then raise exception 'AD86 selftest: each new machine opens one move'; end if;
      r := cp.rescale86_report('server', s2, 16, 32, 320, 30, 320); if (r ->> 'written')::boolean or (select count(*) from cp.rescale86_move where event = 'opened') <> 2 then raise exception 'AD86 selftest: the same new machine opens no second move %', r; end if;
      if (cp.rescale86_files_report(encode(sha256('nobody'::bytea), 'hex'), 0, 0, b1) ->> 'refused') <> 'no_open_move' then raise exception 'AD86 selftest: files for a machine with no move'; end if;
      if (cp.rescale86_files_report(b2, 0, 0, 'bad') ->> 'refused') <> 'root_not_a_sha256' then raise exception 'AD86 selftest: a bad root'; end if;
      if (cp.rescale86_files_report(b2, 2000000000, 0, b1) ->> 'refused') <> 'more_files_than_exist' then raise exception 'AD86 selftest: more files than exist'; end if;
      ok_refused := false; begin perform cp.rescale86_move_write('server', 'proven', s1, s2, null, null, null, null, '{"forged":true}'::jsonb); exception when sqlstate 'P0A87' then ok_refused := true; end;
      if not ok_refused and to_regprocedure('public.attach_vault_note281(text,text,integer,jsonb)') is null then raise exception 'AD86 selftest: a move was accepted without proof'; end if;
      if not ok_refused and to_regprocedure('public.attach_vault_note281(text,text,integer,jsonb)') is not null then raise exception 'AD86 selftest: a move was accepted without proof (key copy present)'; end if;
      -- the real proof through the E281 record (only where the key copy is installed): a new server that shows the SAME key, a new storage with a proven copy and every file
      if to_regprocedure('public.attach_vault_note281(text,text,integer,jsonb)') is not null and not exists (select 1 from public.attach_vault_ledger281 where kind in ('copy.proven', 'machine.enroll')) then
        perform public.attach_vault_note281('machine.enroll', repeat('f', 128), null, jsonb_build_object('hold_minutes', 0));
        r := cp.rescale86_report('server', s2, 16, 32, 320, 30, 320);
        if (r ->> 'accepted')::boolean then raise exception 'AD86 selftest: a new server that joined but has not shown the key must stay held %', r; end if;
        perform public.attach_vault_note281('copy.proven', repeat('f', 128), 1, jsonb_build_object('key_id', repeat('a', 32)));
        perform public.attach_vault_note281('check.daily', repeat('f', 128), 1, jsonb_build_object('key_same', true, 'box_same', true, 'lock_present', true));
        r := cp.rescale86_report('server', s2, 16, 32, 320, 30, 320);
        if r ->> 'verdict' <> 'moved' or not (r ->> 'accepted')::boolean then raise exception 'AD86 selftest: a new server that shows the same key must be accepted by itself %', r; end if;
        if cp.rescale86_accepted('server') ->> 'identity256' <> s2 then raise exception 'AD86 selftest: the proven new server must become the server'; end if;
        r := cp.rescale86_report('server', s2, 16, 32, 320, 31, 320); if r ->> 'verdict' <> 'same' then raise exception 'AD86 selftest: after the move the new server is the place %', r; end if;
        r := cp.rescale86_report('storage', b2, null, null, 9000, 10);
        c := 0; if to_regclass('public.org_attachment_blobs') is not null then execute 'select count(*)::int from public.org_attachment_blobs' into c; end if;
        if c > 0 then
          if (r ->> 'accepted')::boolean then raise exception 'AD86 selftest: a new storage without every file checked must stay held %', r; end if;
          r := cp.rescale86_files_report(b2, c, 1, b1);
          r := cp.rescale86_report('storage', b2, null, null, 9000, 10);
        end if;
        if r ->> 'verdict' <> 'moved' or not (r ->> 'accepted')::boolean then raise exception 'AD86 selftest: a new storage with a proven copy and every file must be accepted %', r; end if;
        if cp.rescale86_move_rule('storage', cp.rescale86_move_facts('storage', now() - interval '1 hour', b1) || jsonb_build_object('key_before', true, 'key_continuous', false)) = 'proven' then raise exception 'AD86 selftest: another key'; end if;
        if not (cp.rescale86_move_verify() ->> 'ok')::boolean then raise exception 'AD86 selftest: the move record does not verify'; end if;
        if exists (select 1 from cp.rescale86_drift() where what like 'a move was accepted%') then raise exception 'AD86 selftest: a move without its proven line'; end if;
      end if;
    else
      raise notice 'AD86 selftest: the record already holds real lines; the door story is skipped, the rule grid and the refusals still ran';
    end if;
    -- refusals: bad input, and the record never changes
    if (cp.rescale86_report('server', s1, 4, 16, 160, 31, 999) ->> 'refused') <> 'usable_space_out_of_range' then raise exception 'AD86 selftest: usable space above the disk'; end if;
    if (select title from cp.rescale86_kind where verdict = 'swapped') <> 'A different machine' then raise exception 'AD86 selftest: the Hub must get plain words for a held swap'; end if;
    if (cp.rescale86_report('server', 'not-a-hash', 1, 1, 10, 1) ->> 'refused') <> 'identity_not_a_sha256' then raise exception 'AD86 selftest: a plain identity must be refused'; end if;
    if (cp.rescale86_report('server', s1, null, 1, 10, 1) ->> 'refused') <> 'server_needs_cores_and_memory' then raise exception 'AD86 selftest: server without cores'; end if;
    if (cp.rescale86_report('storage', b1, 2, null, 10, 1) ->> 'refused') <> 'storage_has_no_cores' then raise exception 'AD86 selftest: storage with cores'; end if;
    if (cp.rescale86_report('disk', b1, null, null, 10, 1) ->> 'refused') <> 'place_unknown' then raise exception 'AD86 selftest: unknown place'; end if;
    if (cp.rescale86_report('storage', b1, null, null, -1, 1) ->> 'refused') <> 'size_out_of_range' then raise exception 'AD86 selftest: negative size'; end if;
    ok_refused := false; begin perform set_config('anexo.ad86_install', 'off', false); update cp.rescale86_kind set level = 'info' where verdict = 'shrank_ok'; exception when sqlstate 'P0A87' then ok_refused := true; end;
    perform set_config('anexo.ad86_install', 'on', false);
    if not ok_refused then raise exception 'AD86 selftest: a swap was made acceptable'; end if;
    ok_refused := false; begin update cp.rescale86_line set disk_gb = 1 where seq = 1; exception when sqlstate 'P0A87' then ok_refused := true; end;
    if not ok_refused then raise exception 'AD86 selftest: a line was changed'; end if;
    ok_refused := false; begin delete from cp.rescale86_line where seq = 1; exception when sqlstate 'P0A87' then ok_refused := true; end;
    if not ok_refused then raise exception 'AD86 selftest: a line was removed'; end if;
    ok_refused := false; begin insert into cp.rescale86_line (seq, place, identity256, disk_gb, used_gb, verdict, accepted, level, prev256, row256, row512) values (99, 'storage', b1, 10, 1, 'grew', true, 'info', repeat('0', 64), repeat('1', 64), repeat('1', 128)); exception when sqlstate 'P0A87' then ok_refused := true; end;
    if not ok_refused then raise exception 'AD86 selftest: a forged line was written'; end if;
    begin
      set local session_replication_role = replica;
      ok_refused := false; begin delete from cp.rescale86_line where seq = 1; exception when sqlstate 'P0A87' then ok_refused := true; end;
      set local session_replication_role = origin;
      if not ok_refused then raise exception 'AD86 selftest: replica mode removed a line'; end if;
    exception when insufficient_privilege then raise notice 'AD86 selftest: replica mode not allowed for this role (managed database); the walls are ENABLE ALWAYS and CHECK proves it';
    end;
    raise exception 'AD86_SELFTEST_ROLLBACK';
  exception when others then
    if sqlerrm <> 'AD86_SELFTEST_ROLLBACK' then raise; end if;
  end;
  if exists (select 1 from cp.rescale86_line where identity256 in (s1, s2, b1, b2)) or exists (select 1 from cp.rescale86_move where to256 in (s1, s2, b1, b2)) then raise exception 'AD86 selftest: test lines were left behind'; end if;
  raise notice 'AD86 selftest: ALL RULES PASSED (grid % cases, move grid 144 cases, story 16 steps plus the move, 16 refusals)', v_n;
end
$t$
$s0053$;
  execute $s0054$-- 13. Install line (once per body): the record of this install, chained --------------------------------------------------------------
do $$ declare v_body text; v_seq bigint; v_prev text; v_256 text; begin
  v_body := encode(sha256(convert_to((select string_agg(pg_get_functiondef(p.oid), E'\n' order by p.proname) from pg_proc p where p.pronamespace = 'cp'::regnamespace and p.proname like 'rescale86\_%'), 'UTF8')), 'hex');
  if not exists (select 1 from cp.rescale86_install where body256 = v_body) then
    select coalesce(max(seq), 0) + 1, coalesce((select row256 from cp.rescale86_install order by seq desc limit 1), repeat('0', 64)) into v_seq, v_prev from cp.rescale86_install;
    v_256 := encode(sha256(convert_to(concat_ws('|', v_seq, v_body, v_prev), 'UTF8')), 'hex');
    insert into cp.rescale86_install (seq, body256, prev256, row256, row512) values (v_seq, v_body, v_prev, v_256, encode(sha512(convert_to(concat_ws('|', v_seq, v_body, v_prev), 'UTF8')), 'hex'));
  end if;
  if to_regprocedure('public.org_ledger_append(text,jsonb)') is not null then
    begin perform public.org_ledger_append('install.AD86', jsonb_build_object('body256', v_body)); exception when others then raise notice 'AD86: install line on the E225 ledger skipped: %', sqlerrm; end;
  end if;
end $$
$s0054$;
  execute $s0055$select set_config('anexo.ad86_install', 'off', false)
$s0055$;
  execute $s0056$select 'AD86 installed: drift ' || count(*) from cp.rescale86_drift()
$s0056$;
end
$one_ad86$;
select 'AD86 installed in one statement' as result;
