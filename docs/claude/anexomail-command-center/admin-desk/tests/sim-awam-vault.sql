-- sim-awam-vault.sql (25 Dec 2026, K11.1 ATT-51): TEST HARNESS ONLY, never run on a real database. The few objects the REAL E281 needs on a bare awam-like
-- scratch database, so tests/sim-awam.sh runs the real docs/cursor-work/sql/E281_attach_vault_copy.sql and then AD84 on top of it:
-- the E279 key-copy switch row and its door (same signature, same answers), pgcrypto reached through the extensions schema, and a stand-in for Supabase Vault
-- (vault.secrets, vault.decrypted_secrets, vault.create_secret with the live four-argument signature).
-- SCHEMA-FIRST: E279 (attach_seal_switch279, attach_seal_key_copy279), Supabase Vault (vault.create_secret(text,text,text,uuid), vault.decrypted_secrets).
-- ADVANCE-RESEARCH: [K11.1 ATT-51] none of its own: it only rebuilds live shapes; the research is in E281 and AD84 (Supabase KB on Vault rights, key commitment).
-- CHECK-FILE: docs/claude/anexomail-command-center/admin-desk/sql/checks/AD84-check.sql
create schema if not exists extensions;
create or replace function extensions.hmac(bytea, bytea, text) returns bytea language sql immutable as $$ select public.hmac($1, $2, $3) $$;
create or replace function extensions.gen_random_bytes(integer) returns bytea language sql volatile as $$ select public.gen_random_bytes($1) $$;
create table if not exists public.attach_seal_switch279 (id int primary key default 1, sealer_on boolean not null default false, plain_readers int not null default 0,
  key_copy_ok boolean not null default false, reason text);
insert into public.attach_seal_switch279 (id) values (1) on conflict do nothing;
alter table public.attach_seal_switch279 enable row level security;
alter table public.attach_seal_switch279 force row level security;
create or replace function public.attach_seal_key_copy279(p_confirmed boolean, p_reason text, p_apply boolean default false) returns jsonb
language plpgsql security definer set search_path = public, pg_temp as $f$
begin
  if p_confirmed is null then return jsonb_build_object('ok', false, 'error', 'answer_needed'); end if;
  if length(btrim(coalesce(p_reason, ''))) < 10 then return jsonb_build_object('ok', false, 'error', 'reason_10_characters'); end if;
  if coalesce(p_apply, false) is not true then return jsonb_build_object('ok', true, 'dry_run', true); end if;
  update public.attach_seal_switch279 set key_copy_ok = p_confirmed, reason = btrim(p_reason) where id = 1;
  return jsonb_build_object('ok', true, 'dry_run', false, 'key_copy_ok', p_confirmed);
end
$f$;
create schema if not exists vault;
create table if not exists vault.secrets (id uuid primary key default gen_random_uuid(), name text unique, description text default '', secret text not null, key_id uuid,
  created_at timestamptz default now(), updated_at timestamptz default now());
create or replace view vault.decrypted_secrets as select id, name, description, secret as decrypted_secret, key_id, created_at, updated_at from vault.secrets;
create or replace function vault.create_secret(new_secret text, new_name text default null, new_description text default '', new_key_id uuid default null) returns uuid
language sql as $$ insert into vault.secrets (secret, name, description, key_id) values (new_secret, new_name, new_description, new_key_id) returning id $$;
alter table vault.secrets enable row level security;
alter table vault.secrets force row level security;
revoke all on function public.attach_seal_key_copy279(boolean,text,boolean) from public;
revoke all on function vault.create_secret(text,text,text,uuid) from public;
revoke all on function extensions.hmac(bytea,bytea,text) from public;
do $$ begin
  if not exists (select 1 from pg_roles where rolname = 'service_role') then create role service_role nologin; end if;
  if not exists (select 1 from pg_roles where rolname = 'anon') then create role anon nologin; end if;
  if not exists (select 1 from pg_roles where rolname = 'authenticated') then create role authenticated nologin; end if;
end $$;
-- SELFTEST (rolled back): the stand-ins answer in the live shapes E281 expects.
do $st$
declare sid uuid;
begin
  if (public.attach_seal_key_copy279(null, 'x', false) ->> 'error') <> 'answer_needed' then raise exception 'stand-in E279 door shape'; end if;
  sid := vault.create_secret('probe', 'anexo-attach-probe', '');
  if (select decrypted_secret from vault.decrypted_secrets d where d.id = sid limit 1) is distinct from 'probe' then raise exception 'stand-in vault shape'; end if;
  if length(extensions.hmac('\x00'::bytea, '\x00'::bytea, 'sha512')) <> 64 then raise exception 'stand-in hmac shape'; end if;
  raise exception 'sim-awam-vault selftest rollback' using errcode = 'P0V84';
exception when sqlstate 'P0V84' then null;
end
$st$;
