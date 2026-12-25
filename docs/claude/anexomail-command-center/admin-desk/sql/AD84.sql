-- TARGET-DB: AWAM DATABASE (schema cp). NOT the Desk database: scripts/awam-sql.sh runs this file on the awam database; ad-auto.sh and ad-sql-run.sh skip every file with this line.
-- ANEXOMAIL RESOLUTION HUB AD84 v2 (K11.1 ATT-51), 25 Dec 2026 PKT: the Hub's own door to the automatic key copy of the awam attachment vault key (E281).
--   His 25 Dec 2026 19:45 words: "IS MAIN HUB KO SHAMIL KERO ... HUB KO SUPABASE SE DIRECTLY CONNECTED RAKHO AUR SERVER SE AUR MIX NAHI KERNA HAI AWAM KE SAATH"
--   and "(HUB MAIN IS KO DIRECTLY CONNECTED RAKHO THROUGH SUPABASE VAULT)".
--   His 25 Dec 2026 21:20 words on v1: "edit kero sql dunya ka advance sql likho jaldi kero aur awam walay se connect kero yeh sql 800+lines pe hona chaiye hain".
-- CARRIED FORWARD: AD84 v1 (the first door; the same name and signature stay, so the Hub and the installer keep working),
--   AD23 (cp.deliverability: the read-only awam door pattern, SECURITY DEFINER, 5 s statement and 1 s lock timeout, closed signal registry with a runbook),
--   AD82 (cp.movein: counts only over E-series tables, selftest rolled back, CHECK file in checks/), AD21 (role cp_lookup, nologin, EXECUTE on cp doors only, no table right),
--   AD22 and AD31 (the awam proofs the Hub installer prints after the install).
-- SCHEMA-FIRST: E281_attach_vault_copy.sql (public.attach_vault_census281() jsonb, attach_vault_policy281, attach_vault_ledger281, attach_vault_alert281,
--   attach_vault_copy281.proven_at, attach_vault_verify281() jsonb, attach_vault_drift281(), attach_vault_clocks281(), walls ENABLE ALWAYS, forced RLS, RESTRICTIVE deny),
--   E279 (attach_seal_switch279.key_copy_ok, confirmed by E281 through E279's own door), E225 (the awam ledger idea: SHA-256 AND SHA-512 per line).
-- ADVANCE-RESEARCH: [K11.1 ATT-40] Supabase KB "Revoking privileges on Vault has no effect": one SECURITY DEFINER door in its own schema with EXECUTE for one dedicated
--   role is the recommended way to expose facts that depend on the Vault; the Hub role cp_lookup gets counts and states and never a key, a nonce, a proof, a path or a
--   machine fingerprint. PostgreSQL docs (CREATE FUNCTION, volatility): a STABLE function cannot change the database, so the v2 door can never write; v1 called the E281
--   clock check and could open an alert while the Hub only looked (the gap named in the 21:15 reply); v2 computes the same late rules in a pure function instead and the
--   engine alone opens the alerts. RFC 6234 (SHA-256 and SHA-512): every answer carries both hashes of its own body so the Hub can prove what it showed.
-- CHECK-FILE: docs/claude/anexomail-command-center/admin-desk/sql/checks/AD84-check.sql
-- WHAT v2 ADDS (awam code is not touched; E281 is read, never written):
--   1. cp.attach_vault() becomes STABLE and pure read: no clock check, no write, ever. The late rules of E281 are computed by cp.attach_vault_derive84() (IMMUTABLE).
--   2. A signal registry as DATA (cp.attach_vault_signal84): every E281 alert kind plus the computed kinds, each with level, plain label and runbook; a wall keeps it
--      changed only by this install; a PARITY proof checks it against the E281 alert kind constraint, so a new E281 kind can never be silent on the Hub.
--   3. An outcome in a CLOSED list (attention, watch, healthy, not_ready) with the reasons in order.
--   4. cp.attach_vault_history(days), cp.attach_vault_alerts(days), cp.attach_vault_verify() and cp.attach_vault_policy(): counts per day and kind, alerts opened and
--      closed with the median minutes to close, the E281 chain heads, and the seven rules in plain words with their safe limits; no ledger detail ever leaves.
--   4a. cp.attach_vault_explain(key): one signal with its runbook and what is true now; an unknown or malformed key is refused, never guessed.
--   4d. cp.attach_vault_as_of(time): what the Hub would have shown at a past time (bitemporal look back over the append-only ledger and alert times).
--   4c. LEVEL PARITY: the level of every alert kind is read from the live E281 function text; a registry level E281 does not use is drift.
--   4b. The door also gives the read budget of the last 24 hours (the same window as the E281 read door) and the minutes left on a new machine's hold.
--   5. Both SHA-256 AND SHA-512 of every answer body inside the answer.
--   6. An APPEND-ONLY install ledger (cp.attach_vault_install84), chained SHA-256 AND SHA-512, worked out by the database when written, one line per new body.
--   7. Drift census, self-audit, DDL guard (ENABLE ALWAYS), FORCE ROW LEVEL SECURITY with a RESTRICTIVE deny on both new tables, rights after the last function,
--      a catalog race helper for every grant, a SELFTEST with refusals (rolled back), run twice and a reverse test (both in the commit record).

create schema if not exists cp;
do $$ begin if not exists (select 1 from pg_roles where rolname = 'cp_lookup') then create role cp_lookup nologin; end if; end $$;
do $$ begin
  if to_regprocedure('public.attach_vault_census281()') is null or to_regprocedure('public.attach_vault_verify281()') is null
     or to_regclass('public.attach_vault_policy281') is null or to_regclass('public.attach_vault_ledger281') is null then
    raise exception 'AD84 needs E281 on the awam database first (the SQL line of the awam side runs it)';
  end if;
end $$;

-- the install switch: the walls and the DDL guard of this file let changes pass only while this file runs; it is switched off again at the very end
select set_config('anexo.ad84_install', 'on', false);

-- ROOT FIX (his 26 Dec 2026 04:44 word, the AD85 lesson): the DDL guard of the last install is switched off for this run by its owner; section 11 switches it on again ENABLE ALWAYS
do $off$
begin
  if exists (select 1 from pg_event_trigger where evtname = 'attach_vault_ddl84') then execute 'alter event trigger attach_vault_ddl84 disable'; end if;
  if exists (select 1 from pg_event_trigger where evtname = 'attach_vault_ddl84_drop') then execute 'alter event trigger attach_vault_ddl84_drop disable'; end if;
exception when insufficient_privilege then raise notice 'AD84: this role does not own the DDL guard; the install switch is used instead';
end
$off$;

-- catalog race helper (the E275 lesson: a grant can meet "tuple concurrently updated"; wait and try again, any other error is raised at once)
create or replace function pg_temp.ad84_ddl(p_sql text) returns void language plpgsql as $f$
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

-- 1) THE SIGNAL REGISTRY AS DATA --------------------------------------------------------------------------------------------------------------------------
-- source 'alert'   = an E281 alert kind (the row is open in attach_vault_alert281)
-- source 'derived' = computed now by the pure rules below (the engine opens the matching alert on its next round, or the state needs a look)
create table if not exists cp.attach_vault_signal84 (
  key        text primary key,
  source     text not null,
  level      text not null,
  sort       int  not null,
  label      text not null,
  runbook    text not null,
  changed_at timestamptz not null default now(),
  constraint attach_vault_signal84_key     check (key ~ '^[a-z]+\.[a-z]+$'),
  constraint attach_vault_signal84_source  check (source in ('alert', 'derived')),
  constraint attach_vault_signal84_level   check (level in ('info', 'high', 'critical')),
  constraint attach_vault_signal84_sort    check (sort between 1 and 999),
  constraint attach_vault_signal84_label   check (length(btrim(label)) between 8 and 120),
  constraint attach_vault_signal84_runbook check (length(btrim(runbook)) between 20 and 400),
  constraint attach_vault_signal84_words   check (label !~* '(password|secret|token|nonce|private key)' and runbook !~* '(password|secret_hex|key_hex|nonce)')
);
comment on table cp.attach_vault_signal84 is 'AD84 v2: CLOSED signal registry of the Hub key-copy card. Changed only by AD84 itself (wall), checked against the E281 alert kinds (parity).';

-- 2) THE INSTALL LEDGER (APPEND-ONLY, SHA-256 AND SHA-512, worked out by the database when written) ---------------------------------------------------------
create table if not exists cp.attach_vault_install84 (
  seq      bigint primary key,
  at       timestamptz not null default now(),
  body256  text not null,
  body512  text not null,
  prev256  text,
  prev512  text,
  row256   text not null,
  row512   text not null,
  constraint attach_vault_install84_hex  check (body256 ~ '^[0-9a-f]{64}$' and body512 ~ '^[0-9a-f]{128}$' and row256 ~ '^[0-9a-f]{64}$' and row512 ~ '^[0-9a-f]{128}$'),
  constraint attach_vault_install84_prev check ((seq = 1 and prev256 is null and prev512 is null) or (seq > 1 and prev256 ~ '^[0-9a-f]{64}$' and prev512 ~ '^[0-9a-f]{128}$'))
);
comment on table cp.attach_vault_install84 is 'AD84 v2: APPEND-ONLY install ledger, one line per new body of the Hub key-copy doors, chained SHA-256 AND SHA-512.';

create or replace function cp.attach_vault_row84(p_seq bigint, p_at timestamptz, p_b256 text, p_b512 text, p_p256 text, p_p512 text, p_alg text)
returns text language sql immutable set search_path = pg_catalog as $f$
  select case p_alg
    when 'sha256' then encode(sha256(convert_to(concat_ws('|', 'ad84', p_seq, to_char(p_at at time zone 'UTC', 'YYYY-MM-DD"T"HH24:MI:SS.US"Z"'), p_b256, p_b512, coalesce(p_p256, '-'), coalesce(p_p512, '-')), 'UTF8')), 'hex')
    when 'sha512' then encode(sha512(convert_to(concat_ws('|', 'ad84', p_seq, to_char(p_at at time zone 'UTC', 'YYYY-MM-DD"T"HH24:MI:SS.US"Z"'), p_b256, p_b512, coalesce(p_p256, '-'), coalesce(p_p512, '-')), 'UTF8')), 'hex')
  end
$f$;

-- the ledger wall: a new line only while this file runs; its place and both hashes are worked out here (never trusted from the caller); no change, no delete, no truncate
create or replace function cp.attach_vault_install_wall84() returns trigger language plpgsql set search_path = pg_catalog, cp as $f$
declare last cp.attach_vault_install84;
begin
  if tg_op = 'TRUNCATE' then raise exception 'cp.attach_vault_install84 is APPEND-ONLY: no truncate (refused)' using errcode = 'P0A85'; end if;
  if tg_op in ('UPDATE', 'DELETE') then raise exception 'cp.attach_vault_install84 is APPEND-ONLY: no % (refused)', lower(tg_op) using errcode = 'P0A85'; end if;
  if coalesce(current_setting('anexo.ad84_install', true), '') <> 'on' then
    raise exception 'cp.attach_vault_install84: a line is written only by the AD84 install (refused)' using errcode = 'P0A85';
  end if;
  perform pg_advisory_xact_lock(hashtext('cp.attach_vault_install84'));
  select * into last from cp.attach_vault_install84 order by seq desc limit 1 for update;
  new.seq := coalesce(last.seq, 0) + 1;
  new.at := clock_timestamp();
  new.prev256 := last.row256;
  new.prev512 := last.row512;
  new.row256 := cp.attach_vault_row84(new.seq, new.at, new.body256, new.body512, new.prev256, new.prev512, 'sha256');
  new.row512 := cp.attach_vault_row84(new.seq, new.at, new.body256, new.body512, new.prev256, new.prev512, 'sha512');
  return new;
end
$f$;

-- the registry wall: changed only while this file runs
create or replace function cp.attach_vault_signal_wall84() returns trigger language plpgsql set search_path = pg_catalog, cp as $f$
begin
  if tg_op = 'TRUNCATE' then raise exception 'cp.attach_vault_signal84 may not be truncated (refused)' using errcode = 'P0A85'; end if;
  if coalesce(current_setting('anexo.ad84_install', true), '') <> 'on' then
    raise exception 'cp.attach_vault_signal84 is changed only by the AD84 install (refused: %)', lower(tg_op) using errcode = 'P0A85';
  end if;
  if tg_op = 'DELETE' then return old; end if;
  new.changed_at := now();
  return new;
end
$f$;

drop trigger if exists attach_vault_install84_wall on cp.attach_vault_install84;
create trigger attach_vault_install84_wall before insert or update or delete on cp.attach_vault_install84 for each row execute function cp.attach_vault_install_wall84();
drop trigger if exists attach_vault_install84_truncate on cp.attach_vault_install84;
create trigger attach_vault_install84_truncate before truncate on cp.attach_vault_install84 for each statement execute function cp.attach_vault_install_wall84();
drop trigger if exists attach_vault_signal84_wall on cp.attach_vault_signal84;
create trigger attach_vault_signal84_wall before insert or update or delete on cp.attach_vault_signal84 for each row execute function cp.attach_vault_signal_wall84();
drop trigger if exists attach_vault_signal84_truncate on cp.attach_vault_signal84;
create trigger attach_vault_signal84_truncate before truncate on cp.attach_vault_signal84 for each statement execute function cp.attach_vault_signal_wall84();
-- ENABLE ALWAYS: replica mode does not pass a wall
alter table cp.attach_vault_install84 enable always trigger attach_vault_install84_wall;
alter table cp.attach_vault_install84 enable always trigger attach_vault_install84_truncate;
alter table cp.attach_vault_signal84 enable always trigger attach_vault_signal84_wall;
alter table cp.attach_vault_signal84 enable always trigger attach_vault_signal84_truncate;

-- FORCE ROW LEVEL SECURITY with a RESTRICTIVE deny (the E281 way): no client role reads or writes the two tables; the doors read them as their owner
select pg_temp.ad84_ddl('alter table cp.attach_vault_signal84 enable row level security');
select pg_temp.ad84_ddl('alter table cp.attach_vault_signal84 force row level security');
select pg_temp.ad84_ddl('alter table cp.attach_vault_install84 enable row level security');
select pg_temp.ad84_ddl('alter table cp.attach_vault_install84 force row level security');
do $$ begin
  if not exists (select 1 from pg_policies where schemaname = 'cp' and tablename = 'attach_vault_signal84' and policyname = 'attach_vault_signal84_deny') then
    execute 'create policy attach_vault_signal84_deny on cp.attach_vault_signal84 as restrictive for all to public using (false) with check (false)';
  end if;
  if not exists (select 1 from pg_policies where schemaname = 'cp' and tablename = 'attach_vault_install84' and policyname = 'attach_vault_install84_deny') then
    execute 'create policy attach_vault_install84_deny on cp.attach_vault_install84 as restrictive for all to public using (false) with check (false)';
  end if;
end $$;

-- the registry rows (upsert while the install switch is on; the wall refuses every other writer)
insert into cp.attach_vault_signal84 (key, source, level, sort, label, runbook) values
  ('vault.missing',    'alert',   'critical', 10, 'Supabase Vault is not reachable',
     'Check the Supabase project; the engine retries by itself; no key leaves the server meanwhile.'),
  ('copy.missing',     'alert',   'critical', 20, 'No proven sealed copy of the vault key',
     'The engine makes the copy by itself on its next round; watch for copy.proven in the ledger.'),
  ('copy.mismatch',    'alert',   'critical', 30, 'The copy on the Storage Box is not the recorded one',
     'The engine writes a new version and proves it; the old Vault secret goes only after the new copy is proven.'),
  ('test.failed',      'alert',   'critical', 40, 'The monthly open test failed',
     'The lock key did not open the copy in memory; the engine writes a new version.'),
  ('reads.limit',      'alert',   'critical', 50, 'Too many lock key reads in 24 hours',
     'Reads stop until the window passes; look at the ledger lines read.recovery and read.test.'),
  ('check.late',       'alert',   'high',     60, 'The daily hash check is late',
     'The engine machine has not proved itself; look at the server and the engine journal.'),
  ('test.late',        'alert',   'high',     70, 'The monthly open test is late',
     'The engine runs it on its next round; if it stays late, look at the engine journal.'),
  ('machine.enrolled', 'alert',   'high',     80, 'A new engine machine was enrolled',
     'Expected only after the old server died; it becomes usable after the silent hours and the hold.'),
  ('machine.refused',  'alert',   'critical', 45, 'An engine machine or a proof was refused',
     'Someone tried a second machine or a wrong proof; the old machine stays the only one.'),
  ('vault.read',       'alert',   'info',    100, 'The lock key was read',
     'Monthly test (info) or automatic recovery (high); every read is one ledger line.'),
  ('rotate.due',       'alert',   'info',    110, 'The lock key is due for rotation',
     'The engine writes a new version; the old one is retired after the new copy is proven.'),
  ('ledger.broken',    'derived', 'critical', 15, 'The key copy ledger does not verify',
     'A line of the E281 ledger was changed outside its door; keep the database as it is and compare the heads with the last known good heads.'),
  ('switch.mismatch',  'derived', 'critical', 25, 'The sealer switch and the copy disagree',
     'The E279 key-copy switch says confirmed while no proven copy exists, or the other way round; the engine proves a copy again before any sealing.'),
  ('check.overdue',    'derived', 'high',     65, 'The daily hash check is overdue now',
     'Computed from the last check line; the engine opens check.late on its next round; look at the engine journal if it stays.'),
  ('test.overdue',     'derived', 'high',     75, 'The monthly open test is overdue now',
     'Computed from the last test line; the engine opens test.late on its next round.'),
  ('hold.active',      'derived', 'info',     85, 'A new engine machine is waiting out its hold',
     'Normal after a new machine; it can read the lock key only after the silent hours and the hold have passed.'),
  ('rotate.overdue',   'derived', 'info',    115, 'Rotation of the lock key is overdue now',
     'Computed from the date the copy was proven; the engine opens rotate.due and writes a new version.')
on conflict (key) do update set source = excluded.source, level = excluded.level, sort = excluded.sort, label = excluded.label, runbook = excluded.runbook
  where (cp.attach_vault_signal84.source, cp.attach_vault_signal84.level, cp.attach_vault_signal84.sort, cp.attach_vault_signal84.label, cp.attach_vault_signal84.runbook)
        is distinct from (excluded.source, excluded.level, excluded.sort, excluded.label, excluded.runbook);

-- 3) PARITY PROOF: every E281 alert kind has a registry row of source 'alert', and no registry 'alert' row names a kind E281 does not know -----------------------
create or replace function cp.attach_vault_e281_kinds84() returns setof text language sql stable security definer set search_path = pg_catalog as $f$
  select distinct m[1]
    from pg_constraint c, regexp_matches(pg_get_constraintdef(c.oid), '''([a-z]+\.[a-z]+)''', 'g') m
   where c.conrelid = 'public.attach_vault_alert281'::regclass and c.conname = 'attach_vault_alert281_kind'
$f$;

create or replace function cp.attach_vault_parity84() returns table (kind text, in_e281 boolean, in_registry boolean)
language sql stable security definer set search_path = pg_catalog, cp as $f$
  with e as (select k from cp.attach_vault_e281_kinds84() k),
       r as (select key from cp.attach_vault_signal84 where source = 'alert')
  select coalesce(e.k, r.key), e.k is not null, r.key is not null
    from e full join r on r.key = e.k
   where e.k is null or r.key is null
$f$;

-- 3b) LEVEL PARITY: the registry level of every alert kind must be a level E281 itself uses when it opens that kind (read from the live E281 function text,
--     so a later E281 that raises a kind to critical can never be shown smaller on the Hub)
create or replace function cp.attach_vault_e281_levels84() returns table (kind text, levels text[]) language sql stable security definer set search_path = pg_catalog as $f$
  with calls as (
    select m[1] as kind, m[2] as tail
      from pg_proc p, regexp_matches(p.prosrc, 'alert_open281\(''([a-z]+\.[a-z]+)'',([^;]*?)(jsonb_build_object|''\{\}'')', 'g') m
     where p.pronamespace = 'public'::regnamespace and p.proname ~ '^attach_vault_[a-z_]*281$')
  select c.kind, array_agg(distinct l[1] order by l[1])
    from calls c, regexp_matches(c.tail, '(info|high|critical)', 'g') l
   group by c.kind
$f$;

create or replace function cp.attach_vault_level_parity84() returns table (kind text, registry_level text, e281_levels text[])
language sql stable security definer set search_path = pg_catalog, cp as $f$
  select s.key, s.level, e.levels
    from cp.attach_vault_signal84 s left join cp.attach_vault_e281_levels84() e on e.kind = s.key
   where s.source = 'alert' and (e.levels is null or not (s.level = any (e.levels)))
$f$;

-- 4) THE PURE RULES (IMMUTABLE): the same late rules as E281 attach_vault_state281 and attach_vault_clocks281, computed without writing -------------------------
-- p_census = public.attach_vault_census281() (counts and states only)
-- p_policy = the E281 policy row as jsonb (check_hours, test_days, rotate_days)
-- p_extra  = {copy_proven_at, ledger_ok} read by the door
-- returns  = {derived: [keys], outcome, reasons: [plain words in order], clocks: {...}}
create or replace function cp.attach_vault_derive84(p_census jsonb, p_policy jsonb, p_extra jsonb, p_now timestamptz)
returns jsonb language plpgsql immutable set search_path = pg_catalog as $f$
declare
  has_copy   boolean := coalesce((p_census ->> 'copy_current')::boolean, false);
  vault_ok   boolean := coalesce((p_census ->> 'vault_present')::boolean, false);
  ledger_ok  boolean := coalesce((p_extra ->> 'ledger_ok')::boolean, (p_census ->> 'ledger_ok')::boolean, false);
  confirmed  boolean := coalesce((p_census ->> 'key_copy_confirmed')::boolean, false);
  on_hold    boolean := coalesce((p_census ->> 'machine_on_hold')::boolean, false);
  last_check timestamptz := (p_census ->> 'last_check')::timestamptz;
  last_test  timestamptz := (p_census ->> 'last_test')::timestamptz;
  proven_at  timestamptz := (p_extra ->> 'copy_proven_at')::timestamptz;
  ch int := greatest(1, coalesce((p_policy ->> 'check_hours')::int, 24));
  td int := greatest(1, coalesce((p_policy ->> 'test_days')::int, 30));
  rd int := greatest(1, coalesce((p_policy ->> 'rotate_days')::int, 180));
  crit int := coalesce((p_census ->> 'alerts_critical')::int, 0);
  open_n int := coalesce((p_census ->> 'alerts_open')::int, 0);
  derived text[] := '{}';
  reasons text[] := '{}';
  outcome text;
begin
  if not ledger_ok then
    derived := derived || 'ledger.broken'::text; reasons := reasons || 'The key copy ledger does not verify.'::text;
  end if;
  if confirmed <> has_copy then
    derived := derived || 'switch.mismatch'::text; reasons := reasons || 'The sealer switch and the proven copy disagree.'::text;
  end if;
  -- the same rule as clocks281: a check older than twice the check hours is late
  if has_copy and (last_check is null or last_check < p_now - make_interval(hours => ch * 2)) then
    derived := derived || 'check.overdue'::text; reasons := reasons || 'The daily hash check is overdue.'::text;
  end if;
  -- the same rule as state281 test_due
  if has_copy and (last_test is null or last_test < p_now - make_interval(days => td)) then
    derived := derived || 'test.overdue'::text; reasons := reasons || 'The monthly open test is overdue.'::text;
  end if;
  -- the same rule as state281 rotate_due
  if has_copy and proven_at is not null and proven_at < p_now - make_interval(days => rd) then
    derived := derived || 'rotate.overdue'::text; reasons := reasons || 'The lock key rotation is overdue.'::text;
  end if;
  if on_hold then
    derived := derived || 'hold.active'::text; reasons := reasons || 'A new engine machine is waiting out its hold.'::text;
  end if;
  if not vault_ok then reasons := reasons || 'Supabase Vault is not reachable.'::text; end if;
  if crit > 0 then reasons := reasons || (crit::text || ' critical alert(s) are open.'); end if;
  -- CLOSED outcome words
  outcome := case
    when crit > 0 or not ledger_ok or (confirmed <> has_copy) or not vault_ok then 'attention'
    when not has_copy then 'not_ready'
    when open_n > 0 or array_length(derived, 1) is not null then 'watch'
    when confirmed then 'healthy'
    else 'not_ready' end;
  if outcome = 'not_ready' then reasons := reasons || 'No proven copy exists yet; the engine makes it by itself.'::text; end if;
  return jsonb_build_object('derived', to_jsonb(derived), 'outcome', outcome, 'reasons', to_jsonb(reasons),
    'clocks', jsonb_build_object(
      'check_age_hours', case when last_check is null then null else round(extract(epoch from (p_now - last_check)) / 3600.0, 1) end,
      'check_late_after_hours', ch * 2,
      'test_age_days', case when last_test is null then null else round(extract(epoch from (p_now - last_test)) / 86400.0, 1) end,
      'test_late_after_days', td,
      'copy_age_days', case when proven_at is null then null else round(extract(epoch from (p_now - proven_at)) / 86400.0, 1) end,
      'rotate_after_days', rd));
end
$f$;

-- 5) THE DOOR: STABLE, read only, never writes; counts and states only; both hashes of its own body ---------------------------------------------------------
create or replace function cp.attach_vault() returns jsonb
language plpgsql stable security definer set search_path = pg_catalog, pg_temp set statement_timeout = '5s' set lock_timeout = '1s' as $f$
declare
  c jsonb; pol jsonb; extra jsonb; d jsonb; sig jsonb := '[]'::jsonb; body jsonb; r record; v jsonb; t timestamptz := now();
  reads24 bigint; per_day int; usable_from timestamptz;
begin
  c := public.attach_vault_census281();
  -- the read budget of the last 24 hours (the same window and kinds as the E281 read door) and the hold of a new machine, as numbers only
  select count(*) into reads24 from public.attach_vault_ledger281 l where l.kind in ('read.recovery', 'read.test') and l.at > t - interval '24 hours';
  select p.reads_per_day into per_day from public.attach_vault_policy281 p where p.id = 1;
  select min(m.active_from) into usable_from from public.attach_vault_live281() m where not m.usable;
  select jsonb_build_object('check_hours', p.check_hours, 'test_days', p.test_days, 'rotate_days', p.rotate_days, 'reads_per_day', p.reads_per_day,
                            'silent_hours', p.silent_hours, 'hold_minutes', p.hold_minutes)
    into pol from public.attach_vault_policy281 p where p.id = 1;
  v := public.attach_vault_verify281();
  extra := jsonb_build_object('ledger_ok', coalesce((v ->> 'ok')::boolean, false),
                              'copy_proven_at', (select max(x.proven_at) from public.attach_vault_copy281 x where x.state = 'current'));
  d := cp.attach_vault_derive84(c, coalesce(pol, '{}'::jsonb), extra, t);
  -- signals: every open E281 alert and every derived signal, in registry order
  for r in
    select s.key, s.source, s.level, s.label, s.runbook, s.sort,
           ((c -> 'open_kinds') ? s.key) as open_now, ((d -> 'derived') ? s.key) as derived_now
      from cp.attach_vault_signal84 s
     where (c -> 'open_kinds') ? s.key or (d -> 'derived') ? s.key
     order by s.sort
  loop
    sig := sig || jsonb_build_object('key', r.key, 'source', r.source, 'level', r.level, 'label', r.label, 'runbook', r.runbook,
                                     'open', r.open_now, 'derived', r.derived_now);
  end loop;
  -- an open kind without a registry row is still shown, never silent
  for r in select k from jsonb_array_elements_text(coalesce(c -> 'open_kinds', '[]'::jsonb)) k
            where not exists (select 1 from cp.attach_vault_signal84 s where s.key = k) loop
    sig := sig || jsonb_build_object('key', r.k, 'source', 'alert', 'level', 'high', 'label', 'An alert the Hub does not know yet',
                                     'runbook', 'A new E281 alert kind has no registry row; run the Hub SQL line so AD84 learns it.', 'open', true, 'derived', false);
  end loop;
  body := jsonb_build_object(
    'schema', 'ad84.v2',
    'as_of', t,
    'census', c,
    'policy', coalesce(pol, '{}'::jsonb),
    'clocks', d -> 'clocks',
    'signals', sig,
    'outcome', d ->> 'outcome',
    'reasons', d -> 'reasons',
    'ledger', jsonb_build_object('ok', coalesce((v ->> 'ok')::boolean, false), 'lines', coalesce((v ->> 'lines')::bigint, 0), 'broken_at', v -> 'broken_at'),
    'budget', jsonb_build_object('reads_24h', reads24, 'reads_per_day', per_day, 'reads_left', greatest(coalesce(per_day, 0) - reads24, 0)),
    'hold', jsonb_build_object('on_hold', usable_from is not null,
                               'usable_in_minutes', case when usable_from is null then null else greatest(0, ceil(extract(epoch from (usable_from - t)) / 60.0))::int end));
  return body || jsonb_build_object(
    'answer_sha256', encode(sha256(convert_to(body::text, 'UTF8')), 'hex'),
    'answer_sha512', encode(sha512(convert_to(body::text, 'UTF8')), 'hex'));
end
$f$;
comment on function cp.attach_vault() is 'AD84 v2 (K11.1 ATT-51): the Hub door to the automatic attachment key copy (E281). STABLE, read only, COUNTS AND STATES ONLY, both hashes of its own body.';

-- 6) HISTORY: counts per day and ledger kind, never a detail; 1 to 90 days ------------------------------------------------------------------------------------
create or replace function cp.attach_vault_history(p_days int default 30) returns jsonb
language plpgsql stable security definer set search_path = pg_catalog, pg_temp set statement_timeout = '5s' set lock_timeout = '1s' as $f$
declare rws jsonb;
begin
  if p_days is null or p_days < 1 or p_days > 90 then
    raise exception 'AD84: history is given for 1 to 90 days (refused: %)', p_days using errcode = '22023';
  end if;
  select coalesce(jsonb_agg(jsonb_build_object('day', x.d, 'kind', x.kind, 'n', x.n) order by x.d, x.kind), '[]'::jsonb) into rws
    from (select (l.at at time zone 'UTC')::date as d, l.kind, count(*) as n
            from public.attach_vault_ledger281 l
           where l.at > now() - make_interval(days => p_days)
           group by 1, 2) x;
  return jsonb_build_object('schema', 'ad84.v2', 'as_of', now(), 'days', p_days, 'rows', rws);
end
$f$;

-- 7) VERIFY: the E281 chain as the Hub sees it (ok, lines, heads); the heads are hashes, never a secret -------------------------------------------------------
create or replace function cp.attach_vault_verify() returns jsonb
language plpgsql stable security definer set search_path = pg_catalog, pg_temp set statement_timeout = '5s' set lock_timeout = '1s' as $f$
declare v jsonb := public.attach_vault_verify281();
begin
  return jsonb_build_object('schema', 'ad84.v2', 'as_of', now(),
    'ok', coalesce((v ->> 'ok')::boolean, false), 'lines', v -> 'lines', 'broken_at', v -> 'broken_at', 'why', v -> 'why',
    'head256', v -> 'head256', 'head512', v -> 'head512');
end
$f$;

-- 7b) THE RULES IN PLAIN WORDS: every E281 policy value with what it means and its safe limits (read from the E281 constraint itself) ---------------------------
create or replace function cp.attach_vault_policy() returns jsonb
language plpgsql stable security definer set search_path = pg_catalog, pg_temp set statement_timeout = '5s' set lock_timeout = '1s' as $f$
declare p record; limits text;
begin
  select * into p from public.attach_vault_policy281 where id = 1;
  select pg_get_constraintdef(c.oid) into limits from pg_constraint c
   where c.conrelid = 'public.attach_vault_policy281'::regclass and c.conname = 'attach_vault_policy281_safe';
  return jsonb_build_object('schema', 'ad84.v2', 'as_of', now(), 'changed_at', p.changed_at, 'safe_limits', limits,
    'rules', jsonb_build_array(
      jsonb_build_object('rule', 'silent_hours', 'value', p.silent_hours, 'means', 'A new engine machine is refused while the old one has proved itself within this many hours.'),
      jsonb_build_object('rule', 'hold_minutes', 'value', p.hold_minutes, 'means', 'After the silent hours a new machine waits this many minutes before it may read; the Hub is told at once.'),
      jsonb_build_object('rule', 'check_hours', 'value', p.check_hours, 'means', 'The engine checks both hashes of the copy this often; twice this time without a check is late.'),
      jsonb_build_object('rule', 'test_days', 'value', p.test_days, 'means', 'The engine opens the copy in memory this often to prove it still works.'),
      jsonb_build_object('rule', 'rotate_days', 'value', p.rotate_days, 'means', 'After this many days the lock key is renewed; the old copy goes only after the new one is proven.'),
      jsonb_build_object('rule', 'challenge_seconds', 'value', p.challenge_seconds, 'means', 'A one-time question for the engine machine lasts this many seconds and is spent once.'),
      jsonb_build_object('rule', 'reads_per_day', 'value', p.reads_per_day, 'means', 'At most this many lock key reads in 24 hours; more are refused and the Hub is told.')));
end
$f$;

-- 7c) ALERT HISTORY: per day and kind how many alerts opened and closed, how many stay open, and the median minutes to close (counts and minutes only) --------------
create or replace function cp.attach_vault_alerts(p_days int default 30) returns jsonb
language plpgsql stable security definer set search_path = pg_catalog, pg_temp set statement_timeout = '5s' set lock_timeout = '1s' as $f$
declare rws jsonb; open_now jsonb;
begin
  if p_days is null or p_days < 1 or p_days > 90 then
    raise exception 'AD84: alert history is given for 1 to 90 days (refused: %)', p_days using errcode = '22023';
  end if;
  select coalesce(jsonb_agg(jsonb_build_object('day', x.d, 'kind', x.kind, 'level', x.level, 'opened', x.opened, 'closed', x.closed,
                                               'median_minutes_to_close', x.med) order by x.d, x.kind), '[]'::jsonb) into rws
    from (select (a.opened_at at time zone 'UTC')::date as d, a.kind, a.level, count(*) as opened, count(a.closed_at) as closed,
                 round((percentile_cont(0.5) within group (order by extract(epoch from (a.closed_at - a.opened_at)) / 60.0)
                        filter (where a.closed_at is not null))::numeric, 1) as med
            from public.attach_vault_alert281 a
           where a.opened_at > now() - make_interval(days => p_days)
           group by 1, 2, 3) x;
  select coalesce(jsonb_object_agg(y.level, y.n), '{}'::jsonb) into open_now
    from (select a.level, count(*) as n from public.attach_vault_alert281 a where a.closed_at is null group by 1) y;
  return jsonb_build_object('schema', 'ad84.v2', 'as_of', now(), 'days', p_days, 'open_by_level', open_now, 'rows', rws);
end
$f$;

-- 7d) EXPLAIN ONE SIGNAL: the registry row of one key with what is true now (open alert count, derived now); an unknown key is refused, never guessed --------
create or replace function cp.attach_vault_explain(p_key text) returns jsonb
language plpgsql stable security definer set search_path = pg_catalog, pg_temp set statement_timeout = '5s' set lock_timeout = '1s' as $f$
declare s record; d jsonb; open_n bigint; first_open timestamptz;
begin
  if p_key is null or p_key !~ '^[a-z]+\.[a-z]+$' then
    raise exception 'AD84: a signal key looks like word.word (refused)' using errcode = '22023';
  end if;
  select * into s from cp.attach_vault_signal84 where key = p_key;
  if not found then raise exception 'AD84: no signal % in the registry (refused)', p_key using errcode = '22023'; end if;
  select count(*), min(a.opened_at) into open_n, first_open from public.attach_vault_alert281 a where a.kind = p_key and a.closed_at is null;
  d := cp.attach_vault() -> 'signals';
  return jsonb_build_object('schema', 'ad84.v2', 'as_of', now(), 'key', s.key, 'source', s.source, 'level', s.level, 'label', s.label, 'runbook', s.runbook,
    'open_alerts', open_n, 'open_since', first_open,
    'shown_now', exists (select 1 from jsonb_array_elements(coalesce(d, '[]'::jsonb)) x where x ->> 'key' = p_key));
end
$f$;

-- 7e) AS OF A PAST TIME (bitemporal look back): what the Hub would have shown at p_at, rebuilt from the append-only E281 ledger, the copy dates and the alert
--     open and close times; facts that have no history (the Vault being reachable, a machine hold) are named as not rebuilt, never invented
create or replace function cp.attach_vault_as_of(p_at timestamptz) returns jsonb
language plpgsql stable security definer set search_path = pg_catalog, pg_temp set statement_timeout = '5s' set lock_timeout = '1s' as $f$
declare c jsonb; pol jsonb; d jsonb; cur record; crit bigint; open_n bigint; kinds jsonb; lc timestamptz; lt timestamptz; conf boolean; v jsonb;
begin
  if p_at is null or p_at > now() or p_at < now() - interval '400 days' then
    raise exception 'AD84: as of is given for a time in the last 400 days (refused: %)', p_at using errcode = '22023';
  end if;
  select x.version, x.proven_at into cur from public.attach_vault_copy281 x
   where x.proven_at is not null and x.proven_at <= p_at and (x.retired_at is null or x.retired_at > p_at)
   order by x.proven_at desc limit 1;
  select max(l.at) filter (where l.kind = 'check.daily'), max(l.at) filter (where l.kind = 'test.monthly'), bool_or(l.kind = 'switch.confirm')
    into lc, lt, conf from public.attach_vault_ledger281 l where l.at <= p_at;
  select count(*) filter (where a.level = 'critical'), count(*), coalesce(jsonb_agg(distinct a.kind), '[]'::jsonb)
    into crit, open_n, kinds from public.attach_vault_alert281 a where a.opened_at <= p_at and (a.closed_at is null or a.closed_at > p_at);
  select jsonb_build_object('check_hours', p.check_hours, 'test_days', p.test_days, 'rotate_days', p.rotate_days) into pol from public.attach_vault_policy281 p where p.id = 1;
  v := public.attach_vault_verify281();
  c := jsonb_build_object('copy_current', cur.version is not null, 'copy_version', cur.version, 'vault_present', public.attach_vault_present281(),
                          'key_copy_confirmed', coalesce(conf, false) and cur.version is not null,
                          'last_check', lc, 'last_test', lt, 'alerts_critical', crit, 'alerts_open', open_n, 'open_kinds', kinds, 'machine_on_hold', false);
  d := cp.attach_vault_derive84(c, coalesce(pol, '{}'::jsonb), jsonb_build_object('ledger_ok', coalesce((v ->> 'ok')::boolean, false), 'copy_proven_at', cur.proven_at), p_at);
  return jsonb_build_object('schema', 'ad84.v2', 'as_of', p_at, 'asked_at', now(), 'census', c, 'outcome', d ->> 'outcome', 'reasons', d -> 'reasons',
                            'derived', d -> 'derived', 'clocks', d -> 'clocks', 'not_rebuilt', jsonb_build_array('vault_present (shown as now)', 'machine hold'));
end
$f$;

-- 8) VERIFY OF THE AD84 INSTALL LEDGER ------------------------------------------------------------------------------------------------------------------------
create or replace function cp.attach_vault_install_verify84() returns jsonb language plpgsql stable security definer set search_path = pg_catalog, cp as $f$
declare r record; p256 text; p512 text; n bigint := 0;
begin
  for r in select * from cp.attach_vault_install84 order by seq loop
    n := n + 1;
    if r.seq <> n or r.prev256 is distinct from p256 or r.prev512 is distinct from p512 then
      return jsonb_build_object('ok', false, 'broken_at', r.seq, 'why', 'order');
    end if;
    if r.row256 <> cp.attach_vault_row84(r.seq, r.at, r.body256, r.body512, r.prev256, r.prev512, 'sha256') then
      return jsonb_build_object('ok', false, 'broken_at', r.seq, 'why', 'sha256');
    end if;
    if r.row512 <> cp.attach_vault_row84(r.seq, r.at, r.body256, r.body512, r.prev256, r.prev512, 'sha512') then
      return jsonb_build_object('ok', false, 'broken_at', r.seq, 'why', 'sha512');
    end if;
    p256 := r.row256; p512 := r.row512;
  end loop;
  return jsonb_build_object('ok', true, 'lines', n, 'head256', p256, 'head512', p512);
end
$f$;

-- the body of the Hub doors as one text (name and source of every cp.attach_vault function), for the install line
create or replace function cp.attach_vault_body84() returns text language sql stable security definer set search_path = pg_catalog as $f$
  select string_agg(p.proname || ':' || p.prosrc, E'\n' order by p.proname, p.oid)
    from pg_proc p where p.pronamespace = 'cp'::regnamespace and p.proname like 'attach\_vault%'
$f$;

-- 9) DRIFT CENSUS: every way the Hub door could become unsafe, counted ----------------------------------------------------------------------------------------
create or replace function cp.attach_vault_drift84() returns table (what text, n bigint) language plpgsql stable security definer set search_path = pg_catalog, cp as $f$
declare c bigint; x text;
        doors text[] := array['cp.attach_vault()', 'cp.attach_vault_history(integer)', 'cp.attach_vault_verify()', 'cp.attach_vault_policy()', 'cp.attach_vault_alerts(integer)', 'cp.attach_vault_explain(text)', 'cp.attach_vault_as_of(timestamp with time zone)'];
        inner_fns text[] := array['cp.attach_vault_derive84(jsonb,jsonb,jsonb,timestamp with time zone)', 'cp.attach_vault_parity84()', 'cp.attach_vault_e281_kinds84()',
                                  'cp.attach_vault_drift84()', 'cp.attach_vault_audit84()', 'cp.attach_vault_install_verify84()', 'cp.attach_vault_body84()',
                                  'cp.attach_vault_e281_levels84()', 'cp.attach_vault_level_parity84()',
                                  'cp.attach_vault_row84(bigint,timestamp with time zone,text,text,text,text,text)'];
begin
  foreach x in array doors loop
    if to_regprocedure(x) is null then what := 'door_missing:' || x; n := 1; return next; continue; end if;
    if not exists (select 1 from pg_proc where oid = to_regprocedure(x) and prosecdef) then what := 'door_not_definer:' || x; n := 1; return next; end if;
    if not exists (select 1 from pg_proc where oid = to_regprocedure(x) and provolatile = 's') then what := 'door_not_stable:' || x; n := 1; return next; end if;
    if not exists (select 1 from pg_proc p, unnest(p.proconfig) g where p.oid = to_regprocedure(x) and g like 'search_path=%') then what := 'door_search_path:' || x; n := 1; return next; end if;
    if has_function_privilege('public', to_regprocedure(x), 'EXECUTE') then what := 'door_public:' || x; n := 1; return next; end if;
    if exists (select 1 from pg_roles where rolname = 'anon') and has_function_privilege('anon', to_regprocedure(x), 'EXECUTE') then what := 'door_anon:' || x; n := 1; return next; end if;
    if exists (select 1 from pg_roles where rolname = 'authenticated') and has_function_privilege('authenticated', to_regprocedure(x), 'EXECUTE') then what := 'door_authenticated:' || x; n := 1; return next; end if;
    if not has_function_privilege('cp_lookup', to_regprocedure(x), 'EXECUTE') then what := 'door_hub_missing:' || x; n := 1; return next; end if;
  end loop;
  foreach x in array inner_fns loop
    if to_regprocedure(x) is not null and has_function_privilege('cp_lookup', to_regprocedure(x), 'EXECUTE') then what := 'inner_open_to_hub:' || x; n := 1; return next; end if;
    if to_regprocedure(x) is not null and has_function_privilege('public', to_regprocedure(x), 'EXECUTE') then what := 'inner_public:' || x; n := 1; return next; end if;
  end loop;
  -- the door never writes: no clock check, no insert, no update, no delete in its source
  if exists (select 1 from pg_proc where oid = 'cp.attach_vault()'::regprocedure and prosrc ~* '(clocks281|\minsert\M|\mupdate\M|\mdelete\M|alert_open281)') then
    what := 'door_writes'; n := 1; return next;
  end if;
  select count(*) into c from cp.attach_vault_parity84();
  if c > 0 then what := 'registry_parity'; n := c; return next; end if;
  select count(*) into c from cp.attach_vault_level_parity84();
  if c > 0 then what := 'level_parity'; n := c; return next; end if;
  select count(*) into c from pg_trigger where tgrelid in ('cp.attach_vault_signal84'::regclass, 'cp.attach_vault_install84'::regclass) and not tgisinternal and tgenabled <> 'A';
  if c > 0 then what := 'wall_not_always'; n := c; return next; end if;
  select count(*) into c from pg_trigger where tgrelid in ('cp.attach_vault_signal84'::regclass, 'cp.attach_vault_install84'::regclass) and not tgisinternal;
  if c <> 4 then what := 'wall_missing'; n := abs(4 - c); return next; end if;
  select count(*) into c from pg_class where oid in ('cp.attach_vault_signal84'::regclass, 'cp.attach_vault_install84'::regclass) and not (relrowsecurity and relforcerowsecurity);
  if c > 0 then what := 'rls_not_forced'; n := c; return next; end if;
  select count(*) into c from pg_policies where schemaname = 'cp' and tablename in ('attach_vault_signal84', 'attach_vault_install84') and permissive = 'RESTRICTIVE';
  if c < 2 then what := 'restrictive_missing'; n := 2 - c; return next; end if;
  select count(*) into c from pg_roles r2 cross join (values ('cp.attach_vault_signal84'), ('cp.attach_vault_install84')) t(tbl)
   where r2.rolname in ('cp_lookup', 'anon', 'authenticated') and has_table_privilege(r2.rolname, t.tbl, 'SELECT,INSERT,UPDATE,DELETE');
  if c > 0 then what := 'table_right_open'; n := c; return next; end if;
  if not (cp.attach_vault_install_verify84() ->> 'ok')::boolean then what := 'install_chain_broken'; n := 1; return next; end if;
  if not exists (select 1 from cp.attach_vault_install84 where body256 = encode(sha256(convert_to(cp.attach_vault_body84(), 'UTF8')), 'hex')) then
    what := 'install_line_missing'; n := 1; return next;
  end if;
  -- parity with the E281 late rule: the clock check must still say "twice the check hours" (otherwise the derived signal would differ from the alert)
  if not exists (select 1 from pg_proc where oid = 'public.attach_vault_clocks281()'::regprocedure and prosrc like '%check_hours * 2%') then
    what := 'e281_clock_rule_changed'; n := 1; return next;
  end if;
  select count(*) into c from public.attach_vault_drift281();
  if c > 0 then what := 'e281_drift'; n := c; return next; end if;
  if exists (select 1 from pg_event_trigger where evtname in ('attach_vault_ddl84', 'attach_vault_ddl84_drop') and evtenabled <> 'A') then
    what := 'guard_not_always'; n := 1; return next;
  end if;
end
$f$;

-- 10) SELF-AUDIT ----------------------------------------------------------------------------------------------------------------------------------------------
create or replace function cp.attach_vault_audit84() returns jsonb language sql stable security definer set search_path = pg_catalog, cp as $f$
  select jsonb_build_object(
    'ok', not exists (select 1 from cp.attach_vault_drift84()),
    'drift', coalesce((select jsonb_agg(jsonb_build_object('what', what, 'n', n)) from cp.attach_vault_drift84()), '[]'::jsonb),
    'registry_rows', (select count(*) from cp.attach_vault_signal84),
    'alert_rows', (select count(*) from cp.attach_vault_signal84 where source = 'alert'),
    'derived_rows', (select count(*) from cp.attach_vault_signal84 where source = 'derived'),
    'install', cp.attach_vault_install_verify84())
$f$;

-- 11) DDL GUARD (ENABLE ALWAYS): the Hub doors, the registry, the ledger, their walls and forced RLS can not be dropped, replaced or opened outside this install -------
create or replace function cp.attach_vault_guard84() returns event_trigger language plpgsql security definer set search_path = pg_catalog, cp as $f$
declare r record;
begin
  if coalesce(current_setting('anexo.ad84_install', true), '') = 'on' then return; end if;
  if tg_event = 'sql_drop' then
    for r in select * from pg_event_trigger_dropped_objects() loop
      if r.object_identity ~ '^cp\.attach_vault' then
        raise exception 'AD84 guard: % may not be dropped outside the AD84 install (refused)', r.object_identity using errcode = 'P0A85';
      end if;
    end loop;
    return;
  end if;
  for r in select * from pg_event_trigger_ddl_commands() loop
    if r.command_tag in ('CREATE FUNCTION', 'ALTER FUNCTION') and coalesce(r.object_identity, '') ~ '^cp\.attach_vault' then
      raise exception 'AD84 guard: % may be changed only by the AD84 install (refused)', r.object_identity using errcode = 'P0A85';
    end if;
  end loop;
  if to_regclass('cp.attach_vault_signal84') is null or to_regclass('cp.attach_vault_install84') is null then return; end if;
  if exists (select 1 from pg_trigger where tgrelid in ('cp.attach_vault_signal84'::regclass, 'cp.attach_vault_install84'::regclass) and not tgisinternal and tgenabled <> 'A')
     or exists (select 1 from pg_class where oid in ('cp.attach_vault_signal84'::regclass, 'cp.attach_vault_install84'::regclass) and not (relrowsecurity and relforcerowsecurity))
     or exists (select 1 from pg_roles r2 where r2.rolname in ('cp_lookup', 'anon', 'authenticated')
                and (has_table_privilege(r2.rolname, 'cp.attach_vault_signal84', 'SELECT,INSERT,UPDATE,DELETE')
                     or has_table_privilege(r2.rolname, 'cp.attach_vault_install84', 'SELECT,INSERT,UPDATE,DELETE')))
     or (to_regprocedure('cp.attach_vault()') is not null and has_function_privilege('public', 'cp.attach_vault()', 'EXECUTE')) then
    raise exception 'AD84 guard: the walls stay ENABLE ALWAYS, row level security stays forced, no table right and no PUBLIC door (refused)' using errcode = 'P0A85';
  end if;
end
$f$;

do $g$
begin
  if not exists (select 1 from pg_event_trigger where evtname = 'attach_vault_ddl84') then
    begin
      create event trigger attach_vault_ddl84 on ddl_command_end
        when tag in ('ALTER TABLE', 'DROP TRIGGER', 'ALTER TRIGGER', 'GRANT', 'CREATE FUNCTION', 'ALTER FUNCTION', 'ALTER POLICY', 'DROP POLICY')
        execute function cp.attach_vault_guard84();
    exception when insufficient_privilege then raise notice 'AD84: event triggers are not allowed for this role; walls and forced RLS still stand';
    end;
  end if;
  if not exists (select 1 from pg_event_trigger where evtname = 'attach_vault_ddl84_drop') then
    begin
      create event trigger attach_vault_ddl84_drop on sql_drop execute function cp.attach_vault_guard84();
    exception when insufficient_privilege then raise notice 'AD84: event triggers are not allowed for this role (drop guard)';
    end;
  end if;
  if exists (select 1 from pg_event_trigger where evtname = 'attach_vault_ddl84') then execute 'alter event trigger attach_vault_ddl84 enable always'; end if;
  if exists (select 1 from pg_event_trigger where evtname = 'attach_vault_ddl84_drop') then execute 'alter event trigger attach_vault_ddl84_drop enable always'; end if;
end
$g$;

comment on function cp.attach_vault_history(int) is 'AD84 v2: counts per day and E281 ledger kind for the Hub (1 to 90 days), never a detail.';
comment on function cp.attach_vault_verify() is 'AD84 v2: the E281 chain as the Hub sees it: ok, lines, the first broken line, both heads.';
comment on function cp.attach_vault_as_of(timestamptz) is 'AD84 v2: AS OF a past time, rebuilt from the append-only E281 ledger and the alert times (last 400 days).';
comment on function cp.attach_vault_explain(text) is 'AD84 v2: one signal of the registry with what is true now; an unknown key is refused.';
comment on function cp.attach_vault_policy() is 'AD84 v2: the E281 rules in plain words with their safe limits, read only.';
comment on function cp.attach_vault_alerts(int) is 'AD84 v2: alerts opened and closed per day and kind, the median minutes to close (1 to 90 days).';
comment on function cp.attach_vault_derive84(jsonb, jsonb, jsonb, timestamptz) is 'AD84 v2: the pure late rules of E281 (IMMUTABLE), never a write.';

-- 12) RIGHTS AFTER THE LAST FUNCTION (the catalog race helper for every statement; REVOKE FROM PUBLIC first) ------------------------------------------------
do $r$
declare f text; client text;
        all_fns text[] := array[
          'cp.attach_vault()', 'cp.attach_vault_history(integer)', 'cp.attach_vault_verify()', 'cp.attach_vault_policy()', 'cp.attach_vault_alerts(integer)',
          'cp.attach_vault_explain(text)', 'cp.attach_vault_as_of(timestamp with time zone)', 'cp.attach_vault_e281_levels84()', 'cp.attach_vault_level_parity84()',
          'cp.attach_vault_derive84(jsonb,jsonb,jsonb,timestamp with time zone)', 'cp.attach_vault_parity84()', 'cp.attach_vault_e281_kinds84()',
          'cp.attach_vault_drift84()', 'cp.attach_vault_audit84()', 'cp.attach_vault_install_verify84()', 'cp.attach_vault_body84()',
          'cp.attach_vault_row84(bigint,timestamp with time zone,text,text,text,text,text)', 'cp.attach_vault_guard84()',
          'cp.attach_vault_install_wall84()', 'cp.attach_vault_signal_wall84()'];
        hub_doors text[] := array['cp.attach_vault()', 'cp.attach_vault_history(integer)', 'cp.attach_vault_verify()', 'cp.attach_vault_policy()', 'cp.attach_vault_alerts(integer)', 'cp.attach_vault_explain(text)', 'cp.attach_vault_as_of(timestamp with time zone)'];
begin
  foreach f in array all_fns loop
    perform pg_temp.ad84_ddl(format('revoke all on function %s from public', f));
    foreach client in array array['anon', 'authenticated', 'cp_lookup', 'service_role'] loop
      if exists (select 1 from pg_roles where rolname = client) then perform pg_temp.ad84_ddl(format('revoke all on function %s from %I', f, client)); end if;
    end loop;
  end loop;
  perform pg_temp.ad84_ddl('grant usage on schema cp to cp_lookup');
  foreach f in array hub_doors loop
    perform pg_temp.ad84_ddl(format('grant execute on function %s to cp_lookup', f));
  end loop;
  perform pg_temp.ad84_ddl('revoke all on table cp.attach_vault_signal84 from public');
  perform pg_temp.ad84_ddl('revoke all on table cp.attach_vault_install84 from public');
  foreach client in array array['anon', 'authenticated', 'cp_lookup', 'service_role'] loop
    if exists (select 1 from pg_roles where rolname = client) then
      perform pg_temp.ad84_ddl(format('revoke all on table cp.attach_vault_signal84 from %I', client));
      perform pg_temp.ad84_ddl(format('revoke all on table cp.attach_vault_install84 from %I', client));
    end if;
  end loop;
end
$r$;

-- 13) THE INSTALL LINE: one line per new body of the Hub doors (a second run with the same body writes nothing) --------------------------------------------------
do $i$
declare b text := cp.attach_vault_body84(); h256 text; h512 text;
begin
  h256 := encode(sha256(convert_to(b, 'UTF8')), 'hex');
  h512 := encode(sha512(convert_to(b, 'UTF8')), 'hex');
  if not exists (select 1 from cp.attach_vault_install84 where body256 = h256 and body512 = h512) then
    insert into cp.attach_vault_install84 (seq, body256, body512, row256, row512) values (0, h256, h512, repeat('0', 64), repeat('0', 128));
  end if;
end
$i$;

-- 14) SELFTEST (rolled back, the install switch OFF inside it so every wall and the guard are tried for real) ---------------------------------------------------
do $st$
declare
  v jsonb; body jsonb; d jsonb; facts int := 0; refused int := 0; cc boolean; lo boolean; cf boolean; cr int; age int; outc text; t timestamptz := now();
  pol jsonb := '{"check_hours":24,"test_days":30,"rotate_days":180}'::jsonb;
begin
  perform set_config('anexo.ad84_install', 'off', true);

  -- the door answers, CLOSED words, no secret word, both hashes recompute, STABLE, no clock check
  v := cp.attach_vault();
  if not (v ? 'as_of' and v ? 'census' and v ? 'signals' and v ? 'clocks' and v ? 'ledger') then raise exception 'AD84 selftest: the door must answer with as_of, census, signals, clocks and ledger'; end if; facts := facts + 1;
  if (v ->> 'outcome') not in ('attention', 'watch', 'healthy', 'not_ready') then raise exception 'AD84 selftest: the outcome is outside its CLOSED list'; end if; facts := facts + 1;
  if v::text ~* '"(lock|lock_hex|secret|secret_hex|nonce|proof|key_hex|box_path|machine_fp|copy_box_path|copy_key_id)"' then raise exception 'AD84 selftest: a secret word reached the Hub answer'; end if; facts := facts + 1;
  body := v - 'answer_sha256' - 'answer_sha512';
  if v ->> 'answer_sha256' <> encode(sha256(convert_to(body::text, 'UTF8')), 'hex') then raise exception 'AD84 selftest: answer_sha256 does not recompute'; end if; facts := facts + 1;
  if v ->> 'answer_sha512' <> encode(sha512(convert_to(body::text, 'UTF8')), 'hex') then raise exception 'AD84 selftest: answer_sha512 does not recompute'; end if; facts := facts + 1;
  if not exists (select 1 from pg_proc where oid = 'cp.attach_vault()'::regprocedure and provolatile = 's') then raise exception 'AD84 selftest: the door must be STABLE (it can never write)'; end if; facts := facts + 1;
  if exists (select 1 from pg_proc where oid = 'cp.attach_vault()'::regprocedure and prosrc ~* 'clocks281') then raise exception 'AD84 selftest: the door must not run the clock check'; end if; facts := facts + 1;
  if exists (select 1 from jsonb_array_elements(v -> 'signals') s where not ((s ->> 'open')::boolean or (s ->> 'derived')::boolean)) then
    raise exception 'AD84 selftest: a signal is shown that is neither open nor derived (an invented signal)';
  end if; facts := facts + 1;

  -- PROPERTY PROOF of the pure rules over a grid: copy x ledger x confirmed x critical x check age (hours) = 2 x 2 x 2 x 2 x 4 = 64 cases
  foreach cc in array array[true, false] loop foreach lo in array array[true, false] loop foreach cf in array array[true, false] loop
    foreach cr in array array[0, 1] loop foreach age in array array[1, 30, 49, 500] loop
      d := cp.attach_vault_derive84(
             jsonb_build_object('copy_current', cc, 'vault_present', true, 'key_copy_confirmed', cf, 'alerts_critical', cr, 'alerts_open', cr,
                                'last_check', t - make_interval(hours => age), 'last_test', t - interval '1 day', 'machine_on_hold', false),
             pol, jsonb_build_object('ledger_ok', lo, 'copy_proven_at', t - interval '2 days'), t);
      outc := d ->> 'outcome';
      if outc not in ('attention', 'watch', 'healthy', 'not_ready') then raise exception 'AD84 property: outcome % outside the CLOSED list', outc; end if;
      if (cr > 0 or not lo or cc <> cf) and outc <> 'attention' then raise exception 'AD84 property: a critical fact must give attention (copy %, ledger %, confirmed %, critical %)', cc, lo, cf, cr; end if;
      if outc = 'healthy' and not (cc and lo and cf and cr = 0 and age <= 48) then raise exception 'AD84 property: healthy without copy, ledger, switch and a fresh check'; end if;
      if cc and lo and cf and cr = 0 and age <= 48 and outc <> 'healthy' then raise exception 'AD84 property: every good fact must give healthy, not %', outc; end if;
      if cc and age > 48 and not ((d -> 'derived') ? 'check.overdue') then raise exception 'AD84 property: a check older than twice 24 hours must be check.overdue'; end if;
      if (not cc or age <= 48) and (d -> 'derived') ? 'check.overdue' then raise exception 'AD84 property: check.overdue without a copy or with a fresh check'; end if;
      if exists (select 1 from jsonb_array_elements_text(d -> 'derived') k where not exists (select 1 from cp.attach_vault_signal84 s where s.key = k and s.source = 'derived')) then
        raise exception 'AD84 property: a derived key has no registry row';
      end if;
    end loop; end loop;
  end loop; end loop; end loop;
  facts := facts + 64;

  -- the other clocks: test and rotation follow the E281 policy days, the hold is shown
  d := cp.attach_vault_derive84(jsonb_build_object('copy_current', true, 'vault_present', true, 'key_copy_confirmed', true, 'alerts_critical', 0, 'alerts_open', 0,
         'last_check', t, 'last_test', t - interval '31 days', 'machine_on_hold', true), pol, jsonb_build_object('ledger_ok', true, 'copy_proven_at', t - interval '200 days'), t);
  if not ((d -> 'derived') ? 'test.overdue' and (d -> 'derived') ? 'rotate.overdue' and (d -> 'derived') ? 'hold.active') then raise exception 'AD84 selftest: test, rotation and hold rules'; end if; facts := facts + 1;
  if d ->> 'outcome' <> 'watch' then raise exception 'AD84 selftest: overdue clocks without a critical fact give watch, not %', d ->> 'outcome'; end if; facts := facts + 1;
  d := cp.attach_vault_derive84('{}'::jsonb, '{}'::jsonb, '{}'::jsonb, t);
  if d ->> 'outcome' <> 'attention' then raise exception 'AD84 selftest: an empty census must never look healthy'; end if; facts := facts + 1;

  -- PARITY, drift, audit, chains
  if exists (select 1 from cp.attach_vault_parity84()) then raise exception 'AD84 selftest: the registry is not equal to the E281 alert kinds (PARITY)'; end if; facts := facts + 1;
  if exists (select 1 from cp.attach_vault_level_parity84()) then raise exception 'AD84 selftest: a registry level is not a level E281 uses (LEVEL PARITY)'; end if; facts := facts + 1;
  if (select count(*) from cp.attach_vault_e281_levels84()) < 11 then raise exception 'AD84 selftest: the E281 alert levels were not read from the live function text'; end if; facts := facts + 1;
  if (cp.attach_vault_explain('copy.missing') ->> 'level') <> 'critical' then raise exception 'AD84 selftest: explain must answer from the registry'; end if; facts := facts + 1;
  if (cp.attach_vault_as_of(now() - interval '1 minute') ->> 'outcome') not in ('attention', 'watch', 'healthy', 'not_ready') then raise exception 'AD84 selftest: as of must give a CLOSED outcome'; end if; facts := facts + 1;
  if not coalesce((v -> 'hold' ->> 'on_hold')::boolean, false)
     and ((v -> 'census' ->> 'copy_current')::boolean is distinct from (cp.attach_vault_as_of(now()) -> 'census' ->> 'copy_current')::boolean) then
    raise exception 'AD84 selftest: as of now must see the same current copy as the door';
  end if; facts := facts + 1;
  if (select count(*) from cp.attach_vault_e281_kinds84()) < 11 then raise exception 'AD84 selftest: the E281 alert kinds were not read'; end if; facts := facts + 1;
  if exists (select 1 from cp.attach_vault_drift84()) then
    raise exception 'AD84 selftest: drift census is not empty: %', (select string_agg(what, ', ') from cp.attach_vault_drift84());
  end if; facts := facts + 1;
  if not (cp.attach_vault_audit84() ->> 'ok')::boolean then raise exception 'AD84 selftest: self-audit'; end if; facts := facts + 1;
  if not (cp.attach_vault_install_verify84() ->> 'ok')::boolean then raise exception 'AD84 selftest: the install ledger chain'; end if; facts := facts + 1;
  if (cp.attach_vault_verify() ->> 'ok') is null then raise exception 'AD84 selftest: verify must answer'; end if; facts := facts + 1;
  if (cp.attach_vault_history(7) ->> 'days')::int <> 7 then raise exception 'AD84 selftest: history must answer for 7 days'; end if; facts := facts + 1;
  if jsonb_array_length(cp.attach_vault_policy() -> 'rules') <> 7 or (cp.attach_vault_policy() ->> 'safe_limits') is null then raise exception 'AD84 selftest: the rules door must name all seven rules and their safe limits'; end if; facts := facts + 1;
  if (cp.attach_vault_alerts(30) ->> 'days')::int <> 30 or cp.attach_vault_alerts(30) -> 'open_by_level' is null then raise exception 'AD84 selftest: the alert history must answer'; end if; facts := facts + 1;
  if not (v ? 'budget' and v ? 'hold') or (v -> 'budget' ->> 'reads_left')::int < 0 then raise exception 'AD84 selftest: the door must give the read budget and the hold as numbers'; end if; facts := facts + 1;
  if (v -> 'budget' ->> 'reads_per_day')::int is distinct from (select reads_per_day from public.attach_vault_policy281 where id = 1) then raise exception 'AD84 selftest: the budget must follow the E281 policy (PARITY)'; end if; facts := facts + 1;

  -- rights: the Hub role runs three doors and reaches nothing else
  if not has_function_privilege('cp_lookup', 'cp.attach_vault()', 'EXECUTE') or has_function_privilege('public', 'cp.attach_vault()', 'EXECUTE') then raise exception 'AD84 selftest: only cp_lookup may run the door'; end if; facts := facts + 1;
  if has_function_privilege('cp_lookup', 'cp.attach_vault_derive84(jsonb,jsonb,jsonb,timestamp with time zone)', 'EXECUTE') then raise exception 'AD84 selftest: inner functions stay closed to the Hub role'; end if; facts := facts + 1;
  if has_table_privilege('cp_lookup', 'cp.attach_vault_signal84', 'SELECT') or has_table_privilege('cp_lookup', 'public.attach_vault_copy281', 'SELECT')
     or has_function_privilege('cp_lookup', 'public.attach_vault_read281(uuid,text,text,text)', 'EXECUTE') then
    raise exception 'AD84 selftest: the Hub role must never reach a table or the lock key door';
  end if; facts := facts + 1;
  if exists (select 1 from pg_class where relname ~ '^attach_vault_[a-z_]*281$' and relkind = 'r' and relnamespace = 'public'::regnamespace and not (relrowsecurity and relforcerowsecurity)) then
    raise exception 'AD84 selftest: an E281 table lost its forced row level security';
  end if; facts := facts + 1;

  -- REFUSALS (the switch is off, so every wall answers for real)
  begin perform cp.attach_vault_history(0); raise exception 'AD84 selftest: history 0 days was accepted'; exception when sqlstate '22023' then refused := refused + 1; end;
  begin perform cp.attach_vault_history(91); raise exception 'AD84 selftest: history 91 days was accepted'; exception when sqlstate '22023' then refused := refused + 1; end;
  begin perform cp.attach_vault_alerts(0); raise exception 'AD84 selftest: alert history 0 days was accepted'; exception when sqlstate '22023' then refused := refused + 1; end;
  begin perform cp.attach_vault_alerts(null); raise exception 'AD84 selftest: alert history without days was accepted'; exception when sqlstate '22023' then refused := refused + 1; end;
  begin perform cp.attach_vault_as_of(now() + interval '1 hour'); raise exception 'AD84 selftest: a future as of was accepted'; exception when sqlstate '22023' then refused := refused + 1; end;
  begin perform cp.attach_vault_as_of(now() - interval '401 days'); raise exception 'AD84 selftest: an as of older than 400 days was accepted'; exception when sqlstate '22023' then refused := refused + 1; end;
  begin perform cp.attach_vault_explain('no.such'); raise exception 'AD84 selftest: an unknown signal was explained'; exception when sqlstate '22023' then refused := refused + 1; end;
  begin perform cp.attach_vault_explain('Drop Table'); raise exception 'AD84 selftest: a malformed key was accepted'; exception when sqlstate '22023' then refused := refused + 1; end;
  begin update cp.attach_vault_signal84 set label = 'A changed label by hand' where key = 'vault.missing'; raise exception 'AD84 selftest: a registry change passed the wall';
  exception when sqlstate 'P0A85' then refused := refused + 1; end;
  begin delete from cp.attach_vault_signal84 where key = 'rotate.due'; raise exception 'AD84 selftest: a registry delete passed the wall';
  exception when sqlstate 'P0A85' then refused := refused + 1; end;
  begin truncate cp.attach_vault_signal84; raise exception 'AD84 selftest: a registry truncate passed the wall';
  exception when sqlstate 'P0A85' then refused := refused + 1; end;
  begin update cp.attach_vault_install84 set body256 = repeat('a', 64) where seq = 1; raise exception 'AD84 selftest: an install line change passed the wall';
  exception when sqlstate 'P0A85' then refused := refused + 1; end;
  begin delete from cp.attach_vault_install84 where seq = 1; raise exception 'AD84 selftest: an install line delete passed the wall';
  exception when sqlstate 'P0A85' then refused := refused + 1; end;
  begin insert into cp.attach_vault_install84 (seq, body256, body512, row256, row512) values (0, repeat('b', 64), repeat('b', 128), repeat('0', 64), repeat('0', 128));
    raise exception 'AD84 selftest: a forged install line passed the wall';
  exception when sqlstate 'P0A85' then refused := refused + 1; end;
  begin truncate cp.attach_vault_install84; raise exception 'AD84 selftest: an install ledger truncate passed the wall';
  exception when sqlstate 'P0A85' then refused := refused + 1; end;
  -- ROOT FIX (his 26 Dec 2026 04:36 word, the AD85 lesson): the selftest makes NO DDL at all; his Supabase SQL editor stops a whole run on a DDL probe
  -- although plain PostgreSQL catches it. The DDL guard is proven by the CHECK file (event triggers present, ENABLE ALWAYS); the walls by the DML refusals.
  -- replica mode does not pass an ENABLE ALWAYS wall (a managed database may refuse the setting itself; then the step is skipped and the CHECK still proves ALWAYS)
  begin
    perform set_config('session_replication_role', 'replica', true);
    begin update cp.attach_vault_signal84 set label = 'A changed label in replica mode' where key = 'vault.missing'; raise exception 'AD84 selftest: replica mode passed the wall';
    exception when sqlstate 'P0A85' then refused := refused + 1; end;
    perform set_config('session_replication_role', 'origin', true);
  exception when insufficient_privilege then raise notice 'AD84 selftest: replica mode is not allowed for this role; the ENABLE ALWAYS walls are proven by the CHECK file';
  end;
  if refused < 15 then raise exception 'AD84 selftest: only % refusals answered', refused; end if;

  raise notice 'AD84 selftest: ALL RULES PASSED (% facts incl. a 64-case property proof, % refusals; door STABLE and read only, CLOSED outcome, both hashes, PARITY with E281, drift empty, walls ENABLE ALWAYS)', facts, refused;
  raise exception 'AD84 selftest rollback' using errcode = 'P0A84';
exception when sqlstate 'P0A84' then null;
end
$st$;

-- the install switch goes off: from here every wall and the DDL guard refuse
select set_config('anexo.ad84_install', 'off', false);
