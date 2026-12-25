-- TARGET-DB: AWAM DATABASE (schema cp). NOT the Desk database: scripts/awam-sql.sh runs this file on the awam database; ad-auto.sh and ad-sql-run.sh skip every file with this line.
-- ANEXOMAIL RESOLUTION HUB AD84 (K11.1 ATT-51, his 25 Dec 2026 19:45 word: "IS MAIN HUB KO SHAMIL KERO ... HUB KO SUPABASE SE DIRECTLY CONNECTED RAKHO AUR SERVER SE AUR MIX NAHI
--   KERNA HAI AWAM KE SAATH" ... "(HUB MAIN IS KO DIRECTLY CONNECTED RAKHO THROUGH SUPABASE VAULT)"), 25 Dec 2026 PKT: the ONE door (it only reads; a late clock opens a Hub alert) through which the Hub sees the
--   automatic key copy of the awam attachment vault key (E281). COUNTS AND STATES ONLY.
-- CARRIED FORWARD: AD23 (cp.deliverability: the read-only awam door pattern, SECURITY DEFINER, 5 s statement and 1 s lock timeout, closed signal registry with a runbook),
--   AD82 (cp Move-In card: counts only over E-series tables, selftest rolled back, CHECK file in checks/), AD21 (role cp_lookup, nologin, EXECUTE on cp doors only, no table right).
-- SCHEMA-FIRST: E281_attach_vault_copy.sql (public.attach_vault_census281() jsonb, public.attach_vault_clocks281() jsonb, tables attach_vault_*281 with walls ENABLE ALWAYS,
--   forced RLS and a RESTRICTIVE deny), E279 (attach_seal_switch279.key_copy_ok), AD23 (cp schema).
-- ADVANCE-RESEARCH: [K11.1 ATT-40] Supabase KB "Revoking privileges on Vault has no effect": a security definer door in its own schema with EXECUTE for one dedicated role is the
--   recommended way to expose Vault-backed facts; here the Hub role cp_lookup gets counts and states and never a key, a nonce, a proof, a path or a machine fingerprint.
-- CHECK-FILE: docs/claude/anexomail-command-center/admin-desk/sql/checks/AD84-check.sql
-- WHAT IT ADDS: cp.attach_vault() returns jsonb (the E281 census + as_of + the CLOSED signal registry with the runbook of each signal). Nothing else. Awam code is not touched.
create schema if not exists cp;
do $$ begin if not exists (select 1 from pg_roles where rolname = 'cp_lookup') then create role cp_lookup nologin; end if; end $$;
do $$ begin
  if to_regprocedure('public.attach_vault_census281()') is null then raise exception 'AD84 needs E281 on the awam database first (the SQL line of the awam side runs it)'; end if;
end $$;

create or replace function cp.attach_vault() returns jsonb
language plpgsql security definer set search_path = pg_catalog, pg_temp set statement_timeout = '5s' set lock_timeout = '1s' as $f$
declare c jsonb; sig jsonb := '[]'::jsonb; r record;
begin
  perform public.attach_vault_clocks281();               -- late clocks become open alerts before the Hub reads them
  c := public.attach_vault_census281();
  -- CLOSED signal registry: key, plain label, runbook. A new signal is one row. The Hub shows only what is true now.
  for r in select * from (values
      ('vault.missing',    'Supabase Vault is not reachable',             'Check the Supabase project; the engine retries by itself; no key leaves the server meanwhile.'),
      ('copy.missing',     'No proven sealed copy of the vault key',      'The engine makes the copy by itself on its next round; watch for copy.proven in the ledger.'),
      ('copy.mismatch',    'The copy on the Storage Box is not the recorded one', 'The engine writes a new version and proves it; the old Vault secret goes only after the new copy is proven.'),
      ('check.late',       'The daily hash check is late',                'The engine machine has not proved itself; look at the server and the engine journal.'),
      ('test.failed',      'The monthly open test failed',                'The lock key did not open the copy in memory; the engine writes a new version.'),
      ('test.late',        'The monthly open test is late',               'The engine runs it on its next round.'),
      ('machine.enrolled', 'A new engine machine was enrolled',           'Expected only after the old server died; it becomes usable after the silent hours and the hold.'),
      ('machine.refused',  'An engine machine or a proof was refused',    'Someone tried a second machine or a wrong proof; the old machine stays the only one.'),
      ('vault.read',       'The lock key was read',                       'Monthly test (info) or automatic recovery (high); every read is one ledger line.'),
      ('reads.limit',      'Too many lock key reads in 24 hours',         'Reads stop until the window passes; look at the ledger lines read.*.'),
      ('rotate.due',       'The lock key is due for rotation',            'The engine writes a new version; the old one is retired after the new copy is proven.')) s(k, label, runbook)
  loop
    if (c -> 'open_kinds') ? r.k then sig := sig || jsonb_build_object('key', r.k, 'label', r.label, 'runbook', r.runbook); end if;
  end loop;
  return jsonb_build_object('as_of', now(), 'census', c, 'signals', sig, 'outcome',
         case when (c ->> 'alerts_critical')::int > 0 then 'attention' when (c ->> 'copy_current')::boolean and (c ->> 'ledger_ok')::boolean then 'healthy' else 'not_ready' end);
end
$f$;
comment on function cp.attach_vault() is 'AD84 (K11.1 ATT-51): the Hub door to the automatic attachment key copy (E281). COUNTS AND STATES ONLY, read-only for the Hub role cp_lookup.';

revoke all on function cp.attach_vault() from public;
do $$ begin if exists (select 1 from pg_roles where rolname = 'authenticated') then execute 'revoke all on function cp.attach_vault() from anon, authenticated'; end if; end $$;
grant usage on schema cp to cp_lookup;
grant execute on function cp.attach_vault() to cp_lookup;

-- SELFTEST (rolled back): the door answers, carries no secret word, the role sees only this door, and every E281 table keeps FORCE ROW LEVEL SECURITY and its APPEND-ONLY ledger wall.
do $st$
declare v jsonb;
begin
  v := cp.attach_vault();
  if v ? 'as_of' is not true or v -> 'census' is null then raise exception 'AD84 selftest: the door must answer with as_of and census'; end if;
  if v::text ~* '"(lock|lock_hex|secret|secret_hex|nonce|proof|key_hex|box_path|machine_fp)"' then raise exception 'AD84 selftest: a secret word reached the Hub answer'; end if;
  if (v ->> 'outcome') not in ('attention', 'healthy', 'not_ready') then raise exception 'AD84 selftest: the outcome is outside its closed list'; end if;
  if not has_function_privilege('cp_lookup', 'cp.attach_vault()', 'EXECUTE') or has_function_privilege('public', 'cp.attach_vault()', 'EXECUTE') then
    raise exception 'AD84 selftest: only cp_lookup may run the door';
  end if;
  if has_table_privilege('cp_lookup', 'public.attach_vault_copy281', 'SELECT') or has_function_privilege('cp_lookup', 'public.attach_vault_read281(uuid,text,text,text)', 'EXECUTE') then
    raise exception 'AD84 selftest: the Hub role must never reach an E281 table or the lock key door';
  end if;
  if exists (select 1 from pg_class where relname ~ '^attach_vault_[a-z_]*281$' and relkind = 'r' and relnamespace = 'public'::regnamespace and not (relrowsecurity and relforcerowsecurity)) then
    raise exception 'AD84 selftest: an E281 table lost its forced row level security';
  end if;
  if not exists (select 1 from pg_trigger where tgname = 'attach_vault_ledger281_wall' and tgenabled = 'A') then raise exception 'AD84 selftest: the append-only ledger wall is not ENABLE ALWAYS'; end if;
  raise notice 'AD84 selftest: ALL RULES PASSED (door, closed outcome words, no secret word, Hub role only, forced RLS and the append-only wall of E281)';
  raise exception 'AD84 selftest rollback' using errcode = 'P0A84';
exception when sqlstate 'P0A84' then null;
end
$st$;
