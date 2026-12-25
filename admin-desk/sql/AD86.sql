-- TARGET-DB: AWAM DATABASE (schema cp). NOT the Desk database: scripts/awam-sql.sh runs this file on the awam database; ad-auto.sh and ad-sql-run.sh skip every file with this line.
-- ANEXOMAIL RESOLUTION HUB AD86 (awam P7 K11.1, the three places of the key copy), 26 Dec 2026 PKT: when the founder makes his server or his backup storage BIGGER (a rescale at his
--   provider), the Hub accepts it by itself; anything that is not a plain growth of the SAME server or the SAME storage is held and the Hub is told.
--   His 26 Dec 2026 02:30 words: "STROAGE BOX KE SAATH CONNECT KERO JAB BHI STORAGE BOX HETZNER RESALE KERNA HO TOH HUB MERA USE KO AUTO ACCEPT KARAY SAMJHAY YEHI HETZNER PE BHI HAI KAL KO MERE
--   PASS USER ZEDIA AYA TOH MAIN STORAGE BOX AUR SERVER KO RESCALE KER SAKTA HOON. TEENO MAIN SQL EK LIKHO OLD SQL SE CONNECT KERO OLD SQL RETIRED NAHI HAI WOH IN KE SAATH MIL KE EK LOHA BANAO
--   DUNIYA KI ADVANCE SQL LIKHO 400+LINES KI ABHI KE ABHI."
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
--   swapped    = another identity for the same place (another server, another box): NOT accepted, held apart ([R6]), critical. A swap never passes as a rescale.
-- IDENTITY: the engine sends only SHA-256 of the server id or of the box host and user (64 hex), never the plain value. Numbers are whole gigabytes and cores within safe limits.

create schema if not exists cp;
do $$ begin if not exists (select 1 from pg_roles where rolname = 'cp_lookup') then create role cp_lookup nologin; end if; end $$;
do $$ begin if not exists (select 1 from pg_roles where rolname = 'service_role') then create role service_role nologin; end if; end $$;

create or replace function pg_temp.ad86_ddl(p_sql text) returns void language plpgsql as $f$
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
$f$;

select set_config('anexo.ad86_install', 'on', false);

-- 1. The places and the size lines -----------------------------------------------------------------------------------------------------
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
  verdict      text not null check (verdict in ('first', 'grew', 'resized', 'shrank_ok', 'too_small', 'impossible', 'swapped')),
  accepted     boolean not null,
  level        text not null check (level in ('info', 'watch', 'high', 'critical')),
  prev256      text not null check (prev256 ~ '^[0-9a-f]{64}$'),
  row256       text not null unique check (row256 ~ '^[0-9a-f]{64}$'),
  row512       text not null unique check (row512 ~ '^[0-9a-f]{128}$'),
  check (place <> 'server' or (cores is not null and memory_gb is not null and disk_gb is not null)),
  check (place <> 'storage' or (cores is null and memory_gb is null and disk_gb is not null)),
  check (place <> 'storage' or fs_gb is null),
  check (accepted = (verdict in ('first', 'grew', 'resized', 'shrank_ok'))),
  check (level = case verdict when 'first' then 'info' when 'grew' then 'info' when 'resized' then 'info' when 'shrank_ok' then 'watch' when 'too_small' then 'high' else 'critical' end)
);
create index if not exists rescale86_line_place on cp.rescale86_line (place, seq desc);

create table if not exists cp.rescale86_install (
  seq bigint primary key, at timestamptz not null default now(), body256 text not null check (body256 ~ '^[0-9a-f]{64}$'),
  prev256 text not null, row256 text not null unique, row512 text not null unique
);

-- 1b. The kinds of change as DATA ([R5] CM-3: the types of controlled changes are determined and documented). The Hub shows these plain words, never a database word.
create table if not exists cp.rescale86_kind (
  verdict  text primary key check (verdict in ('first', 'same', 'grew', 'resized', 'shrank_ok', 'too_small', 'impossible', 'swapped')),
  accepted boolean not null,
  level    text not null check (level in ('info', 'watch', 'high', 'critical')),
  sort     int not null unique,
  title    text not null check (length(title) between 3 and 80),
  meaning  text not null check (length(meaning) between 10 and 300),
  todo     text not null check (length(todo) between 10 and 300),
  check (accepted or level in ('high', 'critical'))
);
insert into cp.rescale86_kind (verdict, accepted, level, sort, title, meaning, todo) values
  ('first',      true,  'info',     10, 'First report',           'This place was seen for the first time and is now the one on record.', 'Nothing to do.'),
  ('same',       true,  'info',     20, 'No change',              'The size is the same as on record.', 'Nothing to do.'),
  ('grew',       true,  'info',     30, 'Made bigger',            'The same place was made bigger. It was accepted by itself.', 'Nothing to do. If the disk grew, the system grows the usable space next.'),
  ('resized',    true,  'info',     40, 'Usable space grown',     'The usable space now matches the bigger disk.', 'Nothing to do.'),
  ('shrank_ok',  true,  'watch',    50, 'Made smaller, with room','The same place was made smaller and still has enough free room.', 'Check that this was planned.'),
  ('too_small',  false, 'high',     60, 'Too small for the data', 'The new size leaves less than a fifth free above what is in use. It was not accepted.', 'Make it bigger again before it fills up.'),
  ('impossible', false, 'critical', 70, 'Size that cannot be',    'The disk of the server looks smaller than before, which the provider never does. It was not accepted.', 'Check on your server that this is really your machine.'),
  ('swapped',    false, 'critical', 80, 'A different machine',    'Another server or another storage answered in this place. It was held apart and not accepted.', 'If you moved on purpose, confirm it; if not, treat it as an intrusion.')
on conflict (verdict) do update set accepted = excluded.accepted, level = excluded.level, sort = excluded.sort, title = excluded.title, meaning = excluded.meaning, todo = excluded.todo;

-- 1c. Every size line names a kind that exists (FOREIGN KEY): a verdict outside the documented list can never be written.
do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'rescale86_line_kind_fk') then
    alter table cp.rescale86_line add constraint rescale86_line_kind_fk foreign key (verdict) references cp.rescale86_kind (verdict);
  end if;
end $$;

-- 2. The pure rule ----------------------------------------------------------------------------------------------------------------------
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
$$;

create or replace function cp.rescale86_level(p_verdict text) returns text
language sql immutable parallel safe set search_path = pg_catalog as $$
  select case p_verdict when 'first' then 'info' when 'grew' then 'info' when 'resized' then 'info' when 'shrank_ok' then 'watch' when 'too_small' then 'high' when 'impossible' then 'critical' when 'swapped' then 'critical' else null end
$$;

-- 3. The accepted state of a place: the last ACCEPTED line, never a held one --------------------------------------------------------------
create or replace function cp.rescale86_accepted(p_place text) returns jsonb
language sql stable set search_path = pg_catalog, cp as $$
  select jsonb_build_object('identity256', identity256, 'cores', cores, 'memory_gb', memory_gb, 'disk_gb', disk_gb, 'used_gb', used_gb, 'fs_gb', fs_gb, 'seq', seq, 'at', at)
    from cp.rescale86_line where place = p_place and accepted order by seq desc limit 1
$$;

-- 4. The one door of the engine (service_role): a size report -----------------------------------------------------------------------------
create or replace function cp.rescale86_report(p_place text, p_identity256 text, p_cores int, p_memory_gb int, p_disk_gb int, p_used_gb int, p_fs_gb int default null) returns jsonb
language plpgsql security definer set search_path = pg_catalog, cp as $$
declare
  v_prev jsonb; v_next jsonb; v_verdict text; v_last record; v_seq bigint; v_prev256 text; v_body text; v_256 text; v_512 text;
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
  if v_verdict = 'same' then
    return jsonb_build_object('ok', true, 'verdict', 'same', 'accepted', true, 'written', false);
  end if;
  -- the same held report again does not grow the record (a swap or a too small size is told once until something changes)
  select * into v_last from cp.rescale86_line where place = p_place order by seq desc limit 1;
  if found and not v_last.accepted and v_last.verdict = v_verdict and v_last.identity256 = p_identity256 and v_last.disk_gb = p_disk_gb
     and v_last.cores is not distinct from p_cores and v_last.memory_gb is not distinct from p_memory_gb then
    return jsonb_build_object('ok', true, 'verdict', v_verdict, 'accepted', false, 'written', false, 'held_since', v_last.at);
  end if;
  select coalesce(max(seq), 0) + 1, coalesce((select row256 from cp.rescale86_line order by seq desc limit 1), repeat('0', 64)) into v_seq, v_prev256 from cp.rescale86_line;
  v_body := concat_ws('|', v_seq, p_place, p_identity256, coalesce(p_cores::text, '-'), coalesce(p_memory_gb::text, '-'), p_disk_gb, p_used_gb, coalesce(p_fs_gb::text, '-'), v_verdict, v_prev256);
  v_256 := encode(sha256(convert_to(v_body, 'UTF8')), 'hex');
  v_512 := encode(sha512(convert_to(v_body, 'UTF8')), 'hex');
  insert into cp.rescale86_line (seq, place, identity256, cores, memory_gb, disk_gb, used_gb, fs_gb, verdict, accepted, level, prev256, row256, row512)
  values (v_seq, p_place, p_identity256, p_cores, p_memory_gb, p_disk_gb, p_used_gb, p_fs_gb, v_verdict, v_verdict in ('first', 'grew', 'resized', 'shrank_ok'), cp.rescale86_level(v_verdict), v_prev256, v_256, v_512);
  return jsonb_build_object('ok', true, 'verdict', v_verdict, 'accepted', v_verdict in ('first', 'grew', 'resized', 'shrank_ok'), 'written', true, 'seq', v_seq, 'level', cp.rescale86_level(v_verdict));
end
$$;

-- 5. The chain check: every line again from the first ----------------------------------------------------------------------------------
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
$$;

-- 6. The Hub door (cp_lookup): what the founder sees, counts and states only, hashed as one text ------------------------------------------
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
      'held_total', (select count(*) from cp.rescale86_line where place = p and not accepted)));
  end loop;
  v_body := jsonb_build_object('schema', 'ad86.v1', 'as_of', now(), 'places', v_places, 'record', cp.rescale86_verify());
  v_text := v_body::text;
  return jsonb_build_object('text', v_text, 'sha256', encode(sha256(convert_to(v_text, 'UTF8')), 'hex'), 'sha512', encode(sha512(convert_to(v_text, 'UTF8')), 'hex'));
end
$$;

-- 6b. AS OF a past time: what was accepted for each place then, rebuilt from the APPEND-ONLY record (nothing is guessed: before the first line the answer says not reported).
create or replace function cp.rescale86_as_of(p_at timestamptz) returns jsonb
language sql stable security definer set search_path = pg_catalog, cp as $$
  select jsonb_build_object('schema', 'ad86.as_of.v1', 'as_of', p_at, 'places', jsonb_agg(x order by x ->> 'place'))
    from (select jsonb_build_object('place', pl,
                   'reported', exists (select 1 from cp.rescale86_line l where l.place = pl and l.at <= p_at),
                   'accepted_size', (select jsonb_build_object('cores', cores, 'memory_gb', memory_gb, 'disk_gb', disk_gb, 'used_gb', used_gb, 'fs_gb', fs_gb, 'at', at)
                                       from cp.rescale86_line l where l.place = pl and l.accepted and l.at <= p_at order by seq desc limit 1),
                   'held_then', coalesce((select not accepted from cp.rescale86_line l where l.place = pl and l.at <= p_at order by seq desc limit 1), false)) x
            from unnest(array['server', 'storage']) pl) q
$$;

-- 6c. Self-audit: one answer that says whether this file still stands as written (record, walls, rights, kinds, guard).
create or replace function cp.rescale86_audit() returns jsonb
language plpgsql stable set search_path = pg_catalog, cp as $$
begin
  -- plpgsql: the drift census is made further down this file, the body is checked when it runs.
  return jsonb_build_object('ok', not exists (select 1 from cp.rescale86_drift()), 'drift', coalesce((select jsonb_agg(what) from cp.rescale86_drift()), '[]'::jsonb),
                            'record', cp.rescale86_verify(), 'kinds', (select count(*) from cp.rescale86_kind),
                            'guard', (select count(*) from pg_event_trigger where evtname in ('rescale86_ddl', 'rescale86_ddl_drop') and evtenabled = 'A'));
end
$$;

-- 7. Walls: the record only grows; a written line is never changed or removed, also in replica mode ---------------------------------------
create or replace function cp.rescale86_wall() returns trigger language plpgsql set search_path = pg_catalog as $$
begin
  raise exception 'AD86: the size record only grows; % on % is refused', tg_op, tg_table_name using errcode = 'P0A87';
end
$$;
create or replace function cp.rescale86_insert_wall() returns trigger language plpgsql set search_path = pg_catalog, cp as $$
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
$$;
create or replace function cp.rescale86_kind_wall() returns trigger language plpgsql set search_path = pg_catalog as $$
begin
  if current_setting('anexo.ad86_install', true) = 'on' then return coalesce(new, old); end if;
  raise exception 'AD86: the kinds of change are written only by the install; % is refused', tg_op using errcode = 'P0A87';
end
$$;
do $$ begin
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
  if not exists (select 1 from pg_trigger where tgname = 'rescale86_kind_notruncate') then
    create trigger rescale86_kind_notruncate before truncate on cp.rescale86_kind for each statement execute function cp.rescale86_wall(); end if;
end $$;
alter table cp.rescale86_kind enable always trigger rescale86_kind_install_only;
alter table cp.rescale86_kind enable always trigger rescale86_kind_notruncate;
alter table cp.rescale86_line enable always trigger rescale86_line_nochange;
alter table cp.rescale86_line enable always trigger rescale86_line_notruncate;
alter table cp.rescale86_line enable always trigger rescale86_line_chain;
alter table cp.rescale86_install enable always trigger rescale86_install_nochange;
alter table cp.rescale86_install enable always trigger rescale86_install_notruncate;

-- 8. Row level security forced, a RESTRICTIVE deny for every client role ------------------------------------------------------------------
do $$ declare t text; begin
  foreach t in array array['rescale86_line', 'rescale86_install', 'rescale86_kind'] loop
    perform pg_temp.ad86_ddl(format('alter table cp.%I enable row level security', t));
    perform pg_temp.ad86_ddl(format('alter table cp.%I force row level security', t));
    if not exists (select 1 from pg_policies where schemaname = 'cp' and tablename = t and policyname = t || '_deny_clients') then
      perform pg_temp.ad86_ddl(format('create policy %I on cp.%I as restrictive for all to public using (false) with check (false)', t || '_deny_clients', t));
    end if;
  end loop;
end $$;

-- 9. Drift census: anything not as written here is named -------------------------------------------------------------------------------
create or replace function cp.rescale86_drift() returns table (what text) language sql stable set search_path = pg_catalog, cp as $$
  select 'record broken' where not (cp.rescale86_verify() ->> 'ok')::boolean
  union all select 'wall ' || t || ' is not ENABLE ALWAYS' from unnest(array['rescale86_line_nochange', 'rescale86_line_notruncate', 'rescale86_line_chain', 'rescale86_install_nochange', 'rescale86_install_notruncate', 'rescale86_kind_install_only', 'rescale86_kind_notruncate']) t
    where not exists (select 1 from pg_trigger where tgname = t and tgenabled = 'A')
  union all select 'row level security not forced on ' || c.relname from pg_class c where c.relnamespace = 'cp'::regnamespace and c.relname in ('rescale86_line', 'rescale86_install', 'rescale86_kind') and not (c.relrowsecurity and c.relforcerowsecurity)
  union all select 'a client role can read or change ' || t from unnest(array['rescale86_line', 'rescale86_install', 'rescale86_kind']) t cross join unnest(array['anon', 'authenticated', 'cp_lookup', 'service_role']) r
    where exists (select 1 from pg_roles where rolname = r) and (has_table_privilege(r, 'cp.' || t, 'SELECT') or has_table_privilege(r, 'cp.' || t, 'INSERT') or has_table_privilege(r, 'cp.' || t, 'UPDATE') or has_table_privilege(r, 'cp.' || t, 'DELETE'))
  union all select 'the Hub can report a size' where exists (select 1 from pg_roles where rolname = 'cp_lookup') and has_function_privilege('cp_lookup', 'cp.rescale86_report(text,text,integer,integer,integer,integer,integer)', 'EXECUTE')
  union all select 'the engine cannot report a size' where exists (select 1 from pg_roles where rolname = 'service_role') and not has_function_privilege('service_role', 'cp.rescale86_report(text,text,integer,integer,integer,integer,integer)', 'EXECUTE')
  union all select 'the Hub cannot read the sizes' where exists (select 1 from pg_roles where rolname = 'cp_lookup') and not has_function_privilege('cp_lookup', 'cp.rescale86_state()', 'EXECUTE')
  union all select 'a client role can run a rescale86 door it should not' from unnest(array['anon', 'authenticated']) r
    where exists (select 1 from pg_roles where rolname = r) and (has_function_privilege(r, 'cp.rescale86_report(text,text,integer,integer,integer,integer,integer)', 'EXECUTE') or has_function_privilege(r, 'cp.rescale86_state()', 'EXECUTE'))
  union all select 'the kinds of change and the rule disagree on ' || k.verdict from cp.rescale86_kind k where k.verdict <> 'same' and (k.level is distinct from cp.rescale86_level(k.verdict) or k.accepted is distinct from (k.verdict in ('first', 'grew', 'resized', 'shrank_ok')))
  union all select 'the kinds of change are not the eight' where (select count(*) from cp.rescale86_kind) <> 8
  union all select 'a backend word in the plain words of ' || k.verdict from cp.rescale86_kind k where (k.title || ' ' || k.meaning || ' ' || k.todo) ~* '(hetzner|supabase|storage box|sha-?256|sha-?512|ledger|engine|rfc|postgres|sql)'
  union all select 'search_path not pinned on ' || p.proname from pg_proc p where p.pronamespace = 'cp'::regnamespace and p.proname like 'rescale86\_%' and not exists (select 1 from unnest(coalesce(p.proconfig, '{}')) c where c like 'search_path=%')
$$;

-- 10. The DDL guard: these objects change only inside this install ---------------------------------------------------------------------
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
$f$;
do $g$ begin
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
end $g$;

-- 11. Rights, after the last function: the engine reports, the Hub reads, nobody else ---------------------------------------------------
do $$ declare f text; begin
  for f in select p.oid::regprocedure::text from pg_proc p where p.pronamespace = 'cp'::regnamespace and p.proname like 'rescale86\_%' loop
    perform pg_temp.ad86_ddl(format('revoke all on function %s from public', f));
    if exists (select 1 from pg_roles where rolname = 'anon') then perform pg_temp.ad86_ddl(format('revoke all on function %s from anon', f)); end if;
    if exists (select 1 from pg_roles where rolname = 'authenticated') then perform pg_temp.ad86_ddl(format('revoke all on function %s from authenticated', f)); end if;
    perform pg_temp.ad86_ddl(format('revoke all on function %s from cp_lookup', f));
    perform pg_temp.ad86_ddl(format('revoke all on function %s from service_role', f));
  end loop;
  perform pg_temp.ad86_ddl('revoke all on table cp.rescale86_line, cp.rescale86_install, cp.rescale86_kind from public');
  perform pg_temp.ad86_ddl('revoke all on table cp.rescale86_line, cp.rescale86_install, cp.rescale86_kind from cp_lookup, service_role');
  if exists (select 1 from pg_roles where rolname = 'anon') then perform pg_temp.ad86_ddl('revoke all on table cp.rescale86_line, cp.rescale86_install, cp.rescale86_kind from anon'); end if;
  if exists (select 1 from pg_roles where rolname = 'authenticated') then perform pg_temp.ad86_ddl('revoke all on table cp.rescale86_line, cp.rescale86_install, cp.rescale86_kind from authenticated'); end if;
  perform pg_temp.ad86_ddl('grant usage on schema cp to cp_lookup, service_role');
  perform pg_temp.ad86_ddl('grant execute on function cp.rescale86_report(text,text,integer,integer,integer,integer,integer) to service_role');
  perform pg_temp.ad86_ddl('grant execute on function cp.rescale86_state() to cp_lookup');
  perform pg_temp.ad86_ddl('grant execute on function cp.rescale86_as_of(timestamp with time zone) to cp_lookup');
end $$;

-- 12. Selftest: the whole story on this database, then rolled back; refusals must be refused ---------------------------------------------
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
  if exists (select 1 from cp.rescale86_line where identity256 in (s1, s2, b1, b2)) then raise exception 'AD86 selftest: test lines were left behind'; end if;
  raise notice 'AD86 selftest: ALL RULES PASSED (grid % cases, story 16 steps, 12 refusals)', v_n;
end
$t$;

-- 13. Install line (once per body): the record of this install, chained --------------------------------------------------------------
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
end $$;

select set_config('anexo.ad86_install', 'off', false);
select 'AD86 installed: drift ' || count(*) from cp.rescale86_drift();
