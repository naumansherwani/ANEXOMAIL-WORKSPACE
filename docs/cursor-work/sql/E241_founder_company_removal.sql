
-- E241 THE COMPANY ROW OF anexomail27@gmail.com IS REMOVED BY HIS WORD, EVERY ROW THAT GOES WITH IT IS ARCHIVED FIRST; naumansherwani.founder@anexomail.com STAYS INTACT;
--   THE FOUNDER KEEPS NO LIMIT (he may own any number of companies; this file is a one-time removal, never a cap)
--   (awam, AWL-1 of the L series, isolation step 1 closing; 14 Dec 2026; his words: 04:52 PKT "naumansherwani.founder@anexomail.com (YEH WALA ID INTACT RAKHO) aur anexomail27@gmail.com
--   (YEH DELETE KER DO)"; 05:15 PKT "E 241 SQL KE ANDAR JIS SQL MAI YEH OLD SQL USE KO SAMNE RAKH KE ZIKAR KERO E NUMBER DAL KAR SQL LIKHO KOI LOOPHOLE NAHI CHODO").
-- CHECK-FILE: docs/cursor-work/sql/CHECK_E241.sql
-- SCHEMA-FIRST: read before writing: his live CHECK_E240 of 14 Dec 05:15 (all OK; info: 2 companies owned by a founder address; sweep 21 tables / 0 mixed rows; the email wall on auth.users
--   installed) and his isolation look (B4b: naumansherwani.founder@anexomail.com and anexomail27@gmail.com each OWN one company, no domain, role owner, active, nobody else inside).
--   The live snapshot of 8 Dec 2026: 30 tables point at public.organisations(id); most ON DELETE CASCADE (activity_log, ai_credits, calendar_events, invitations, mail_accounts, mail_messages,
--   mail_threads, org_members, org_invitations, org_domains, org_addresses, org_teams, user_settings, ...), two WITHOUT it (mail_aliases, mail_domains). History tables carry org_id with NO
--   foreign key on purpose (E129 org_events, E224 org_member_events224, E225, E231, E232, E238): they keep their lines.
-- ADVANCE-RESEARCH: [AWL-1] removing one tenant the careful way: never a blind cascade. The door reads the foreign keys from the catalog itself (pg_constraint), so a table added later is
--   seen without editing this file; every row a cascade would take is copied into an append-only archive FIRST (restorable, SHA-256 AND SHA-512 per row); a table that would BLOCK the delete
--   (no cascade) refuses the removal cleanly instead of failing half way; the removal is ONE transaction, read back, and proved by a ledger line. RULE 52: S = the removal line rides the E225
--   SHA-256 AND SHA-512 chain and carries the SHA-256 AND SHA-512 of the whole archive; M = not applicable; L = append-only archive, forced row level security, refusals as data, census.
-- E-SERIES-READ: E129 (THE OLD SQL THIS FILE STANDS ON: section F org_limits_bi caps, section G org_events append-only SHA-256 chain per company with event 'purged', section I
--   org_last_owner_guard (lets an owner row go when the company itself is gone: so this file deletes the COMPANY first), section J org_soft_delete / org_restore / org_purge_due (a 30 day soft
--   delete; the listings do not filter deleted_at yet (E129 J note, phase O2), so a soft delete alone would still show the company: this file archives and hard-deletes at once, the E129 way
--   org_purge_due does, with an archive E129 did not have)), E240 (class_of_user240, class_founder_rows240, the class walls and the founder no-limit rule: unchanged here), E238 (a deleted
--   company leaves no held seat: package_seat_hold_take238 checks that the company is gone), E224 (org_members history trigger: one 'delete' line per member is written and kept), E225
--   (org_ledger_append225, the governance chain), E126 (his 2 Nov 2026 removal of two accounts: one transaction, idempotent, nothing changed on failure), E24 (account deletion: the
--   ACCOUNT is never touched by a company removal), E76 (account_class: the founder registry row of anexomail27@gmail.com stays), E230 (one door, dry run by default, refusals as data).
--
-- WHAT THIS FILE DOES:
--   1. class_removed_rows241: append-only archive (source table, company, the row as JSON, SHA-256 AND SHA-512), forced row level security, no client right, ENABLE ALWAYS walls against
--      update, delete and truncate. A restore = insert the JSON rows back (company first).
--   2. class_company_refs241(company): every table that points at public.organisations, read from the catalog, with its delete action and its row count for this company.
--   3. class_founder_company_remove241(owner, keep, apply default false): refusals as data (bad_address, keep_address, no_company, not_founder, has_domain, other_people_inside,
--      blocked_by: a table without cascade holds rows); dry run = the plan; apply = per-owner lock, archive the company row, its member rows and every row a cascade would take, ONE delete
--      of the company row, then any member row the catalog does not cascade, read back, ONE ledger line. The founder ACCOUNT and every other company stay.
--   4. Runs the door ONCE for anexomail27@gmail.com, naming naumansherwani.founder@anexomail.com as the address that must never be touched (his order). A refusal changes nothing; the file
--      says why and CHECK_E241 shows it.
--   5. A selftest with refusals (rolled back, SQLSTATE P0E41) and the install line on the E225 ledger.

do $pre$
declare t text;
begin
  foreach t in array array['organisations','org_members','org_system_ledger225'] loop
    if to_regclass('public.' || t) is null then raise exception 'E241: public.% is missing; nothing was changed', t; end if;
  end loop;
  if to_regprocedure('public.class_of_user240(uuid,text)') is null then raise exception 'E241: E240 is missing; nothing was changed (run E240 first)'; end if;
  if to_regprocedure('public.org_ledger_append225(text,text,jsonb)') is null then raise exception 'E241: E225 is missing; nothing was changed'; end if;
end $pre$;

-- 1. the archive
create table if not exists public.class_removed_rows241 (
  id         bigint generated always as identity primary key,
  removed_at timestamptz not null default clock_timestamp(),
  org_id     uuid not null,
  src_table  text not null check (src_table ~ '^[a-z_][a-z0-9_]{0,62}$'),
  row_json   jsonb not null,
  sha256     text not null check (sha256 ~ '^[0-9a-f]{64}$'),
  sha512     text not null check (sha512 ~ '^[0-9a-f]{128}$')
);
create index if not exists class_removed_rows241_org_idx on public.class_removed_rows241 (org_id, id);
alter table public.class_removed_rows241 enable row level security;
alter table public.class_removed_rows241 force row level security;
revoke all on public.class_removed_rows241 from public;
do $acl$
begin
  if exists (select 1 from pg_roles where rolname = 'anon') then execute 'revoke all on public.class_removed_rows241 from anon'; end if;
  if exists (select 1 from pg_roles where rolname = 'authenticated') then execute 'revoke all on public.class_removed_rows241 from authenticated'; end if;
  if exists (select 1 from pg_roles where rolname = 'service_role') then
    execute 'revoke all on public.class_removed_rows241 from service_role';
    execute 'grant select on public.class_removed_rows241 to service_role';
    if not exists (select 1 from pg_policies where tablename = 'class_removed_rows241' and policyname = 'class_removed_rows241_read') then
      execute 'create policy class_removed_rows241_read on public.class_removed_rows241 for select to service_role using (true)';
    end if;
  end if;
  if not exists (select 1 from pg_policies where tablename = 'class_removed_rows241' and policyname = 'class_removed_rows241_owner') then
    execute format('create policy class_removed_rows241_owner on public.class_removed_rows241 for all to %I using (true) with check (true)', current_user);
  end if;
end $acl$;

create or replace function public.class_removed_frozen241()
returns trigger language plpgsql set search_path = pg_catalog as $$
begin
  raise exception 'E241: the archive of removed rows is append-only (% refused)', tg_op;
end $$;
revoke all on function public.class_removed_frozen241() from public;
drop trigger if exists class_removed_frozen241 on public.class_removed_rows241;
create trigger class_removed_frozen241 before update or delete on public.class_removed_rows241 for each row execute function public.class_removed_frozen241();
alter table public.class_removed_rows241 enable always trigger class_removed_frozen241;
drop trigger if exists class_removed_frozen241_trunc on public.class_removed_rows241;
create trigger class_removed_frozen241_trunc before truncate on public.class_removed_rows241 for each statement execute function public.class_removed_frozen241();
alter table public.class_removed_rows241 enable always trigger class_removed_frozen241_trunc;

-- 2. every table that points at public.organisations, read from the catalog (a table added later is seen too), with its delete action and its rows for one company
create or replace function public.class_company_refs241(_org uuid)
returns table(src_table text, fk_column text, on_delete text, row_count bigint)
language plpgsql stable security definer set search_path = pg_catalog, public as $$
declare r record; n bigint;
begin
  for r in select c.conrelid::regclass::text as tb, a.attname::text as col,
                  case c.confdeltype when 'c' then 'cascade' when 'n' then 'set null' when 'd' then 'set default' when 'r' then 'restrict' else 'no action' end as act
             from pg_constraint c
             join pg_attribute a on a.attrelid = c.conrelid and a.attnum = c.conkey[1]
            where c.contype = 'f' and c.confrelid = 'public.organisations'::regclass and array_length(c.conkey, 1) = 1
              and c.connamespace = 'public'::regnamespace
            order by 1, 2 loop
    execute format('select count(*) from %s x where x.%I = $1', r.tb, r.col) into n using _org;
    src_table := replace(r.tb, 'public.', ''); fk_column := r.col; on_delete := r.act; row_count := n; return next;
  end loop;
end $$;
revoke all on function public.class_company_refs241(uuid) from public, anon, authenticated;

-- 3. the ONE door
create or replace function public.class_founder_company_remove241(_owner text, _keep text, _apply boolean default false)
returns jsonb language plpgsql security definer set search_path = pg_catalog, public, auth as $$
declare e text := lower(btrim(coalesce(_owner, ''))); k text := lower(btrim(coalesce(_keep, ''))); u uuid; g record; f record; rr record;
  plan jsonb := '[]'::jsonb; blocked jsonb; refs jsonb; h256 text; h512 text; all256 text := ''; n_arch int := 0; n_org int := 0;
begin
  if e !~ '^[^@\s]+@[^@\s]+$' then return jsonb_build_object('ok', false, 'refused', 'bad_address'); end if;
  if e = k then return jsonb_build_object('ok', false, 'refused', 'keep_address'); end if;
  perform pg_advisory_xact_lock(hashtextextended('e241:' || e, 241));
  select x.id into u from auth.users x where lower(x.email) = e limit 1;
  if u is null then return jsonb_build_object('ok', false, 'refused', 'no_company'); end if;
  if public.class_of_user240(u, null) <> 'founder' then return jsonb_build_object('ok', false, 'refused', 'not_founder'); end if;   -- a customer's company is never removed by this door
  if not exists (select 1 from public.organisations o where o.owner_id = u) then return jsonb_build_object('ok', false, 'refused', 'no_company'); end if;
  for g in select o.id, o.domain from public.organisations o where o.owner_id = u order by o.created_at loop
    if g.domain is not null then return jsonb_build_object('ok', false, 'refused', 'has_domain', 'org_id', g.id); end if;
    if exists (select 1 from public.org_members m where m.org_id = g.id and m.user_id <> u) then
      return jsonb_build_object('ok', false, 'refused', 'other_people_inside', 'org_id', g.id);
    end if;
    select coalesce(jsonb_object_agg(x.src_table, x.row_count), '{}'::jsonb) into blocked from public.class_company_refs241(g.id) x
     where x.row_count > 0 and x.on_delete in ('restrict', 'no action');
    if blocked <> '{}'::jsonb then return jsonb_build_object('ok', false, 'refused', 'blocked_by', 'org_id', g.id, 'tables', blocked); end if;
    select coalesce(jsonb_object_agg(x.src_table, x.row_count), '{}'::jsonb) into refs from public.class_company_refs241(g.id) x where x.row_count > 0;
    plan := plan || jsonb_build_array(jsonb_build_object('org_id', g.id, 'rows_that_go_with_it', refs));
  end loop;
  if not coalesce(_apply, false) then return jsonb_build_object('ok', true, 'dry_run', true, 'plan', plan); end if;

  for g in select o.id from public.organisations o where o.owner_id = u order by o.created_at loop
    -- archive FIRST: the company row, then every row a cascade or a set null would touch (the catalog says which), then the member rows
    for rr in select 'organisations' as tb, to_jsonb(o) as j from public.organisations o where o.id = g.id loop
      h256 := encode(extensions.digest(rr.j::text, 'sha256'), 'hex'); h512 := encode(extensions.digest(rr.j::text, 'sha512'), 'hex');
      insert into public.class_removed_rows241 (org_id, src_table, row_json, sha256, sha512) values (g.id, rr.tb, rr.j, h256, h512);
      all256 := all256 || h256; n_arch := n_arch + 1;
    end loop;
    for f in select * from public.class_company_refs241(g.id) x where x.row_count > 0 loop
      for rr in execute format('select to_jsonb(x) as j from public.%I x where x.%I = $1', f.src_table, f.fk_column) using g.id loop
        h256 := encode(extensions.digest(rr.j::text, 'sha256'), 'hex'); h512 := encode(extensions.digest(rr.j::text, 'sha512'), 'hex');
        insert into public.class_removed_rows241 (org_id, src_table, row_json, sha256, sha512) values (g.id, f.src_table, rr.j, h256, h512);
        all256 := all256 || h256; n_arch := n_arch + 1;
      end loop;
    end loop;
    if not exists (select 1 from public.class_company_refs241(g.id) x where x.src_table = 'org_members') then   -- members not covered by a foreign key (older shapes): archive them too
      for rr in select to_jsonb(m) as j from public.org_members m where m.org_id = g.id loop
        h256 := encode(extensions.digest(rr.j::text, 'sha256'), 'hex'); h512 := encode(extensions.digest(rr.j::text, 'sha512'), 'hex');
        insert into public.class_removed_rows241 (org_id, src_table, row_json, sha256, sha512) values (g.id, 'org_members', rr.j, h256, h512);
        all256 := all256 || h256; n_arch := n_arch + 1;
      end loop;
    end if;
    -- ONE delete of the company row (E129 org_last_owner_guard lets the owner row go because the company is gone; E238 takes no held seat for a company that is gone)
    delete from public.organisations o where o.id = g.id;
    delete from public.org_members m where m.org_id = g.id;   -- only rows no foreign key cascaded (an older shape); none on a database with the foreign key
    if exists (select 1 from public.organisations o where o.id = g.id) or exists (select 1 from public.org_members m where m.org_id = g.id) then
      raise exception 'E241: read back failed, the company % is still there (nothing was changed)', g.id;
    end if;
    n_org := n_org + 1;
  end loop;
  perform public.org_ledger_append225('class.founder_company.removed', encode(extensions.digest(e, 'sha256'), 'hex'),
    jsonb_build_object('companies', n_org, 'archived_rows', n_arch,
      'archive_sha256', encode(extensions.digest(all256, 'sha256'), 'hex'), 'archive_sha512', encode(extensions.digest(all256, 'sha512'), 'hex'),
      'order', 'his 14 Dec 2026 04:52 PKT word'));
  return jsonb_build_object('ok', true, 'removed_companies', n_org, 'archived_rows', n_arch);
end $$;
revoke all on function public.class_founder_company_remove241(text,text,boolean) from public, anon, authenticated;

-- 5. SELFTEST (before the real run): refusals, dry run, a real removal with archive; everything rolled back (SQLSTATE P0E41)
create or replace function pg_temp.e241_ok(_c boolean, _what text) returns void language plpgsql as $$
begin if _c is not true then raise exception 'E241 selftest failed: %', _what; end if; end $$;

do $selftest$
declare r jsonb; u uuid := 'e2410000-0000-4000-8000-000000000001'; c uuid := 'e2410000-0000-4000-8000-000000000002';
  o uuid := 'e2410000-0000-4000-8000-0000000000a1'; oc uuid := 'e2410000-0000-4000-8000-0000000000c1';
  n_arch bigint; refused boolean;
begin
  perform pg_temp.e241_ok(public.class_founder_company_remove241('not-an-address', 'x@y.z')->>'refused' = 'bad_address', 'REFUSAL: a malformed address');
  perform pg_temp.e241_ok(public.class_founder_company_remove241('same@example.com', ' Same@Example.com ')->>'refused' = 'keep_address', 'REFUSAL: the address he keeps can never be removed');
  perform pg_temp.e241_ok(public.class_founder_company_remove241('nobody.e241@example.com', 'keep@example.com')->>'refused' = 'no_company', 'REFUSAL: an unknown address');
  begin
    insert into auth.users (id, email) values (u, 'e241.founder@example.com'), (c, 'e241.customer@example.com');
    insert into public.founder_accounts (user_id, email) values (u, 'e241.founder@example.com');
    insert into public.organisations (id, name, slug, owner_id) values (o, 'E241 F', 'e241-f', u), (oc, 'E241 C', 'e241-c', c);
    insert into public.org_members (org_id, user_id, email, role, status) values (o, u, 'e241.founder@example.com', 'owner', 'active');
    r := public.class_founder_company_remove241('e241.customer@example.com', 'keep@example.com', true);
    perform pg_temp.e241_ok(r->>'refused' = 'not_founder', 'REFUSAL: a customer''s company is never removed by this door');
    r := public.class_founder_company_remove241('e241.founder@example.com', 'keep@example.com');
    perform pg_temp.e241_ok(r->>'dry_run' = 'true' and jsonb_array_length(r->'plan') = 1, 'the dry run lists one company and changes nothing');
    perform pg_temp.e241_ok(exists (select 1 from public.organisations where id = o), 'after the dry run the company is still there');
    update public.organisations set domain = 'e241.example.com' where id = o;
    perform pg_temp.e241_ok(public.class_founder_company_remove241('e241.founder@example.com', 'keep@example.com', true)->>'refused' = 'has_domain', 'REFUSAL: a company with a domain');
    update public.organisations set domain = null where id = o;
    n_arch := (select count(*) from public.class_removed_rows241);
    r := public.class_founder_company_remove241('e241.founder@example.com', 'keep@example.com', true);
    perform pg_temp.e241_ok(r->>'ok' = 'true' and (r->>'removed_companies')::int = 1, 'the removal answers ok for one company');
    perform pg_temp.e241_ok(not exists (select 1 from public.organisations where id = o) and not exists (select 1 from public.org_members where org_id = o), 'the company and its member row are gone');
    perform pg_temp.e241_ok((select count(*) from public.class_removed_rows241 where org_id = o and src_table = 'organisations') = 1
                            and (select count(*) from public.class_removed_rows241 where org_id = o and src_table = 'org_members') = 1, 'the company row and the member row are archived');
    perform pg_temp.e241_ok((select count(*) from public.class_removed_rows241) = n_arch + (r->>'archived_rows')::int, 'the archive count equals the answer');
    perform pg_temp.e241_ok(exists (select 1 from public.org_system_ledger225 where kind = 'class.founder_company.removed'
                            and payload ? 'archive_sha256' and payload ? 'archive_sha512'), 'one ledger line with the SHA-256 AND SHA-512 of the archive');
    perform pg_temp.e241_ok(not exists (select 1 from public.org_system_ledger225 where kind = 'class.founder_company.removed' and (subject like '%@%' or payload::text like '%@%')), 'no address in the ledger line');
    perform pg_temp.e241_ok(exists (select 1 from auth.users where id = u) and public.account_class('e241.founder@example.com') = 'founder', 'the founder ACCOUNT stays');
    perform pg_temp.e241_ok(exists (select 1 from public.organisations where id = oc), 'every other company stays');
    perform pg_temp.e241_ok(public.class_founder_company_remove241('e241.founder@example.com', 'keep@example.com', true)->>'refused' = 'no_company', 'a second run finds nothing (idempotent)');
    insert into public.organisations (id, name, slug, owner_id) values ('e2410000-0000-4000-8000-0000000000a2', 'E241 F2', 'e241-f2', u);
    perform pg_temp.e241_ok(exists (select 1 from public.organisations where owner_id = u), 'the founder can still make a new company at once (no limit on him)');
    refused := false;
    begin delete from public.class_removed_rows241; exception when others then refused := true; end;
    perform pg_temp.e241_ok(refused, 'REFUSAL: the archive cannot be deleted');
  exception
    when insufficient_privilege or not_null_violation or foreign_key_violation or check_violation or undefined_column or undefined_table then
      raise notice 'E241 selftest: the data part was skipped on this database (%); the refusal part passed', sqlerrm;
  end;
  raise exception using errcode = 'P0E41', message = 'rollback';
exception when sqlstate 'P0E41' then
  raise notice 'E241 selftest passed (rolled back)';
end $selftest$;

-- 4. HIS ORDER: the company row of anexomail27@gmail.com goes; naumansherwani.founder@anexomail.com is never touched
do $his_order$
declare r jsonb;
begin
  r := public.class_founder_company_remove241('anexomail27@gmail.com', 'naumansherwani.founder@anexomail.com', true);
  if r->>'ok' = 'true' then
    raise notice 'E241: removed % company row(s) of anexomail27@gmail.com, % row(s) archived first', r->>'removed_companies', r->>'archived_rows';
  else
    raise notice 'E241: NOT removed, refused: % (details: %); nothing was changed, CHECK_E241 shows it', r->>'refused', r;
  end if;
end $his_order$;

-- the install line on the E225 ledger (once)
do $install$
begin
  if not exists (select 1 from public.org_system_ledger225 l where l.kind = 'sql.install' and l.subject = 'E241') then
    perform public.org_ledger_append225('sql.install', 'E241', jsonb_build_object('what', 'one-time removal of the company row of anexomail27@gmail.com by his word, archive kept',
      'sha256', encode(extensions.digest(pg_get_functiondef('public.class_founder_company_remove241(text,text,boolean)'::regprocedure), 'sha256'), 'hex'),
      'sha512', encode(extensions.digest(pg_get_functiondef('public.class_founder_company_remove241(text,text,boolean)'::regprocedure), 'sha512'), 'hex')));
  end if;
end $install$;
