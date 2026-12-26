
-- E283_attach_vault_direct_move.sql  (26 Dec 2026, AWAM, every package, with the Hub door; phase P7 K11.1 LV-14, lines V14-11, V14-16, V14-17, V14-18)
-- HIS WORD (26 Dec 2026 06:29 PKT, copied): "V14-11,V14-16 AND V14-17 YEH TEENO ONE GO MAIN GREEN HOGA GATES KO PLAN CHECK LIST DO WEBSEARCH SE DUINIYA KA ADVANCE
--   SEAERCH INFORMATION LIST DO ... AUR YEH STEP LAST MAIN AYE GA Aap ke haath se lagni hai (LV-12 step b). JAB TUM YEH GREEN KER LO GAY YEH FINAL STEP HAI."
--   "MAILBOX BANYE GA USE MAIN JAYE GI security@anexomail.com ... SECUITY VAULT MAIN BANYE GA ... IS KE ANDAR FOLDER EK BANYE GA USE MAIN IS KA MAILBOX KE NAAM SE
--   BANYE USE MAIN SIRF IS KI MAILS HOGI AUR KISI NAHI HOGI." ... "HUB YA AWAM DONO KO CONNECTED KERO SQL 900+LINES OLD SQL JODO AUR DUNIYA KI ADVANCE TECHNOLOGY PE LIKHO".
-- WHAT IT IS:
--   V14-11 (LV-12 step a): the doors that carry the lock key or the machine secret (E281 enroll, put, read) are reached over a DIRECT PostgreSQL connection from his
--     server: its own login role attach_vault_engine, TLS 1.3 checked by the database itself (pg_stat_ssl of the very backend), every hello a chained line. Supabase
--     network restrictions cover PostgreSQL connections but NOT the HTTPS APIs (read in the Supabase docs), so once the direct road has proven itself the HTTPS
--     service road loses those three doors BY ITSELF (no hand step); the last step, his network restriction to his server address (LV-12 step b), then closes the
--     direct road to every other machine.
--   V14-16: the engine reports the size of this server and of the backup storage to AD86 (cp.rescale86_report) through ONE wrapper door here.
--   V14-17: when a new backup storage is mounted, the engine copies every stored file to it and proves each one; the database keeps the manifest (one line per file
--     with the SHA-256 of the stored bytes on both sides), refuses a line whose two hashes differ (kept in an exception ledger), checks by ITSELF that the manifest
--     covers every stored file, works out the RFC 9162 root over the manifest and only then reports to AD86 (cp.rescale86_files_report).
--   V14-18: the key copy notices go to security@anexomail.com, and the Hub reads that mailbox as its own folder (only the key copy notices, nothing else).
-- E-SERIES-READ: E281 (attach_vault_enroll281, attach_vault_put281, attach_vault_read281: the three lock doors; the rights pass and the guard), E282 (attach_vault_mth282 and
--   attach_vault_leaf282: the RFC 9162 tree reused for the manifest root; attach_vault_mailto_set282 and attach_vault_mail282: the security mailbox), E279 and E48
--   (org_attachment_blobs: org_id, sha256, size_bytes, rel_path = the stored files), E225 (org_ledger_append225 install line), E269 (rights after the last function),
--   E276 (catalog race helper), E278 (replica mode guarded on a managed database), E280 (row hashes recomputed when written).
-- SCHEMA-FIRST: E281, E282, E48 public.org_attachment_blobs, AD86 cp.rescale86_report(text,text,int,int,int,int,int) and cp.rescale86_files_report(text,int,bigint,text)
--   (called only when present, through dynamic SQL), pg_catalog.pg_stat_ssl (ssl, version, cipher of a backend); new role attach_vault_engine; new tables
--   attach_vault_direct283, attach_vault_direct_policy283, attach_vault_move283, attach_vault_move_miss283 only.
-- ADVANCE-RESEARCH: [K11.1 V14-11] Supabase docs: network restrictions apply to PostgreSQL and the poolers, not to the HTTPS APIs; SSL enforcement and sslmode
--   verify-full with the project root certificate; pg_stat_ssl shows the TLS version and cipher of each backend (PostgreSQL docs), so the database itself proves
--   TLS 1.3 instead of trusting the client. [V14-17] migration validation with manifests and checksums: a manifest per side with the SHA-256 of every file, compare
--   by exact path, an exception ledger, acceptance only on full coverage, never on transfer progress; RFC 9162 Merkle root over the manifest (one number for the
--   whole copy). [V14-16] Hetzner metadata instance id stays the same across a rescale and differs on a new server (cloud-init Hetzner data source).
-- CHECK-FILE: docs/cursor-work/sql/CHECK_E283.sql
-- FUTURE: E283 is never edited after install; a new rule is a new E-file.
-- ONE STATEMENT INSTALL (his 26 Dec 2026 05:15 word): every statement of this file runs in order inside the ONE DO block below,
-- so the install switch and the helpers live for the whole run in every road (Supabase SQL editor, psql, the Hub SQL line).
do $one_e283$
begin
  execute $s0001$select set_config('anexo.e283_install', 'on', false)
$s0001$;
  execute $s0002$-- 0) ACL RACE GUARD (rule 6): every rights, role and RLS statement runs through here and is retried on "tuple concurrently updated".
create or replace function pg_temp.e283_ddl(p_sql text) returns void language plpgsql as $f$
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
  if to_regprocedure('public.attach_vault_read281(uuid,text,text,text)') is null or to_regprocedure('public.attach_vault_mth282(text,bytea[])') is null then
    raise exception 'E283 needs E281 and E282 first; run the SQL line, it runs them in number order';
  end if;
  begin
    if exists (select 1 from pg_event_trigger where evtname = 'attach_vault_ddl283') then execute 'alter event trigger attach_vault_ddl283 disable'; end if;
    if exists (select 1 from pg_event_trigger where evtname = 'attach_vault_ddl283_drop') then execute 'alter event trigger attach_vault_ddl283_drop disable'; end if;
  exception when insufficient_privilege then raise notice 'E283: this role does not own the DDL guard; the install switch is used instead';
  end;
end
$need$
$s0003$;
  execute $s0004$-- 1) THE ENGINE LOGIN ROLE: made here without a password (it can not sign in yet); the server script attvault-db-login.sh gives it a long random password, kept only
--    in a root-only file on his server. It has no right on any table; only the doors below.
do $role$
begin
  perform set_config('anexo.e283_install', 'on', false);
  if not exists (select 1 from pg_roles where rolname = 'attach_vault_engine') then
    perform pg_temp.e283_ddl('create role attach_vault_engine nologin noinherit nosuperuser nocreatedb nocreaterole noreplication');
  end if;
  perform pg_temp.e283_ddl('alter role attach_vault_engine set statement_timeout = ''15s''');
  perform pg_temp.e283_ddl('alter role attach_vault_engine set idle_in_transaction_session_timeout = ''30s''');
  perform pg_temp.e283_ddl('alter role attach_vault_engine set search_path = pg_catalog, public');
  perform pg_temp.e283_ddl('grant usage on schema public to attach_vault_engine');
end
$role$
$s0004$;
  execute $s0005$-- 2) TABLES ------------------------------------------------------------------------------------------------------------------------------------------------------------
-- every hello over the direct road, chained with SHA-256 AND SHA-512; TLS facts read by the database from pg_stat_ssl of the very backend
create table if not exists public.attach_vault_direct283 (
  seq        bigint primary key,
  at         timestamptz not null default now(),
  role_name  text not null,
  ssl        boolean not null,
  tls        text,
  cipher     text,
  client256  text not null,
  outcome    text not null,
  prev256    text,
  prev512    text,
  row256     text not null,
  row512     text not null,
  constraint attach_vault_direct283_outcome check (outcome in ('good', 'refused_no_tls', 'refused_old_tls', 'refused_role')),
  constraint attach_vault_direct283_client  check (client256 ~ '^[0-9a-f]{64}$'),
  constraint attach_vault_direct283_hash    check (row256 ~ '^[0-9a-f]{64}$' and row512 ~ '^[0-9a-f]{128}$' and ((seq = 1) = (prev256 is null)) and ((prev256 is null) = (prev512 is null)))
)
$s0005$;
  execute $s0006$-- one row: is the HTTPS service road already closed for the lock doors (born open; closed BY ITSELF after the direct road proved itself)
create table if not exists public.attach_vault_direct_policy283 (
  id           int primary key default 1,
  need_hellos  int not null default 3,
  window_hours int not null default 24,
  direct_only  boolean not null default false,
  closed_at    timestamptz,
  closed_why   text,
  constraint attach_vault_direct_policy283_one    check (id = 1),
  constraint attach_vault_direct_policy283_limits check (need_hellos between 2 and 20 and window_hours between 1 and 168),
  constraint attach_vault_direct_policy283_closed check (direct_only = (closed_at is not null))
)
$s0006$;
  execute $s0007$insert into public.attach_vault_direct_policy283 (id) values (1) on conflict (id) do nothing
$s0007$;
  execute $s0008$-- the copy manifest of a new backup storage (V14-17): one line per stored file, the SHA-256 of the stored bytes read on the old storage and on the new one
create table if not exists public.attach_vault_move283 (
  to256        text not null,
  org_id       uuid not null,
  sha256       text not null,
  stored256    text not null,
  copied256    text not null,
  bytes        bigint not null,
  at           timestamptz not null default now(),
  primary key (to256, org_id, sha256),
  constraint attach_vault_move283_hex   check (to256 ~ '^[0-9a-f]{64}$' and sha256 ~ '^[0-9a-f]{64}$' and stored256 ~ '^[0-9a-f]{64}$' and copied256 ~ '^[0-9a-f]{64}$'),
  constraint attach_vault_move283_same  check (stored256 = copied256),
  constraint attach_vault_move283_bytes check (bytes >= 0)
)
$s0008$;
  execute $s0009$-- the exception ledger: a file whose two hashes differed, or that could not be read; never deleted, never turned into a manifest line
create table if not exists public.attach_vault_move_miss283 (
  id         bigint generated always as identity primary key,
  to256      text not null check (to256 ~ '^[0-9a-f]{64}$'),
  org_id     uuid not null,
  sha256     text not null check (sha256 ~ '^[0-9a-f]{64}$'),
  reason     text not null,
  at         timestamptz not null default now(),
  constraint attach_vault_move_miss283_reason check (reason in ('hash_differs', 'source_unreadable', 'target_unwritable', 'size_differs', 'not_a_stored_file', 'content_differs'))
)
$s0009$;
  execute $s0010$-- every close of a copy (V14-17) is one chained line: what was covered, the root over the manifest, and what AD86 answered (SHA-256 AND SHA-512)
-- the reason list may only grow; a copy made by an earlier run of this file gets the newest list (the install switch is on)
alter table public.attach_vault_move_miss283 drop constraint if exists attach_vault_move_miss283_reason
$s0010$;
  execute $s0011$alter table public.attach_vault_move_miss283 add constraint attach_vault_move_miss283_reason
  check (reason in ('hash_differs', 'source_unreadable', 'target_unwritable', 'size_differs', 'not_a_stored_file', 'content_differs'))
$s0011$;
  execute $s0012$create table if not exists public.attach_vault_move_close283 (
  seq        bigint primary key,
  at         timestamptz not null default now(),
  to256      text not null,
  done       bigint not null,
  total      bigint not null,
  bytes      bigint not null,
  root256    text not null,
  complete   boolean not null,
  reported   boolean not null,
  prev256    text,
  prev512    text,
  row256     text not null,
  row512     text not null,
  constraint attach_vault_move_close283_hex   check (to256 ~ '^[0-9a-f]{64}$' and root256 ~ '^[0-9a-f]{64}$'),
  constraint attach_vault_move_close283_count check (done >= 0 and total >= 0 and bytes >= 0 and complete = (done >= total)),
  constraint attach_vault_move_close283_hash  check (row256 ~ '^[0-9a-f]{64}$' and row512 ~ '^[0-9a-f]{128}$' and ((seq = 1) = (prev256 is null)) and ((prev256 is null) = (prev512 is null)))
)
$s0012$;
  execute $s0013$-- 3) WALLS ----------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.attach_vault_direct_row283(p_seq bigint, p_at timestamptz, p_role text, p_ssl boolean, p_tls text, p_cipher text, p_client text,
                                                            p_outcome text, p_p256 text, p_p512 text, p_alg text) returns text
language sql immutable set search_path = pg_catalog as $f$
  select encode(case when p_alg = 'sha512' then sha512(convert_to(x, 'UTF8')) else sha256(convert_to(x, 'UTF8')) end, 'hex')
    from (select concat_ws('|', 'anexo-vault-direct-v283', p_seq::text, to_char(p_at at time zone 'UTC', 'YYYY-MM-DD"T"HH24:MI:SS.US"Z"'), p_role, p_ssl::text,
                           coalesce(p_tls, '-'), coalesce(p_cipher, '-'), p_client, p_outcome, coalesce(p_p256, '-'), coalesce(p_p512, '-')) as x) y
$f$
$s0013$;
  execute $s0014$create or replace function public.attach_vault_close_row283(p_seq bigint, p_at timestamptz, p_to text, p_done bigint, p_total bigint, p_bytes bigint, p_root text,
                                                           p_complete boolean, p_reported boolean, p_p256 text, p_p512 text, p_alg text) returns text
language sql immutable set search_path = pg_catalog as $f$
  select encode(case when p_alg = 'sha512' then sha512(convert_to(x, 'UTF8')) else sha256(convert_to(x, 'UTF8')) end, 'hex')
    from (select concat_ws('|', 'anexo-vault-move-close-v283', p_seq::text, to_char(p_at at time zone 'UTC', 'YYYY-MM-DD"T"HH24:MI:SS.US"Z"'), p_to, p_done::text, p_total::text,
                           p_bytes::text, p_root, p_complete::text, p_reported::text, coalesce(p_p256, '-'), coalesce(p_p512, '-')) as x) y
$f$
$s0014$;
  execute $s0015$create or replace function public.attach_vault_wall283() returns trigger language plpgsql set search_path = pg_catalog, public as $f$
declare last public.attach_vault_direct283;
begin
  if tg_op = 'TRUNCATE' then raise exception '% may not be truncated (refused)', tg_table_name using errcode = 'P0E85'; end if;
  if tg_table_name = 'attach_vault_direct_policy283' then
    if tg_op = 'INSERT' and coalesce(current_setting('anexo.e283_install', true), '') = 'on' then return new; end if;
    if tg_op <> 'UPDATE' then raise exception 'attach_vault_direct_policy283: one row, only changed (refused: %)', lower(tg_op) using errcode = 'P0E85'; end if;
    if coalesce(current_setting('anexo.e283_door', true), '') not in ('switch', 'install') then raise exception 'attach_vault_direct_policy283: changed only by its doors (refused)' using errcode = 'P0E85'; end if;
    return new;
  end if;
  if tg_op <> 'INSERT' then raise exception '%: a line is never changed or removed (refused: %)', tg_table_name, lower(tg_op) using errcode = 'P0E85'; end if;
  if coalesce(current_setting('anexo.e283_door', true), '') not in ('direct', 'move') then raise exception '%: written only through its door (refused)', tg_table_name using errcode = 'P0E85'; end if;
  if tg_table_name = 'attach_vault_move_close283' then
    if new.seq <> coalesce((select max(seq) from public.attach_vault_move_close283), 0) + 1
       or new.prev256 is distinct from (select row256 from public.attach_vault_move_close283 order by seq desc limit 1)
       or new.prev512 is distinct from (select row512 from public.attach_vault_move_close283 order by seq desc limit 1)
       or new.row256 <> public.attach_vault_close_row283(new.seq, new.at, new.to256, new.done, new.total, new.bytes, new.root256, new.complete, new.reported, new.prev256, new.prev512, 'sha256')
       or new.row512 <> public.attach_vault_close_row283(new.seq, new.at, new.to256, new.done, new.total, new.bytes, new.root256, new.complete, new.reported, new.prev256, new.prev512, 'sha512') then
      raise exception 'attach_vault_move_close283: the line hashes or the line before are wrong (refused)' using errcode = 'P0E85';
    end if;
  end if;
  if tg_table_name = 'attach_vault_direct283' then
    select * into last from public.attach_vault_direct283 order by seq desc limit 1;
    if new.seq <> coalesce(last.seq, 0) + 1 or new.prev256 is distinct from last.row256 or new.prev512 is distinct from last.row512
       or new.row256 <> public.attach_vault_direct_row283(new.seq, new.at, new.role_name, new.ssl, new.tls, new.cipher, new.client256, new.outcome, new.prev256, new.prev512, 'sha256')
       or new.row512 <> public.attach_vault_direct_row283(new.seq, new.at, new.role_name, new.ssl, new.tls, new.cipher, new.client256, new.outcome, new.prev256, new.prev512, 'sha512') then
      raise exception 'attach_vault_direct283: the line hashes or the line before are wrong (refused)' using errcode = 'P0E85';
    end if;
  end if;
  return new;
end
$f$
$s0015$;
  execute $s0016$do $w$
declare t text;
begin
  perform set_config('anexo.e283_install', 'on', false);
  foreach t in array array['attach_vault_direct283', 'attach_vault_direct_policy283', 'attach_vault_move283', 'attach_vault_move_miss283', 'attach_vault_move_close283'] loop
    if not exists (select 1 from pg_trigger where tgname = t || '_wall' and tgrelid = ('public.' || t)::regclass) then
      execute format('create trigger %I before insert or update or delete on public.%I for each row execute function public.attach_vault_wall283()', t || '_wall', t);
    end if;
    if not exists (select 1 from pg_trigger where tgname = t || '_truncate' and tgrelid = ('public.' || t)::regclass) then
      execute format('create trigger %I before truncate on public.%I for each statement execute function public.attach_vault_wall283()', t || '_truncate', t);
    end if;
    perform pg_temp.e283_ddl(format('alter table public.%I enable always trigger %I', t, t || '_wall'));
    perform pg_temp.e283_ddl(format('alter table public.%I enable always trigger %I', t, t || '_truncate'));
    perform pg_temp.e283_ddl(format('alter table public.%I enable row level security', t));
    perform pg_temp.e283_ddl(format('alter table public.%I force row level security', t));
    if not exists (select 1 from pg_policies where schemaname = 'public' and tablename = t and policyname = t || '_deny') then
      perform pg_temp.e283_ddl(format('create policy %I on public.%I as restrictive for all to anon, authenticated, attach_vault_engine using (false) with check (false)', t || '_deny', t));
    end if;
    if not exists (select 1 from pg_policies where schemaname = 'public' and tablename = t and policyname = t || '_owner') then
      perform pg_temp.e283_ddl(format('create policy %I on public.%I for all to public using (true) with check (true)', t || '_owner', t));
    end if;
  end loop;
end
$w$
$s0016$;
  execute $s0017$-- 4) THE DIRECT ROAD (V14-11) ------------------------------------------------------------------------------------------------------------------------------------------
-- the three doors that carry the lock key or the machine secret
create or replace function public.attach_vault_lock_doors283() returns text[]
language sql immutable set search_path = pg_catalog as $f$
  select array['public.attach_vault_enroll281(text,text)', 'public.attach_vault_put281(uuid,text,text,integer,text,integer,text,text,text,text,text)',
               'public.attach_vault_read281(uuid,text,text,text)']
$f$
$s0017$;
  execute $s0018$-- the doors that WRITE size and copy evidence (V14-16, V14-17): once the direct road is the only road they leave the HTTPS road too, so a leaked HTTPS
-- service key can never forge a rescale or a storage move record (audit of 26 Dec 2026 10:0x, his word "AUDIT KERO AGAR LOOPHOLE HO AUTOFIX KERO")
create or replace function public.attach_vault_evidence_doors283() returns text[]
language sql immutable set search_path = pg_catalog as $f$
  select array['public.attach_vault_size_report283(text,text,integer,integer,integer,integer,integer)', 'public.attach_vault_move_put283(text,jsonb)',
               'public.attach_vault_move_close283(text)']
$f$
$s0018$;
  execute $s0019$-- the TLS facts of the calling backend, read by the database (never told by the client)
create or replace function public.attach_vault_tls283() returns jsonb
language sql stable security definer set search_path = pg_catalog as $f$
  select jsonb_build_object('ssl', coalesce(s.ssl, false), 'version', s.version, 'cipher', s.cipher)
    from (select 1) one left join pg_stat_ssl s on s.pid = pg_backend_pid()
$f$
$s0019$;
  execute $s0020$-- the pure rule: a hello is good only from the engine role, over TLS 1.3, with an AES-256-GCM or ChaCha20 cipher
create or replace function public.attach_vault_hello_rule283(p_role text, p_ssl boolean, p_tls text, p_cipher text) returns text
language sql immutable set search_path = pg_catalog as $f$
  select case when p_role <> 'attach_vault_engine' then 'refused_role'
              when not coalesce(p_ssl, false) then 'refused_no_tls'
              when coalesce(p_tls, '') <> 'TLSv1.3' or coalesce(p_cipher, '') not in ('TLS_AES_256_GCM_SHA384', 'TLS_CHACHA20_POLY1305_SHA256') then 'refused_old_tls'
              else 'good' end
$f$
$s0020$;
  execute $s0021$-- the hello of the engine over the direct road: one chained line; when the road proved itself the switch closes the HTTPS road for the lock doors
create or replace function public.attach_vault_direct_hello283() returns jsonb
language plpgsql security definer set search_path = pg_catalog, public as $f$
declare t jsonb := public.attach_vault_tls283(); last public.attach_vault_direct283; s bigint; at_now timestamptz := clock_timestamp(); outcome text;
        client text := encode(sha256(convert_to(coalesce(host(inet_client_addr()), 'local'), 'UTF8')), 'hex'); sw jsonb;
begin
  outcome := public.attach_vault_hello_rule283(session_user::text, (t ->> 'ssl')::boolean, t ->> 'version', t ->> 'cipher');
  perform pg_advisory_xact_lock(hashtext('attach_vault_direct283'));
  select * into last from public.attach_vault_direct283 order by seq desc limit 1;
  s := coalesce(last.seq, 0) + 1;
  perform set_config('anexo.e283_door', 'direct', true);
  insert into public.attach_vault_direct283 (seq, at, role_name, ssl, tls, cipher, client256, outcome, prev256, prev512, row256, row512)
  values (s, at_now, session_user::text, (t ->> 'ssl')::boolean, t ->> 'version', t ->> 'cipher', client, outcome, last.row256, last.row512,
          public.attach_vault_direct_row283(s, at_now, session_user::text, (t ->> 'ssl')::boolean, t ->> 'version', t ->> 'cipher', client, outcome, last.row256, last.row512, 'sha256'),
          public.attach_vault_direct_row283(s, at_now, session_user::text, (t ->> 'ssl')::boolean, t ->> 'version', t ->> 'cipher', client, outcome, last.row256, last.row512, 'sha512'));
  perform set_config('anexo.e283_door', '', true);
  if outcome <> 'good' then return jsonb_build_object('ok', false, 'refused', outcome); end if;
  sw := public.attach_vault_direct_switch283();
  return jsonb_build_object('ok', true, 'tls', t ->> 'version', 'cipher', t ->> 'cipher', 'direct_only', (sw ->> 'direct_only')::boolean);
end
$f$
$s0021$;
  execute $s0022$-- the switch: after need_hellos good hellos inside the window, the HTTPS service road loses the three lock doors BY ITSELF; it is never opened again by itself
create or replace function public.attach_vault_direct_switch283() returns jsonb
language plpgsql security definer set search_path = pg_catalog, public as $f$
declare p public.attach_vault_direct_policy283; good int; f text;
begin
  select * into p from public.attach_vault_direct_policy283 where id = 1 for update;
  if p.direct_only then
    -- keep it closed: a right given back by hand is taken away again
    if exists (select 1 from pg_roles where rolname = 'service_role') then
      foreach f in array public.attach_vault_lock_doors283() || public.attach_vault_evidence_doors283() loop
        if to_regprocedure(f) is not null and has_function_privilege('service_role', f, 'execute') then execute format('revoke execute on function %s from service_role', f); end if;
      end loop;
    end if;
    return jsonb_build_object('ok', true, 'direct_only', true);
  end if;
  select count(*) into good from public.attach_vault_direct283 where outcome = 'good' and at > clock_timestamp() - make_interval(hours => p.window_hours);
  if good < p.need_hellos then return jsonb_build_object('ok', true, 'direct_only', false, 'good', good, 'need', p.need_hellos); end if;
  foreach f in array public.attach_vault_lock_doors283() || public.attach_vault_evidence_doors283() loop
    execute format('grant execute on function %s to attach_vault_engine', f);
    if exists (select 1 from pg_roles where rolname = 'service_role') then execute format('revoke execute on function %s from service_role', f); end if;
  end loop;
  perform set_config('anexo.e283_door', 'switch', true);
  update public.attach_vault_direct_policy283 set direct_only = true, closed_at = clock_timestamp(),
         closed_why = format('%s good hellos over TLS 1.3 in %s hours: the lock doors left the HTTPS road by themselves', good, p.window_hours) where id = 1;
  perform set_config('anexo.e283_door', '', true);
  if to_regprocedure('public.org_ledger_append225(text,text,jsonb)') is not null then
    execute 'select public.org_ledger_append225($1, $2, $3)' using 'vault.direct283', 'E283', jsonb_build_object('direct_only', true, 'good_hellos', good);
  end if;
  return jsonb_build_object('ok', true, 'direct_only', true, 'switched_now', true);
end
$f$
$s0022$;
  execute $s0023$create or replace function public.attach_vault_direct_verify283() returns jsonb
language plpgsql stable security definer set search_path = pg_catalog, public as $f$
declare r public.attach_vault_direct283; prev public.attach_vault_direct283; n int := 0;
begin
  for r in select * from public.attach_vault_direct283 order by seq loop
    n := n + 1;
    if r.seq <> n or r.prev256 is distinct from prev.row256 or r.prev512 is distinct from prev.row512
       or r.row256 <> public.attach_vault_direct_row283(r.seq, r.at, r.role_name, r.ssl, r.tls, r.cipher, r.client256, r.outcome, r.prev256, r.prev512, 'sha256')
       or r.row512 <> public.attach_vault_direct_row283(r.seq, r.at, r.role_name, r.ssl, r.tls, r.cipher, r.client256, r.outcome, r.prev256, r.prev512, 'sha512') then
      return jsonb_build_object('ok', false, 'broken_at', r.seq);
    end if;
    prev := r;
  end loop;
  return jsonb_build_object('ok', true, 'lines', n);
end
$f$
$s0023$;
  execute $s0024$-- the state of the direct road (numbers only; the Hub may read it)
create or replace function public.attach_vault_direct_state283() returns jsonb
language sql stable security definer set search_path = pg_catalog, public as $f$
  select jsonb_build_object('schema', 'e283.direct.v1',
    'direct_only', p.direct_only, 'closed_at', p.closed_at, 'need_hellos', p.need_hellos, 'window_hours', p.window_hours,
    'good_24h', (select count(*) from public.attach_vault_direct283 where outcome = 'good' and at > now() - interval '24 hours'),
    'refused_24h', (select count(*) from public.attach_vault_direct283 where outcome <> 'good' and at > now() - interval '24 hours'),
    'last_good', (select max(at) from public.attach_vault_direct283 where outcome = 'good'),
    'service_road_has_lock_doors', exists (select 1 from unnest(public.attach_vault_lock_doors283()) f join pg_roles r on r.rolname = 'service_role'
                                            where has_function_privilege('service_role', f, 'execute')),
    'login_ready', exists (select 1 from pg_roles where rolname = 'attach_vault_engine' and rolcanlogin),
    'chain', public.attach_vault_direct_verify283() -> 'ok')
    from public.attach_vault_direct_policy283 p where p.id = 1
$f$
$s0024$;
  execute $s0025$-- the direct road day by day (the last 30 days): good hellos and each refusal reason (numbers only; the Hub may read it)
create or replace function public.attach_vault_direct_days283(p_days int default 30) returns jsonb
language plpgsql stable security definer set search_path = pg_catalog, public as $f$
begin
  if p_days is null or p_days not between 1 and 90 then return jsonb_build_object('ok', false, 'refused', 'days_out_of_range'); end if;
  return jsonb_build_object('ok', true, 'days', p_days,
    'rows', (select coalesce(jsonb_agg(jsonb_build_object('day', d, 'outcome', outcome, 'n', n) order by d, outcome), '[]'::jsonb)
               from (select (at at time zone 'UTC')::date::text as d, outcome, count(*) as n from public.attach_vault_direct283
                      where at > now() - make_interval(days => p_days) group by 1, 2) x),
    'tls', (select coalesce(jsonb_object_agg(coalesce(tls, 'none') || ' ' || coalesce(cipher, '-'), n), '{}'::jsonb)
              from (select tls, cipher, count(*) as n from public.attach_vault_direct283 where at > now() - make_interval(days => p_days) group by 1, 2) y));
end
$f$
$s0025$;
  execute $s0026$-- what the direct road looked like at an earlier time, rebuilt from the chain that only grows (look back for support)
create or replace function public.attach_vault_direct_as_of283(p_at timestamptz) returns jsonb
language plpgsql stable security definer set search_path = pg_catalog, public as $f$
declare p public.attach_vault_direct_policy283;
begin
  if p_at is null or p_at > clock_timestamp() + interval '1 minute' or p_at < now() - interval '400 days' then return jsonb_build_object('ok', false, 'refused', 'time_out_of_range'); end if;
  select * into p from public.attach_vault_direct_policy283 where id = 1;
  return jsonb_build_object('ok', true, 'at', p_at,
    'direct_only', p.direct_only and p.closed_at <= p_at,
    'good_before', (select count(*) from public.attach_vault_direct283 where outcome = 'good' and at <= p_at),
    'good_24h_before', (select count(*) from public.attach_vault_direct283 where outcome = 'good' and at between p_at - interval '24 hours' and p_at),
    'last_good_before', (select max(at) from public.attach_vault_direct283 where outcome = 'good' and at <= p_at));
end
$f$
$s0026$;
  execute $s0027$-- the rule of the switch may be made STRICTER only (more hellos, a shorter window), through this door, dry run first, with its E225 line; never looser
create or replace function public.attach_vault_direct_policy_set283(p_need int, p_window_hours int, p_reason text, p_apply boolean default false) returns jsonb
language plpgsql security definer set search_path = pg_catalog, public as $f$
declare p public.attach_vault_direct_policy283;
begin
  if p_reason is null or length(btrim(p_reason)) not between 10 and 300 then return jsonb_build_object('ok', false, 'refused', 'reason_required'); end if;
  select * into p from public.attach_vault_direct_policy283 where id = 1 for update;
  if p_need is null or p_window_hours is null or p_need not between 2 and 20 or p_window_hours not between 1 and 168 then return jsonb_build_object('ok', false, 'refused', 'out_of_range'); end if;
  if p_need < p.need_hellos or p_window_hours > p.window_hours then return jsonb_build_object('ok', false, 'refused', 'only_stricter'); end if;
  if not p_apply then return jsonb_build_object('ok', true, 'dry_run', true, 'need_hellos', p_need, 'window_hours', p_window_hours); end if;
  perform set_config('anexo.e283_door', 'switch', true);
  update public.attach_vault_direct_policy283 set need_hellos = p_need, window_hours = p_window_hours where id = 1;
  perform set_config('anexo.e283_door', '', true);
  if to_regprocedure('public.org_ledger_append225(text,text,jsonb)') is not null then
    execute 'select public.org_ledger_append225($1, $2, $3)' using 'vault.direct_policy283', 'E283', jsonb_build_object('need_hellos', p_need, 'window_hours', p_window_hours, 'reason', btrim(p_reason));
  end if;
  return jsonb_build_object('ok', true, 'dry_run', false, 'need_hellos', p_need, 'window_hours', p_window_hours);
end
$f$
$s0027$;
  execute $s0028$-- 5) THE SIZE REPORT (V14-16): one wrapper door to AD86, so the engine needs no right in the Hub schema ----------------------------------------------------------------
create or replace function public.attach_vault_size_report283(p_place text, p_identity256 text, p_cores int, p_memory_gb int, p_disk_gb int, p_used_gb int, p_fs_gb int default null)
returns jsonb language plpgsql security definer set search_path = pg_catalog, public as $f$
declare r jsonb;
begin
  if p_place not in ('server', 'storage') or coalesce(p_identity256, '') !~ '^[0-9a-f]{64}$' then return jsonb_build_object('ok', false, 'refused', 'bad_request'); end if;
  if to_regprocedure('cp.rescale86_report(text,text,integer,integer,integer,integer,integer)') is null then return jsonb_build_object('ok', false, 'refused', 'ad86_not_installed'); end if;
  execute 'select cp.rescale86_report($1, $2, $3, $4, $5, $6, $7)' into r using p_place, p_identity256, p_cores, p_memory_gb, p_disk_gb, p_used_gb, p_fs_gb;
  return r;
end
$f$
$s0028$;
  execute $s0029$-- 6) THE COPY TO A NEW BACKUP STORAGE (V14-17) ---------------------------------------------------------------------------------------------------------------------------
-- the next stored files that have no manifest line for this storage yet (keyset paging by org and hash)
create or replace function public.attach_vault_move_list283(p_to256 text, p_after_org uuid default null, p_after_sha text default null, p_limit int default 200)
returns jsonb language plpgsql stable security definer set search_path = pg_catalog, public as $f$
begin
  if coalesce(p_to256, '') !~ '^[0-9a-f]{64}$' then return jsonb_build_object('ok', false, 'refused', 'bad_request'); end if;
  if to_regclass('public.org_attachment_blobs') is null then return jsonb_build_object('ok', true, 'files', '[]'::jsonb, 'total', 0); end if;
  return jsonb_build_object('ok', true,
    'total', (select count(*) from public.org_attachment_blobs),
    'done', (select count(*) from public.attach_vault_move283 where to256 = p_to256),
    'files', (select coalesce(jsonb_agg(jsonb_build_object('org', b.org_id, 'sha256', b.sha256, 'rel_path', b.rel_path, 'size', b.size_bytes) order by b.org_id, b.sha256), '[]'::jsonb)
                from (select * from public.org_attachment_blobs x
                       where (p_after_org is null or (x.org_id, x.sha256) > (p_after_org, coalesce(p_after_sha, '')))
                         and not exists (select 1 from public.attach_vault_move283 m where m.to256 = p_to256 and m.org_id = x.org_id and m.sha256 = x.sha256)
                       order by x.org_id, x.sha256 limit greatest(1, least(coalesce(p_limit, 200), 1000))) b));
end
$f$
$s0029$;
  execute $s0030$-- the engine reports a batch: a line is written only for a real stored file whose two hashes and sizes agree; everything else goes to the exception ledger
create or replace function public.attach_vault_move_put283(p_to256 text, p_rows jsonb) returns jsonb
language plpgsql security definer set search_path = pg_catalog, public as $f$
declare r jsonb; b record; ok_n int := 0; miss_n int := 0; why text;
begin
  if coalesce(p_to256, '') !~ '^[0-9a-f]{64}$' or jsonb_typeof(p_rows) <> 'array' or jsonb_array_length(p_rows) > 1000 then return jsonb_build_object('ok', false, 'refused', 'bad_request'); end if;
  if to_regclass('public.org_attachment_blobs') is null then return jsonb_build_object('ok', false, 'refused', 'no_store'); end if;
  perform pg_advisory_xact_lock(hashtext('attach_vault_move283:' || p_to256));
  for r in select * from jsonb_array_elements(p_rows) loop
    why := null;
    execute 'select org_id, sha256, size_bytes from public.org_attachment_blobs where org_id = $1 and sha256 = $2'
      into b using (r ->> 'org')::uuid, r ->> 'sha256';
    if b.org_id is null then why := 'not_a_stored_file';
    elsif r ->> 'error' in ('source_unreadable', 'target_unwritable') then why := r ->> 'error';
    elsif coalesce(r ->> 'stored256', '') !~ '^[0-9a-f]{64}$' or coalesce(r ->> 'copied256', '') !~ '^[0-9a-f]{64}$' or r ->> 'stored256' <> r ->> 'copied256' then why := 'hash_differs';
    elsif (r ->> 'bytes_source')::bigint is distinct from (r ->> 'bytes_target')::bigint then why := 'size_differs';
    -- the copy on the NEW storage was opened through the shared opener (sealed parts opened, every tag checked) and its plain content must be the
    -- registered file itself: a byte-perfect copy of a damaged file is still refused
    elsif coalesce(r ->> 'opens256', '') <> b.sha256 then why := 'content_differs';
    end if;
    perform set_config('anexo.e283_door', 'move', true);
    if why is null then
      insert into public.attach_vault_move283 (to256, org_id, sha256, stored256, copied256, bytes)
      values (p_to256, b.org_id, b.sha256, r ->> 'stored256', r ->> 'copied256', (r ->> 'bytes_source')::bigint)
      on conflict (to256, org_id, sha256) do nothing;
      ok_n := ok_n + 1;
    else
      insert into public.attach_vault_move_miss283 (to256, org_id, sha256, reason)
      values (p_to256, coalesce((r ->> 'org')::uuid, '00000000-0000-0000-0000-000000000000'::uuid), coalesce(case when r ->> 'sha256' ~ '^[0-9a-f]{64}$' then r ->> 'sha256' end, repeat('0', 64)), why);
      miss_n := miss_n + 1;
    end if;
    perform set_config('anexo.e283_door', '', true);
  end loop;
  return jsonb_build_object('ok', true, 'proven', ok_n, 'exceptions', miss_n);
end
$f$
$s0030$;
  execute $s0031$-- one chained close line (only when something changed since the last close of this storage)
create or replace function public.attach_vault_close_note283(p_to text, p_done bigint, p_total bigint, p_bytes bigint, p_root text, p_complete boolean, p_reported boolean) returns bigint
language plpgsql security definer set search_path = pg_catalog, public as $f$
declare last public.attach_vault_move_close283; same public.attach_vault_move_close283; n bigint; t timestamptz := clock_timestamp();
begin
  perform pg_advisory_xact_lock(hashtext('attach_vault_move_close283'));
  select * into same from public.attach_vault_move_close283 where to256 = p_to order by seq desc limit 1;
  if same.seq is not null and same.root256 = p_root and same.done = p_done and same.total = p_total and same.reported = p_reported then return same.seq; end if;
  select * into last from public.attach_vault_move_close283 order by seq desc limit 1;
  n := coalesce(last.seq, 0) + 1;
  perform set_config('anexo.e283_door', 'move', true);
  insert into public.attach_vault_move_close283 (seq, at, to256, done, total, bytes, root256, complete, reported, prev256, prev512, row256, row512)
  values (n, t, p_to, p_done, p_total, p_bytes, p_root, p_complete, p_reported, last.row256, last.row512,
          public.attach_vault_close_row283(n, t, p_to, p_done, p_total, p_bytes, p_root, p_complete, p_reported, last.row256, last.row512, 'sha256'),
          public.attach_vault_close_row283(n, t, p_to, p_done, p_total, p_bytes, p_root, p_complete, p_reported, last.row256, last.row512, 'sha512'));
  perform set_config('anexo.e283_door', '', true);
  return n;
end
$f$
$s0031$;
  execute $s0032$-- the close chain verifies (SHA-256 AND SHA-512)
create or replace function public.attach_vault_close_verify283() returns jsonb
language plpgsql stable security definer set search_path = pg_catalog, public as $f$
declare r public.attach_vault_move_close283; prev public.attach_vault_move_close283; n int := 0;
begin
  for r in select * from public.attach_vault_move_close283 order by seq loop
    n := n + 1;
    if r.seq <> n or r.prev256 is distinct from prev.row256 or r.prev512 is distinct from prev.row512
       or r.row256 <> public.attach_vault_close_row283(r.seq, r.at, r.to256, r.done, r.total, r.bytes, r.root256, r.complete, r.reported, r.prev256, r.prev512, 'sha256')
       or r.row512 <> public.attach_vault_close_row283(r.seq, r.at, r.to256, r.done, r.total, r.bytes, r.root256, r.complete, r.reported, r.prev256, r.prev512, 'sha512') then
      return jsonb_build_object('ok', false, 'broken_at', r.seq);
    end if;
    prev := r;
  end loop;
  return jsonb_build_object('ok', true, 'lines', n);
end
$f$
$s0032$;
  execute $s0033$-- the manifest leaves of one storage in order (one leaf per stored file: org, key, stored hash, size)
create or replace function public.attach_vault_move_leaves283(p_to256 text) returns bytea[]
language sql stable security definer set search_path = pg_catalog, public as $f$
  select coalesce(array_agg(public.attach_vault_leaf282('sha256', convert_to(m.org_id::text || '|' || m.sha256 || '|' || m.stored256 || '|' || m.bytes::text, 'UTF8'))
                            order by m.org_id, m.sha256), '{}') from public.attach_vault_move283 m where m.to256 = p_to256
$f$
$s0033$;
  execute $s0034$-- RFC 9162 inclusion proof of ONE stored file inside the copy root of a storage (anybody holding the root can check one file without the whole list)
create or replace function public.attach_vault_move_proof283(p_to256 text, p_org uuid, p_sha256 text) returns jsonb
language plpgsql stable security definer set search_path = pg_catalog, public as $f$
declare lv bytea[]; idx int; leaf bytea;
begin
  if coalesce(p_to256, '') !~ '^[0-9a-f]{64}$' or coalesce(p_sha256, '') !~ '^[0-9a-f]{64}$' then return jsonb_build_object('ok', false, 'refused', 'bad_request'); end if;
  lv := public.attach_vault_move_leaves283(p_to256);
  select x.n - 1, public.attach_vault_leaf282('sha256', convert_to(x.org_id::text || '|' || x.sha256 || '|' || x.stored256 || '|' || x.bytes::text, 'UTF8')) into idx, leaf
    from (select m.*, row_number() over (order by m.org_id, m.sha256) as n from public.attach_vault_move283 m where m.to256 = p_to256) x
   where x.org_id = p_org and x.sha256 = p_sha256;
  if idx is null then return jsonb_build_object('ok', false, 'refused', 'not_in_this_copy'); end if;
  return jsonb_build_object('ok', true, 'index', idx, 'size', coalesce(array_length(lv, 1), 0), 'leaf', encode(leaf, 'hex'),
    'root256', encode(public.attach_vault_mth282('sha256', lv), 'hex'),
    'path', (select coalesce(jsonb_agg(encode(p, 'hex') order by o), '[]'::jsonb) from unnest(public.attach_vault_path282('sha256', lv, idx)) with ordinality u(p, o)));
end
$f$
$s0034$;
  execute $s0035$-- the exceptions of a copy that are still open (a file that later got a proven manifest line is resolved, the exception line itself stays for ever)
create or replace function public.attach_vault_move_open_misses283(p_to256 text) returns jsonb
language sql stable security definer set search_path = pg_catalog, public as $f$
  select jsonb_build_object('storage', left(p_to256, 12),
    'open', (select count(*) from public.attach_vault_move_miss283 e where e.to256 = p_to256
              and not exists (select 1 from public.attach_vault_move283 m where m.to256 = e.to256 and m.org_id = e.org_id and m.sha256 = e.sha256)),
    'resolved', (select count(*) from public.attach_vault_move_miss283 e where e.to256 = p_to256
              and exists (select 1 from public.attach_vault_move283 m where m.to256 = e.to256 and m.org_id = e.org_id and m.sha256 = e.sha256)),
    'by_reason', (select coalesce(jsonb_object_agg(reason, n), '{}'::jsonb) from (select reason, count(*) as n from public.attach_vault_move_miss283 where to256 = p_to256 group by 1) r))
$f$
$s0035$;
  execute $s0036$-- the progress of every copy (numbers only; the Hub may read it)
create or replace function public.attach_vault_move_state283() returns jsonb
language sql stable security definer set search_path = pg_catalog, public as $f$
  select jsonb_build_object('schema', 'e283.move.v1',
    'files_total', (select count(*) from public.attach_vault_move283 where false) + coalesce((select reltuples::bigint from pg_class where oid = to_regclass('public.org_attachment_blobs')), 0),
    'copies', (select coalesce(jsonb_agg(jsonb_build_object('storage', left(x.to256, 12), 'done', x.done, 'bytes', x.bytes, 'exceptions', x.miss,
                                                           'last_close', (select jsonb_build_object('complete', c.complete, 'reported', c.reported, 'root_mark', public.attach_vault_mark282(c.root256))
                                                                            from public.attach_vault_move_close283 c where c.to256 = x.to256 order by c.seq desc limit 1)) order by x.to256), '[]'::jsonb)
                 from (select m.to256, count(*) as done, sum(m.bytes) as bytes, (select count(*) from public.attach_vault_move_miss283 e where e.to256 = m.to256) as miss
                         from public.attach_vault_move283 m group by m.to256) x),
    'chain', public.attach_vault_close_verify283() -> 'ok')
$f$
$s0036$;
  execute $s0037$-- the database checks coverage BY ITSELF, works out the RFC 9162 root over the manifest and only then reports to AD86
create or replace function public.attach_vault_move_close283(p_to256 text) returns jsonb
language plpgsql security definer set search_path = pg_catalog, public as $f$
declare total bigint := 0; done bigint; bytes bigint; leaves bytea[]; root text; r jsonb;
begin
  if coalesce(p_to256, '') !~ '^[0-9a-f]{64}$' then return jsonb_build_object('ok', false, 'refused', 'bad_request'); end if;
  if to_regclass('public.org_attachment_blobs') is not null then execute 'select count(*) from public.org_attachment_blobs' into total; end if;
  execute 'select count(*), coalesce(sum(m.bytes), 0) from public.attach_vault_move283 m join public.org_attachment_blobs b on b.org_id = m.org_id and b.sha256 = m.sha256 where m.to256 = $1'
    into done, bytes using p_to256;
  leaves := public.attach_vault_move_leaves283(p_to256);
  root := encode(public.attach_vault_mth282('sha256', leaves), 'hex');
  if done >= total and to_regprocedure('cp.rescale86_files_report(text,integer,bigint,text)') is not null then
    execute 'select cp.rescale86_files_report($1, $2, $3, $4)' into r using p_to256, done::int, bytes, root;
  end if;
  perform public.attach_vault_close_note283(p_to256, done, total, bytes, root, done >= total, coalesce((r ->> 'ok')::boolean, false));
  return jsonb_build_object('ok', true, 'complete', done >= total, 'done', done, 'total', total, 'bytes', bytes, 'root256', root,
                            'reported', coalesce(r, jsonb_build_object('ok', false, 'why', case when done < total then 'not_complete' else 'ad86_not_installed' end)));
end
$f$
$s0037$;
  execute $s0038$-- 7) THE SECURITY MAILBOX (V14-18): notices go to security@anexomail.com; the Hub reads that folder (key copy notices only) --------------------------------------------
create or replace function public.attach_vault_security_box283(p_limit int default 50) returns jsonb
language plpgsql stable security definer set search_path = pg_catalog, public as $f$
-- one envelope {schema, text, sha256, sha512}: `text` is EXACTLY the folder the database hashed, passed on byte for byte by the Control Plane and the Hub,
-- and worked out again by the browser kernel (Rule 52). Plain facts of each notice mail only: never the mail body with its signature lines, never an address list.
declare t text;
begin
  t := jsonb_build_object('schema', 'e283.securitybox.v1', 'mailbox', 'security@anexomail.com', 'folder', 'Attachment key copy',
    'count', (select count(*) from public.attach_vault_mail282),
    'mails', (select coalesce(jsonb_agg(jsonb_build_object('id', m.id, 'notice', m.alert_id, 'level', m.level, 'state', m.state,
                                                           'head_size', m.head_size, 'head_mark', m.head_mark, 'witnessed', m.witnessed,
                                                           'queued_at', to_char(m.queued_at at time zone 'UTC', 'YYYY-MM-DD"T"HH24:MI:SS"Z"'),
                                                           'sent_at', to_char(m.done_at at time zone 'UTC', 'YYYY-MM-DD"T"HH24:MI:SS"Z"'),
                                                           'text256', m.msg256) order by m.id desc), '[]'::jsonb)
                from (select * from public.attach_vault_mail282 order by id desc limit greatest(1, least(coalesce(p_limit, 50), 200))) m))::text;
  return jsonb_build_object('schema', 'e283.securitybox.envelope.v1', 'text', t,
                            'sha256', encode(sha256(convert_to(t, 'UTF8')), 'hex'), 'sha512', encode(sha512(convert_to(t, 'UTF8')), 'hex'));
end
$f$
$s0038$;
  execute $s0039$-- 8) CENSUS, DRIFT, SELF-AUDIT -------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.attach_vault_drift283() returns table (what text, n bigint)
language plpgsql stable security definer set search_path = pg_catalog, public as $f$
begin
  return query
  select 'wall not ENABLE ALWAYS: ' || g.tgname, 1::bigint from pg_trigger g join pg_class c on c.oid = g.tgrelid
   where c.relnamespace = 'public'::regnamespace and c.relname in ('attach_vault_direct283', 'attach_vault_direct_policy283', 'attach_vault_move283', 'attach_vault_move_miss283', 'attach_vault_move_close283')
     and not g.tgisinternal and g.tgenabled <> 'A'
  union all
  select 'row level security not forced: ' || c.relname, 1 from pg_class c
   where c.relnamespace = 'public'::regnamespace and c.relname in ('attach_vault_direct283', 'attach_vault_direct_policy283', 'attach_vault_move283', 'attach_vault_move_miss283', 'attach_vault_move_close283')
     and not (c.relrowsecurity and c.relforcerowsecurity)
  union all
  select 'a client role may run ' || p.proname, 1 from pg_proc p cross join (values ('anon'), ('authenticated')) r(role)
   where p.pronamespace = 'public'::regnamespace and p.proname ~ '^attach_vault_[a-z_0-9]*283$'
     and exists (select 1 from pg_roles where rolname = r.role) and has_function_privilege(r.role, p.oid, 'execute')
  union all
  select 'the engine login role has a table right', 1 where exists (select 1 from pg_class c where c.relnamespace = 'public'::regnamespace and c.relkind = 'r'
     and has_table_privilege('attach_vault_engine', c.oid, 'select,insert,update,delete'))
  union all
  select 'the engine login role is more than a login', 1 where exists (select 1 from pg_roles where rolname = 'attach_vault_engine'
     and (rolsuper or rolcreatedb or rolcreaterole or rolreplication or rolbypassrls))
  union all
  select 'the HTTPS road still has a lock door although the direct road is the only one', 1
   where (select direct_only from public.attach_vault_direct_policy283 where id = 1)
     and exists (select 1 from unnest(public.attach_vault_lock_doors283()) f join pg_roles r on r.rolname = 'service_role' where has_function_privilege('service_role', f, 'execute'))
  union all
  select 'the HTTPS road can still write size or copy evidence although the direct road is the only one', 1
   where (select direct_only from public.attach_vault_direct_policy283 where id = 1)
     and exists (select 1 from unnest(public.attach_vault_evidence_doors283()) f join pg_roles r on r.rolname = 'service_role' where has_function_privilege('service_role', f, 'execute'))  union all
  select 'the direct road chain is broken', 1 where not (public.attach_vault_direct_verify283() ->> 'ok')::boolean
  union all
  select 'the copy close chain is broken', 1 where not (public.attach_vault_close_verify283() ->> 'ok')::boolean
  union all
  select 'the direct road went silent (no good hello for 2 hours) after it became the only road', 1
   where (select direct_only from public.attach_vault_direct_policy283 where id = 1)
     and coalesce((select max(at) from public.attach_vault_direct283 where outcome = 'good'), '-infinity') < now() - interval '2 hours'
  union all
  select 'a manifest line has two different hashes', count(*) from public.attach_vault_move283 where stored256 <> copied256 having count(*) > 0
  union all
  select 'the key copy notices do not go to security@anexomail.com', 1 where not exists (select 1 from public.attach_vault_mailto282 where address = 'security@anexomail.com')
  union all
  select 'the DDL guard is not ENABLE ALWAYS', 1 where exists (select 1 from pg_event_trigger where evtname in ('attach_vault_ddl283', 'attach_vault_ddl283_drop') and evtenabled <> 'A');
end
$f$
$s0039$;
  execute $s0040$create or replace function public.attach_vault_audit283() returns jsonb
language sql stable security definer set search_path = pg_catalog, public as $f$
  select jsonb_build_object('ok', not exists (select 1 from public.attach_vault_drift283()),
                            'drift', (select coalesce(jsonb_agg(jsonb_build_object('what', what, 'n', n)), '[]'::jsonb) from public.attach_vault_drift283()),
                            'direct', public.attach_vault_direct_state283(),
                            'moves', (select coalesce(jsonb_object_agg(to256, n), '{}'::jsonb) from (select left(to256, 12) as to256, count(*) as n from public.attach_vault_move283 group by 1) x),
                            'exceptions', (select count(*) from public.attach_vault_move_miss283))
$f$
$s0040$;
  execute $s0041$-- the numbers of E283 in one answer for the Hub census (no address, no key, no path)
create or replace function public.attach_vault_census283() returns jsonb
language sql stable security definer set search_path = pg_catalog, public as $f$
  select jsonb_build_object('schema', 'e283.census.v1',
    'hellos_good', (select count(*) from public.attach_vault_direct283 where outcome = 'good'),
    'hellos_refused', (select count(*) from public.attach_vault_direct283 where outcome <> 'good'),
    'direct_only', (select direct_only from public.attach_vault_direct_policy283 where id = 1),
    'copies', (select count(distinct to256) from public.attach_vault_move283),
    'files_proven', (select count(*) from public.attach_vault_move283),
    'bytes_proven', (select coalesce(sum(bytes), 0) from public.attach_vault_move283),
    'exceptions', (select count(*) from public.attach_vault_move_miss283),
    'closes', (select count(*) from public.attach_vault_move_close283),
    'security_mailbox', exists (select 1 from public.attach_vault_mailto282 where address = 'security@anexomail.com'))
$f$
$s0041$;
  execute $s0042$comment on function public.attach_vault_direct_hello283() is 'E283 V14-11: the hello of the engine over the direct road; TLS facts read by the database from pg_stat_ssl; one chained line; runs the switch.'
$s0042$;
  execute $s0043$comment on function public.attach_vault_direct_switch283() is 'E283 V14-11: after enough good hellos the HTTPS service road loses the three lock doors by itself; never opened again by itself.'
$s0043$;
  execute $s0044$comment on function public.attach_vault_direct_state283() is 'E283 V14-11: the state of the direct road, numbers only (Hub may read).'
$s0044$;
  execute $s0045$comment on function public.attach_vault_size_report283(text,text,integer,integer,integer,integer,integer) is 'E283 V14-16: the size report of the server or the backup storage, handed to AD86 cp.rescale86_report.'
$s0045$;
  execute $s0046$comment on function public.attach_vault_move_list283(text,uuid,text,integer) is 'E283 V14-17: the stored files still to copy to a new backup storage (keyset paging).'
$s0046$;
  execute $s0047$comment on function public.attach_vault_move_put283(text,jsonb) is 'E283 V14-17: one batch of copied files; a line only when both SHA-256 and both sizes agree; the rest goes to the exception ledger.'
$s0047$;
  execute $s0048$comment on function public.attach_vault_move_close283(text) is 'E283 V14-17: coverage checked by the database, RFC 9162 root over the manifest, then AD86 cp.rescale86_files_report; one chained close line.'
$s0048$;
  execute $s0049$comment on function public.attach_vault_move_proof283(text,uuid,text) is 'E283 V14-17: RFC 9162 inclusion proof of one stored file inside the copy root.'
$s0049$;
  execute $s0050$comment on function public.attach_vault_security_box283(integer) is 'E283 V14-18: the security@anexomail.com folder of the Hub, key copy notices only.'
$s0050$;
  execute $s0051$-- 9) DDL GUARD -------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.attach_vault_guard283() returns event_trigger language plpgsql security definer set search_path = pg_catalog, public as $f$
declare r record;
begin
  if coalesce(current_setting('anexo.e283_install', true), '') = 'on' then return; end if;
  if tg_event = 'sql_drop' then
    for r in select * from pg_event_trigger_dropped_objects() loop
      if r.object_identity ~ 'attach_vault_[a-z_0-9]*283' then
        raise exception 'E283 guard: % may not be dropped (refused)', r.object_identity using errcode = 'P0E85';
      end if;
    end loop;
  elsif exists (select 1 from pg_trigger where tgname ~ '^attach_vault_[a-z_]*283_(wall|truncate)$' and tgenabled <> 'A')
     or exists (select 1 from pg_class where relname ~ '^attach_vault_[a-z_]*283$' and relkind = 'r' and relnamespace = 'public'::regnamespace and not (relrowsecurity and relforcerowsecurity))
     or exists (select 1 from pg_roles r2 where r2.rolname in ('anon', 'authenticated', 'attach_vault_engine') and exists (select 1 from pg_class c where c.relname ~ '^attach_vault_[a-z_]*283$'
                and c.relkind = 'r' and c.relnamespace = 'public'::regnamespace and has_table_privilege(r2.rolname, c.oid, 'select'))) then
    raise exception 'E283 guard: the walls stay ENABLE ALWAYS, row level security stays forced and no client role gets a right (refused)' using errcode = 'P0E85';
  end if;
end
$f$
$s0051$;
  execute $s0052$do $g$
begin
  if not exists (select 1 from pg_event_trigger where evtname = 'attach_vault_ddl283') then
    begin
      create event trigger attach_vault_ddl283 on ddl_command_end when tag in ('ALTER TABLE', 'DROP TRIGGER', 'ALTER TRIGGER', 'GRANT') execute function public.attach_vault_guard283();
    exception when insufficient_privilege then raise notice 'E283: event triggers are not allowed for this role; walls and forced RLS still stand';
    end;
  end if;
  if not exists (select 1 from pg_event_trigger where evtname = 'attach_vault_ddl283_drop') then
    begin
      create event trigger attach_vault_ddl283_drop on sql_drop execute function public.attach_vault_guard283();
    exception when insufficient_privilege then null;
    end;
  end if;
end
$g$
$s0052$;
  execute $s0053$-- 10) RIGHTS (after the last function): no client right; the engine login role gets the doors the engine uses; the HTTPS road keeps its doors until the switch ---------
do $r$
declare f text; engine_doors text[] := array[
  'public.attach_vault_direct_hello283()', 'public.attach_vault_direct_state283()', 'public.attach_vault_size_report283(text,text,integer,integer,integer,integer,integer)',
  'public.attach_vault_move_list283(text,uuid,text,integer)', 'public.attach_vault_move_put283(text,jsonb)', 'public.attach_vault_move_close283(text)', 'public.attach_vault_move_proof283(text,uuid,text)',
  'public.attach_vault_challenge_new281(uuid,text)', 'public.attach_vault_proven281(uuid,text,text,integer,text,text,text)',
  'public.attach_vault_check281(uuid,text,text,text,text,text)', 'public.attach_vault_test_done281(uuid,integer,boolean,text)', 'public.attach_vault_state281()',
  'public.attach_vault_clocks281()', 'public.attach_vault_mail_due282(integer)', 'public.attach_vault_mail_done282(bigint,integer,text,text,text)'];
begin
  perform set_config('anexo.e283_install', 'on', false);
  for f in select p.oid::regprocedure::text from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname ~ '^attach_vault_[a-z_0-9]*283$' loop
    perform pg_temp.e283_ddl(format('revoke all on function %s from public', f));
    if exists (select 1 from pg_roles where rolname = 'anon') then perform pg_temp.e283_ddl(format('revoke all on function %s from anon', f)); end if;
    if exists (select 1 from pg_roles where rolname = 'authenticated') then perform pg_temp.e283_ddl(format('revoke all on function %s from authenticated', f)); end if;
  end loop;
  foreach f in array array['attach_vault_direct283', 'attach_vault_direct_policy283', 'attach_vault_move283', 'attach_vault_move_miss283', 'attach_vault_move_close283'] loop
    perform pg_temp.e283_ddl(format('revoke all on table public.%I from public', f));
    if exists (select 1 from pg_roles where rolname = 'anon') then perform pg_temp.e283_ddl(format('revoke all on table public.%I from anon', f)); end if;
    if exists (select 1 from pg_roles where rolname = 'authenticated') then perform pg_temp.e283_ddl(format('revoke all on table public.%I from authenticated', f)); end if;
    if exists (select 1 from pg_roles where rolname = 'service_role') then perform pg_temp.e283_ddl(format('revoke all on table public.%I from service_role', f)); end if;
    perform pg_temp.e283_ddl(format('revoke all on table public.%I from attach_vault_engine', f));
  end loop;
  foreach f in array engine_doors || public.attach_vault_lock_doors283() loop
    perform pg_temp.e283_ddl(format('grant execute on function %s to attach_vault_engine', f));
  end loop;
  if exists (select 1 from pg_roles where rolname = 'service_role') then
    foreach f in array array['public.attach_vault_move_list283(text,uuid,text,integer)', 'public.attach_vault_direct_state283()', 'public.attach_vault_audit283()'] loop
      perform pg_temp.e283_ddl(format('grant execute on function %s to service_role', f));
    end loop;
    -- the evidence doors stay on the HTTPS road only while the direct road has not proven itself; after that a re-run never gives them back
    foreach f in array public.attach_vault_evidence_doors283() loop
      if coalesce((select direct_only from public.attach_vault_direct_policy283 where id = 1), false) then
        perform pg_temp.e283_ddl(format('revoke execute on function %s from service_role', f));
      else
        perform pg_temp.e283_ddl(format('grant execute on function %s to service_role', f));
      end if;
    end loop;
  end if;
  if exists (select 1 from pg_roles where rolname = 'cp_lookup') then
    perform pg_temp.e283_ddl('grant execute on function public.attach_vault_security_box283(integer) to cp_lookup');
    perform pg_temp.e283_ddl('grant execute on function public.attach_vault_direct_state283() to cp_lookup');
    perform pg_temp.e283_ddl('grant execute on function public.attach_vault_move_state283() to cp_lookup');
    perform pg_temp.e283_ddl('grant execute on function public.attach_vault_direct_days283(integer) to cp_lookup');
    perform pg_temp.e283_ddl('grant execute on function public.attach_vault_direct_as_of283(timestamp with time zone) to cp_lookup');
    perform pg_temp.e283_ddl('grant execute on function public.attach_vault_move_open_misses283(text) to cp_lookup');
    perform pg_temp.e283_ddl('grant execute on function public.attach_vault_census283() to cp_lookup');
  end if;
end
$r$
$s0053$;
  execute $s0054$-- the key copy notices go to the security mailbox (idempotent: only added when missing, through the E282 door, with its E225 line)
do $m$
begin
  if not exists (select 1 from public.attach_vault_mailto282 where address = 'security@anexomail.com') then
    perform public.attach_vault_mailto_set282(array['security@anexomail.com'], null, 'his 26 Dec 2026 06:29 word: the key copy notices go to the security mailbox in the Security Vault', true);
  end if;
end
$m$
$s0054$;
  execute $s0055$-- the guard on again, ENABLE ALWAYS
do $on$
begin
  if exists (select 1 from pg_event_trigger where evtname = 'attach_vault_ddl283') then execute 'alter event trigger attach_vault_ddl283 enable always'; end if;
  if exists (select 1 from pg_event_trigger where evtname = 'attach_vault_ddl283_drop') then execute 'alter event trigger attach_vault_ddl283_drop enable always'; end if;
end
$on$
$s0055$;
  execute $s0056$-- 11) THE INSTALL LINE on the E225 system ledger, once per body of this file
do $i$
declare b text; h256 text; h512 text; seen boolean;
begin
  select string_agg(p.proname || '(' || pg_get_function_identity_arguments(p.oid) || ')' || E'\n' || p.prosrc, E'\n' order by p.proname, p.oid) into b from pg_proc p
   where p.pronamespace = 'public'::regnamespace and p.proname ~ '^attach_vault_[a-z_0-9]*283$';
  h256 := encode(sha256(convert_to(b, 'UTF8')), 'hex');
  h512 := encode(sha512(convert_to(b, 'UTF8')), 'hex');
  if to_regprocedure('public.org_ledger_append225(text,text,jsonb)') is not null and to_regclass('public.org_system_ledger225') is not null then
    execute 'select exists (select 1 from public.org_system_ledger225 where kind = $1 and payload ->> ''body256'' = $2)' into seen using 'vault.direct283', h256;
    if not seen then
      execute 'select public.org_ledger_append225($1, $2, $3)' using 'vault.direct283', 'E283',
        jsonb_build_object('what', 'K11.1 V14-11, V14-16, V14-17, V14-18 (his 26 Dec 2026 06:29 word)', 'body256', h256, 'body512', h512);
    end if;
  end if;
end
$i$
$s0056$;
  execute $s0057$-- 12) SELFTEST (rolled back) ------------------------------------------------------------------------------------------------------------------------------------------------
do $st$
declare facts int := 0; refused int := 0; j jsonb; o text; k int; to1 text := encode(sha256('E283 selftest storage'::bytea), 'hex'); org uuid := gen_random_uuid();
        s1 text := encode(sha256('E283 selftest file one'::bytea), 'hex'); s2 text := encode(sha256('E283 selftest file two'::bytea), 'hex'); has_store boolean;
begin
  perform set_config('anexo.e283_install', 'off', true);
  -- PROPERTY PROOF of the hello rule over every combination
  foreach o in array array['attach_vault_engine', 'service_role', 'postgres'] loop
    if public.attach_vault_hello_rule283(o, true, 'TLSv1.3', 'TLS_AES_256_GCM_SHA384') <> (case when o = 'attach_vault_engine' then 'good' else 'refused_role' end) then raise exception 'E283 selftest: role rule %', o; end if;
    facts := facts + 1;
  end loop;
  if public.attach_vault_hello_rule283('attach_vault_engine', false, null, null) <> 'refused_no_tls' then raise exception 'E283 selftest: no TLS'; end if; facts := facts + 1;
  if public.attach_vault_hello_rule283('attach_vault_engine', true, 'TLSv1.2', 'ECDHE-RSA-AES256-GCM-SHA384') <> 'refused_old_tls' then raise exception 'E283 selftest: TLS 1.2'; end if; facts := facts + 1;
  if public.attach_vault_hello_rule283('attach_vault_engine', true, 'TLSv1.3', 'TLS_AES_128_GCM_SHA256') <> 'refused_old_tls' then raise exception 'E283 selftest: AES-128'; end if; facts := facts + 1;
  if public.attach_vault_hello_rule283('attach_vault_engine', true, 'TLSv1.3', 'TLS_CHACHA20_POLY1305_SHA256') <> 'good' then raise exception 'E283 selftest: ChaCha20'; end if; facts := facts + 1;

  -- a hello from this install session (not the engine role) is refused and still written, chained
  j := public.attach_vault_direct_hello283();
  if (j ->> 'ok')::boolean then raise exception 'E283 selftest: a hello from another role passed %', j; end if; refused := refused + 1;
  if not (public.attach_vault_direct_verify283() ->> 'ok')::boolean then raise exception 'E283 selftest: the direct chain'; end if; facts := facts + 1;
  if (public.attach_vault_direct_state283() ->> 'direct_only')::boolean and not exists (select 1 from public.attach_vault_direct283 where outcome = 'good') then raise exception 'E283 selftest: closed without a good hello'; end if; facts := facts + 1;

  -- the switch closes the HTTPS road for the three lock doors only after enough good hellos (written here as the door would, inside this rolled-back block)
  perform set_config('anexo.e283_door', 'direct', true);
  for i in 1 .. 3 loop
    insert into public.attach_vault_direct283 (seq, at, role_name, ssl, tls, cipher, client256, outcome, prev256, prev512, row256, row512)
    select n, t, 'attach_vault_engine', true, 'TLSv1.3', 'TLS_AES_256_GCM_SHA384', repeat('a', 64), 'good', l.row256, l.row512,
           public.attach_vault_direct_row283(n, t, 'attach_vault_engine', true, 'TLSv1.3', 'TLS_AES_256_GCM_SHA384', repeat('a', 64), 'good', l.row256, l.row512, 'sha256'),
           public.attach_vault_direct_row283(n, t, 'attach_vault_engine', true, 'TLSv1.3', 'TLS_AES_256_GCM_SHA384', repeat('a', 64), 'good', l.row256, l.row512, 'sha512')
      from (select coalesce(max(seq), 0) + 1 as n, clock_timestamp() as t from public.attach_vault_direct283) z
      left join lateral (select row256, row512 from public.attach_vault_direct283 order by seq desc limit 1) l on true;
  end loop;
  perform set_config('anexo.e283_door', '', true);
  j := public.attach_vault_direct_switch283();
  if not (j ->> 'direct_only')::boolean then raise exception 'E283 selftest: the switch did not close %', j; end if; facts := facts + 1;
  if exists (select 1 from pg_roles where rolname = 'service_role') and has_function_privilege('service_role', 'public.attach_vault_read281(uuid,text,text,text)', 'execute') then
    raise exception 'E283 selftest: the HTTPS road still reads the lock';
  end if; facts := facts + 1;
  if not has_function_privilege('attach_vault_engine', 'public.attach_vault_read281(uuid,text,text,text)', 'execute') then raise exception 'E283 selftest: the direct road can not read'; end if; facts := facts + 1;
  if exists (select 1 from pg_roles where rolname = 'service_role') and not has_function_privilege('service_role', 'public.attach_vault_state281()', 'execute') then
    raise exception 'E283 selftest: the switch took a door that carries no lock';
  end if; facts := facts + 1;
  -- a right given back by hand is taken again by the next hello (the switch never opens by itself)
  if exists (select 1 from pg_roles where rolname = 'service_role') then
    execute 'grant execute on function public.attach_vault_read281(uuid,text,text,text) to service_role';
    perform public.attach_vault_direct_switch283();
    if has_function_privilege('service_role', 'public.attach_vault_read281(uuid,text,text,text)', 'execute') then raise exception 'E283 selftest: a hand grant stayed'; end if; refused := refused + 1;
  end if;
  if not (public.attach_vault_direct_verify283() ->> 'ok')::boolean then raise exception 'E283 selftest: the chain after the switch'; end if; facts := facts + 1;

  -- WALLS
  begin update public.attach_vault_direct283 set outcome = 'good' where seq = 1; raise exception 'E283 selftest: no refusal of a changed hello';
  exception when sqlstate 'P0E85' then refused := refused + 1; end;
  begin delete from public.attach_vault_direct283; raise exception 'E283 selftest: no refusal of a removed hello';
  exception when sqlstate 'P0E85' then refused := refused + 1; end;
  begin update public.attach_vault_direct_policy283 set direct_only = false, closed_at = null, closed_why = null; raise exception 'E283 selftest: the switch was opened by hand';
  exception when sqlstate 'P0E85' then refused := refused + 1; end;
  begin truncate public.attach_vault_move283; raise exception 'E283 selftest: no refusal of a truncate';
  exception when sqlstate 'P0E85' then refused := refused + 1; end;
  begin insert into public.attach_vault_move283 (to256, org_id, sha256, stored256, copied256, bytes) values (to1, org, s1, s1, s1, 1); raise exception 'E283 selftest: a manifest line past the door';
  exception when sqlstate 'P0E85' then refused := refused + 1; end;

  -- THE COPY STORY (only where the store table exists): two stored files, one proven, one with a different hash, coverage, then both proven, root, close
  has_store := to_regclass('public.org_attachment_blobs') is not null;
  if has_store then
    execute 'insert into public.org_attachment_blobs (org_id, sha256, size_bytes, rel_path) values ($1, $2, 10, $3), ($1, $4, 20, $5)'
      using org, s1, org::text || '/' || left(s1, 2) || '/' || s1, s2, org::text || '/' || left(s2, 2) || '/' || s2;
    j := public.attach_vault_move_list283(to1, null, null, 1000);
    if not exists (select 1 from jsonb_array_elements(j -> 'files') f where f ->> 'sha256' = s1) then raise exception 'E283 selftest: the list misses a stored file'; end if; facts := facts + 1;
    j := public.attach_vault_move_put283(to1, jsonb_build_array(
           jsonb_build_object('org', org, 'sha256', s1, 'stored256', repeat('1', 64), 'copied256', repeat('1', 64), 'bytes_source', 10, 'bytes_target', 10, 'opens256', s1),
           jsonb_build_object('org', org, 'sha256', s2, 'stored256', repeat('2', 64), 'copied256', repeat('3', 64), 'bytes_source', 20, 'bytes_target', 20, 'opens256', s2),
           jsonb_build_object('org', org, 'sha256', repeat('9', 64), 'stored256', repeat('4', 64), 'copied256', repeat('4', 64), 'bytes_source', 1, 'bytes_target', 1, 'opens256', repeat('9', 64))));
    if (j ->> 'proven')::int <> 1 or (j ->> 'exceptions')::int <> 2 then raise exception 'E283 selftest: the batch %', j; end if; facts := facts + 1;
    refused := refused + 2;
    j := public.attach_vault_move_close283(to1);
    if (j ->> 'complete')::boolean then raise exception 'E283 selftest: closed with a file missing %', j; end if; refused := refused + 1;
    j := public.attach_vault_move_put283(to1, jsonb_build_array(jsonb_build_object('org', org, 'sha256', s2, 'stored256', repeat('2', 64), 'copied256', repeat('2', 64), 'bytes_source', 20, 'bytes_target', 19, 'opens256', s2)));
    if (j ->> 'exceptions')::int <> 1 then raise exception 'E283 selftest: a size difference passed %', j; end if; refused := refused + 1;
    -- a byte-perfect copy whose plain content is not the registered file (damaged before the move) is refused
    j := public.attach_vault_move_put283(to1, jsonb_build_array(jsonb_build_object('org', org, 'sha256', s2, 'stored256', repeat('2', 64), 'copied256', repeat('2', 64), 'bytes_source', 20, 'bytes_target', 20, 'opens256', repeat('e', 64))));
    if (j ->> 'exceptions')::int <> 1 or not exists (select 1 from public.attach_vault_move_miss283 where to256 = to1 and reason = 'content_differs') then raise exception 'E283 selftest: a damaged file passed %', j; end if; refused := refused + 1;
    j := public.attach_vault_move_put283(to1, jsonb_build_array(jsonb_build_object('org', org, 'sha256', s2, 'stored256', repeat('2', 64), 'copied256', repeat('2', 64), 'bytes_source', 20, 'bytes_target', 20, 'opens256', s2)));
    if (j ->> 'proven')::int <> 1 then raise exception 'E283 selftest: the second file %', j; end if; facts := facts + 1;
    -- the other stored files of a real database are not in this story, so coverage is checked against this story's own files
    j := public.attach_vault_move_list283(to1, null, null, 1000);
    if exists (select 1 from jsonb_array_elements(j -> 'files') f where f ->> 'sha256' in (s1, s2)) then raise exception 'E283 selftest: a proven file is still listed'; end if; facts := facts + 1;
    j := public.attach_vault_move_close283(to1);
    if coalesce(j ->> 'root256', '') !~ '^[0-9a-f]{64}$' then raise exception 'E283 selftest: no root %', j; end if; facts := facts + 1;
    if (select count(*) from public.attach_vault_move_miss283 where to256 = to1) <> 4 then raise exception 'E283 selftest: the exception ledger'; end if; facts := facts + 1;
    -- every file of the copy has an inclusion proof that verifies against the root (RFC 9162 2.1.3.2), a foreign file has none
    for k in 1 .. 2 loop
      j := public.attach_vault_move_proof283(to1, org, case k when 1 then s1 else s2 end);
      if not public.attach_vault_incl_ok282('sha256', decode(j ->> 'leaf', 'hex'), (j ->> 'index')::bigint, (j ->> 'size')::bigint, decode(j ->> 'root256', 'hex'),
                                            array(select decode(x, 'hex') from jsonb_array_elements_text(j -> 'path') x)) then
        raise exception 'E283 selftest: inclusion proof of file %', k;
      end if;
      facts := facts + 1;
    end loop;
    if (public.attach_vault_move_proof283(to1, org, repeat('7', 64)) ->> 'refused') <> 'not_in_this_copy' then raise exception 'E283 selftest: a foreign file got a proof'; end if; refused := refused + 1;
    if not (public.attach_vault_close_verify283() ->> 'ok')::boolean or (public.attach_vault_close_verify283() ->> 'lines')::int < 1 then raise exception 'E283 selftest: the close chain'; end if; facts := facts + 1;
    begin update public.attach_vault_move_close283 set done = done + 1; raise exception 'E283 selftest: no refusal of a changed close line';
    exception when sqlstate 'P0E85' then refused := refused + 1; end;
  end if;

  -- THE POLICY DOOR: only stricter, dry run first; the day view and the look back answer
  if (public.attach_vault_direct_policy_set283(2, 24, 'E283 selftest looser rule', false) ->> 'refused') <> 'only_stricter' then raise exception 'E283 selftest: a looser rule passed'; end if; refused := refused + 1;
  if (public.attach_vault_direct_policy_set283(4, 12, 'short', false) ->> 'refused') <> 'reason_required' then raise exception 'E283 selftest: no reason passed'; end if; refused := refused + 1;
  if not (public.attach_vault_direct_policy_set283(4, 12, 'E283 selftest stricter rule', false) ->> 'dry_run')::boolean then raise exception 'E283 selftest: the dry run'; end if; facts := facts + 1;
  if (select need_hellos from public.attach_vault_direct_policy283 where id = 1) <> 3 then raise exception 'E283 selftest: the dry run wrote'; end if; facts := facts + 1;
  if not (public.attach_vault_direct_days283(30) ->> 'ok')::boolean or (public.attach_vault_direct_days283(0) ->> 'refused') <> 'days_out_of_range' then raise exception 'E283 selftest: the day view'; end if; facts := facts + 1;
  if not (public.attach_vault_direct_as_of283(clock_timestamp()) ->> 'direct_only')::boolean then raise exception 'E283 selftest: the look back does not see the switch'; end if; facts := facts + 1;
  if (public.attach_vault_direct_as_of283(now() - interval '1 day') ->> 'direct_only')::boolean then raise exception 'E283 selftest: the look back invents the switch a day early'; end if; facts := facts + 1;
  if has_store and (public.attach_vault_move_open_misses283(to1) ->> 'resolved')::int < 2 then raise exception 'E283 selftest: resolved exceptions %', public.attach_vault_move_open_misses283(to1); end if; facts := facts + 1;

  -- SIZE WRAPPER: refuses a bad identity, answers AD86 (or says it is not installed)
  if public.attach_vault_size_report283('server', 'nothex', 2, 2, 20, 5, null) ->> 'refused' <> 'bad_request' then raise exception 'E283 selftest: size refusal'; end if; refused := refused + 1;
  j := public.attach_vault_size_report283('moon', repeat('a', 64), 2, 2, 20, 5, null);
  if j ->> 'refused' <> 'bad_request' then raise exception 'E283 selftest: unknown place %', j; end if; refused := refused + 1;

  -- THE SECURITY MAILBOX: the notices go to security@anexomail.com and the Hub folder answers only key copy notices
  if not exists (select 1 from public.attach_vault_mailto282 where address = 'security@anexomail.com') then raise exception 'E283 selftest: security mailbox not set'; end if; facts := facts + 1;
  j := public.attach_vault_security_box283(10);
  if j ->> 'sha256' <> encode(sha256(convert_to(j ->> 'text', 'UTF8')), 'hex') or j ->> 'sha512' <> encode(sha512(convert_to(j ->> 'text', 'UTF8')), 'hex') then
    raise exception 'E283 selftest: the folder fingerprints %', j; end if; facts := facts + 1;
  j := (j ->> 'text')::jsonb;
  if j ->> 'mailbox' <> 'security@anexomail.com' or jsonb_typeof(j -> 'mails') <> 'array' or j::text ~ 'signature|BEGIN' then raise exception 'E283 selftest: the security folder %', j; end if; facts := facts + 1;

  -- the engine role is only a login: no table right, no power
  if exists (select 1 from pg_roles where rolname = 'attach_vault_engine' and (rolsuper or rolcreaterole or rolbypassrls)) then raise exception 'E283 selftest: the engine role has power'; end if; facts := facts + 1;
  if exists (select 1 from pg_class c where c.relnamespace = 'public'::regnamespace and c.relname ~ '^attach_vault_' and c.relkind = 'r' and has_table_privilege('attach_vault_engine', c.oid, 'select')) then
    raise exception 'E283 selftest: the engine role reads a table';
  end if; facts := facts + 1;

  if (public.attach_vault_census283() ->> 'security_mailbox')::boolean is not true then raise exception 'E283 selftest: census'; end if; facts := facts + 1;
  if facts < 15 or refused < 12 then raise exception 'E283 selftest: only % facts and % refusals', facts, refused; end if;
  raise notice 'E283 selftest: ALL RULES PASSED (% facts, % refusals; hello rule property proof, the switch, walls, copy story, size wrapper, security mailbox)', facts, refused;
  raise exception 'E283 selftest rollback' using errcode = 'P0E86';
exception when sqlstate 'P0E86' then null;
end
$st$
$s0057$;
  execute $s0058$select set_config('anexo.e283_install', 'off', false)
$s0058$;
end
$one_e283$;
select 'E283 installed in one statement' as result;
