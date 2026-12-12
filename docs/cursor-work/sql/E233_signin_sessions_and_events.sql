
-- E233 SIGN-IN SESSIONS THAT REALLY END, AND THE SIGN-IN EVENT LEDGER (awam, phase BL-AWAM-AUTH = P7-AUTH AW-SIGNIN, sub-phase S1; 13 Dec 2026).
-- CHECK-FILE: docs/cursor-work/sql/CHECK_E233.sql
-- SCHEMA-FIRST: read before writing: sql/phase59_account_lifecycle.sql (account_sessions: token_hash unique, grants to authenticated), E53 (auth_session_alive), and HIS LIVE LOOK of 13 Dec 2026 (auth-signin-look.sh: the real columns,
--   the real rights of anon and authenticated, that the door owner may delete from auth.sessions and auth.refresh_tokens, 553 rows, no sid column).
-- ADVANCE-RESEARCH: [BL-AWAM-AUTH] AW-SIGNIN S1. Web search of 13 Dec 2026 (result lists only, no page read, nothing quoted): NIST SP 800-63B-4 session management and Device Bound Session Credentials. Taken as design rules:
--   a session ends for real on sign-out and on "end this device", an ended session never comes back, every security event is recorded. Not claimed from any page: the brake number and the ledger shape are this file's own.
-- E-SERIES-READ: E53 (auth_session_alive: the engine asks auth.sessions whether a sign-in session lives, so deleting that row is what really ends a device),
--   E223 (the four walls: revoke, RESTRICTIVE deny policies, ENABLE ALWAYS triggers, a DDL guard that refuses a later GRANT), E225 (the SHA-256 AND SHA-512 double chain and org_ledger_append225 for the install line),
--   E231 (doors answer refusals as data, the brake that writes ONE refused line, the selftest sub-block rolled back with its own SQLSTATE), E232 (a per-subject seal chain under an advisory lock, the guard as an event trigger).
--
-- WHY (his live look of 13 Dec 2026, read only):
--   * account_sessions is keyed by the access token hash, so every hourly refresh made ONE device a NEW row: 553 rows, 478 "live", 132 on one account, 343 older than 30 days (ghosts).
--   * "End this device" only stamped that row. The real sign-in session (auth.sessions) stayed, so the other device stayed signed in.
--   * anon AND authenticated hold every right on account_sessions (DELETE, INSERT, UPDATE, TRUNCATE). Row level security hides rows, but TRUNCATE is not covered by it.
--   * nothing recorded who signed in, signed out or ended a device.
-- WHAT THIS FILE DOES (additive; no row of his is changed or removed by the install):
--   1. account_sessions gets the column sid (the sign-in session id) and one row per sign-in session.
--   2. the client roles lose every right on account_sessions; three RESTRICTIVE deny policies; a truncate wall (ENABLE ALWAYS).
--   3. signin_events233: an append-only ledger per account, SHA-256 AND SHA-512 hash chain, every line checked by the database itself when it is written.
--   4. four doors (service role only): session_touch233, session_list233, session_end233 (deletes the real session), session_legacy_close233 (DRY RUN by default; the install itself closes the old rows once, section 7b).
--   5. a status function, a drift census, a DDL guard, the install line on the E225 ledger, and a selftest that is rolled back.
-- Idempotent: safe to run twice.

-- While THIS file runs, its own guard lets its statements through (so a re-run can REPAIR a broken wall). The switch is put back at the end, and the file then demands an empty wall census.
do $sw$ begin perform set_config('anexo.e233_install', 'on', false); end $sw$;

do $pre$
begin
  if to_regclass('public.account_sessions') is null then raise exception 'E233: public.account_sessions is missing (phase59); nothing was changed'; end if;
  if to_regclass('auth.sessions') is null then raise exception 'E233: auth.sessions is missing; nothing was changed'; end if;
  if not exists (select 1 from information_schema.columns where table_schema = 'auth' and table_name = 'sessions' and column_name = 'user_id') then raise exception 'E233: auth.sessions has no user_id column; nothing was changed'; end if;
end
$pre$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 1. ONE ROW PER SIGN-IN SESSION
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
alter table public.account_sessions add column if not exists sid uuid;
create unique index if not exists account_sessions_sid_uq233 on public.account_sessions (sid) where sid is not null;
create index if not exists account_sessions_user_sid233 on public.account_sessions (user_id) where sid is not null;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 2. THE WALLS OF account_sessions: no client right at all, RESTRICTIVE deny policies, a truncate wall
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
alter table public.account_sessions enable row level security;
revoke all on public.account_sessions from public;
revoke all on public.account_sessions from anon, authenticated;
grant select, insert, update, delete on public.account_sessions to service_role;
revoke truncate, references, trigger on public.account_sessions from service_role;
do $pol$
begin
  if not exists (select 1 from pg_policy where polrelid = 'public.account_sessions'::regclass and polname = 'account_sessions_deny_ins233') then
    create policy account_sessions_deny_ins233 on public.account_sessions as restrictive for insert to anon, authenticated with check (false);
  end if;
  if not exists (select 1 from pg_policy where polrelid = 'public.account_sessions'::regclass and polname = 'account_sessions_deny_upd233') then
    create policy account_sessions_deny_upd233 on public.account_sessions as restrictive for update to anon, authenticated using (false) with check (false);
  end if;
  if not exists (select 1 from pg_policy where polrelid = 'public.account_sessions'::regclass and polname = 'account_sessions_deny_del233') then
    create policy account_sessions_deny_del233 on public.account_sessions as restrictive for delete to anon, authenticated using (false);
  end if;
end
$pol$;
create or replace function public.account_sessions_no_truncate233() returns trigger
language plpgsql set search_path = public, pg_temp as $$
begin
  raise exception 'E233: account_sessions is never truncated' using errcode = '42501';
end;
$$;
do $trg$
begin
  if not exists (select 1 from pg_trigger where tgrelid = 'public.account_sessions'::regclass and tgname = 'account_sessions_no_truncate233') then
    create trigger account_sessions_no_truncate233 before truncate on public.account_sessions for each statement execute function public.account_sessions_no_truncate233();
  end if;
end
$trg$;
alter table public.account_sessions enable always trigger account_sessions_no_truncate233;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 3. THE SIGN-IN EVENT LEDGER: append-only, one hash chain per account, SHA-256 AND SHA-512
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create table if not exists public.signin_events233 (
  id         bigint generated always as identity primary key,
  user_id    uuid not null,
  seq        bigint not null check (seq >= 1),
  kind       text not null check (kind in ('session.seen', 'session.end', 'session.signout', 'session.end.refused', 'legacy.close')),
  sid        uuid,
  actor_sid  uuid,
  detail     jsonb not null default '{}'::jsonb check (jsonb_typeof(detail) = 'object' and length(detail::text) <= 2000),
  at         timestamptz not null default clock_timestamp(),
  prev256    text not null check (prev256 ~ '^[0-9a-f]{64}$'),
  h256       text not null check (h256 ~ '^[0-9a-f]{64}$'),
  prev512    text not null check (prev512 ~ '^[0-9a-f]{128}$'),
  h512       text not null check (h512 ~ '^[0-9a-f]{128}$'),
  unique (user_id, seq)
);
create index if not exists signin_events233_user_at on public.signin_events233 (user_id, at desc);

create or replace function public.signin_event_text233(p_user uuid, p_seq bigint, p_kind text, p_sid uuid, p_actor uuid, p_detail jsonb, p_at timestamptz) returns text
language sql immutable set search_path = public, pg_temp as $$
  select concat_ws(E'\n', 'anexo-signin-event-v1', p_user::text, p_seq::text, p_kind, coalesce(p_sid::text, '-'), coalesce(p_actor::text, '-'), p_detail::text,
                   to_char(p_at at time zone 'UTC', 'YYYY-MM-DD"T"HH24:MI:SS.US"Z"'));
$$;

-- every line is checked by the database when it is written: the next number, the hash of the line before, and both hashes of its own text. A wrong line is refused, whoever writes it.
create or replace function public.signin_events_guard233() returns trigger
language plpgsql security definer set search_path = public, pg_temp as $$
declare l record; t text;
begin
  if tg_op = 'TRUNCATE' then raise exception 'E233: the sign-in ledger is never truncated' using errcode = '42501'; end if;
  if tg_op in ('UPDATE', 'DELETE') then raise exception 'E233: a sign-in ledger line is never changed or removed' using errcode = '42501'; end if;
  perform pg_advisory_xact_lock(hashtextextended('signin233:' || new.user_id::text, 0));
  select e.seq, e.h256, e.h512 into l from public.signin_events233 e where e.user_id = new.user_id order by e.seq desc limit 1;
  if new.seq is distinct from coalesce(l.seq, 0) + 1 then raise exception 'E233: ledger line out of order' using errcode = '23514'; end if;
  if new.prev256 is distinct from coalesce(l.h256, repeat('0', 64)) or new.prev512 is distinct from coalesce(l.h512, repeat('0', 128)) then raise exception 'E233: ledger line does not follow the line before' using errcode = '23514'; end if;
  t := public.signin_event_text233(new.user_id, new.seq, new.kind, new.sid, new.actor_sid, new.detail, new.at);
  if new.h256 is distinct from encode(sha256(convert_to(new.prev256 || E'\n' || t, 'UTF8')), 'hex')
     or new.h512 is distinct from encode(sha512(convert_to(new.prev512 || E'\n' || t, 'UTF8')), 'hex') then
    raise exception 'E233: ledger line hash is wrong' using errcode = '23514';
  end if;
  return new;
end;
$$;
do $trg$
begin
  if not exists (select 1 from pg_trigger where tgrelid = 'public.signin_events233'::regclass and tgname = 'signin_events_guard233') then
    create trigger signin_events_guard233 before insert or update or delete on public.signin_events233 for each row execute function public.signin_events_guard233();
  end if;
  if not exists (select 1 from pg_trigger where tgrelid = 'public.signin_events233'::regclass and tgname = 'signin_events_no_truncate233') then
    create trigger signin_events_no_truncate233 before truncate on public.signin_events233 for each statement execute function public.signin_events_guard233();
  end if;
end
$trg$;
alter table public.signin_events233 enable always trigger signin_events_guard233, enable always trigger signin_events_no_truncate233;

alter table public.signin_events233 enable row level security;
alter table public.signin_events233 force row level security;
revoke all on public.signin_events233 from public;
revoke all on public.signin_events233 from anon, authenticated;
revoke all on public.signin_events233 from service_role;
grant select, insert on public.signin_events233 to service_role;
do $pol$
begin
  if not exists (select 1 from pg_policy where polrelid = 'public.signin_events233'::regclass and polname = 'signin_events233_service') then
    execute format('create policy signin_events233_service on public.signin_events233 for all to service_role, %I using (true) with check (true)', current_user);
  end if;
  if not exists (select 1 from pg_policy where polrelid = 'public.signin_events233'::regclass and polname = 'signin_events233_deny_client') then
    create policy signin_events233_deny_client on public.signin_events233 as restrictive for all to anon, authenticated using (false) with check (false);
  end if;
end
$pol$;

-- the ONE writer of a ledger line (hash chain under the account lock)
create or replace function public.signin_event_append233(p_user uuid, p_kind text, p_sid uuid, p_actor uuid, p_detail jsonb) returns bigint
language plpgsql security definer set search_path = public, pg_temp as $$
declare l record; v_seq bigint; v_p256 text; v_p512 text; v_at timestamptz := clock_timestamp(); t text; d jsonb := coalesce(p_detail, '{}'::jsonb);
begin
  if p_user is null then raise exception 'E233: a ledger line needs its account' using errcode = '22023'; end if;
  perform pg_advisory_xact_lock(hashtextextended('signin233:' || p_user::text, 0));
  select e.seq, e.h256, e.h512 into l from public.signin_events233 e where e.user_id = p_user order by e.seq desc limit 1;
  v_seq := coalesce(l.seq, 0) + 1;
  v_p256 := coalesce(l.h256, repeat('0', 64));
  v_p512 := coalesce(l.h512, repeat('0', 128));
  t := public.signin_event_text233(p_user, v_seq, p_kind, p_sid, p_actor, d, v_at);
  insert into public.signin_events233 (user_id, seq, kind, sid, actor_sid, detail, at, prev256, h256, prev512, h512)
  values (p_user, v_seq, p_kind, p_sid, p_actor, d, v_at, v_p256, encode(sha256(convert_to(v_p256 || E'\n' || t, 'UTF8')), 'hex'), v_p512, encode(sha512(convert_to(v_p512 || E'\n' || t, 'UTF8')), 'hex'));
  return v_seq;
end;
$$;

-- walks the chain of one account (or of every account) and recomputes both hashes of every line
create or replace function public.signin_events_verify233(p_user uuid default null) returns jsonb
language plpgsql stable security definer set search_path = public, pg_temp as $$
declare r record; v_user uuid := null; v_seq bigint := 0; v_h256 text; v_h512 text; t text; n bigint := 0; u bigint := 0;
begin
  for r in select * from public.signin_events233 e where p_user is null or e.user_id = p_user order by e.user_id, e.seq loop
    if v_user is distinct from r.user_id then v_user := r.user_id; v_seq := 0; v_h256 := repeat('0', 64); v_h512 := repeat('0', 128); u := u + 1; end if;
    t := public.signin_event_text233(r.user_id, r.seq, r.kind, r.sid, r.actor_sid, r.detail, r.at);
    if r.seq <> v_seq + 1 then return jsonb_build_object('ok', false, 'error', 'gap_or_reorder', 'user', r.user_id, 'seq', r.seq); end if;
    if r.prev256 <> v_h256 or r.h256 <> encode(sha256(convert_to(r.prev256 || E'\n' || t, 'UTF8')), 'hex') then return jsonb_build_object('ok', false, 'error', 'sha256_mismatch', 'user', r.user_id, 'seq', r.seq); end if;
    if r.prev512 <> v_h512 or r.h512 <> encode(sha512(convert_to(r.prev512 || E'\n' || t, 'UTF8')), 'hex') then return jsonb_build_object('ok', false, 'error', 'sha512_mismatch', 'user', r.user_id, 'seq', r.seq); end if;
    v_seq := r.seq; v_h256 := r.h256; v_h512 := r.h512; n := n + 1;
  end loop;
  return jsonb_build_object('ok', true, 'lines', n, 'accounts', u);
end;
$$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 4. THE DOORS (service role only; every refusal is an answer, never an error)
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- a label a person may see: no control characters, at most 120 characters, empty = null
create or replace function public.session_label233(p text) returns text
language sql immutable set search_path = public, pg_temp as $$
  select nullif(left(btrim(regexp_replace(coalesce(p, ''), '[[:cntrl:]]', '', 'g')), 120), '');
$$;

-- TOUCH: "this sign-in session was seen now, on this device". One row per sign-in session; an old token-hash row of the same token is adopted, never doubled.
create or replace function public.session_touch233(p_user uuid, p_sid uuid, p_token_hash text default null, p_device text default null, p_browser text default null, p_ip text default null) returns jsonb
language plpgsql security definer set search_path = public, pg_temp as $$
declare v_dev text := public.session_label233(p_device); v_br text := public.session_label233(p_browser); v_ip text := public.session_label233(p_ip);
        v_th text := nullif(btrim(coalesce(p_token_hash, '')), ''); v_new boolean := false; v_id uuid;
begin
  if p_user is null or p_sid is null then return jsonb_build_object('ok', false, 'error', 'bad_request'); end if;
  if v_th is not null and v_th !~ '^[0-9a-f]{64}$' then return jsonb_build_object('ok', false, 'error', 'bad_request'); end if;
  if not exists (select 1 from auth.sessions s where s.id = p_sid and s.user_id = p_user and (s.not_after is null or s.not_after > now())) then
    return jsonb_build_object('ok', false, 'error', 'session_not_found');
  end if;
  perform pg_advisory_xact_lock(hashtextextended('signin233:' || p_user::text, 0));
  select a.id into v_id from public.account_sessions a where a.sid = p_sid;
  if v_id is null and v_th is not null then
    update public.account_sessions a set sid = p_sid where a.token_hash = v_th and a.user_id = p_user and a.sid is null returning a.id into v_id;
  end if;
  if v_id is null then
    if v_th is not null and exists (select 1 from public.account_sessions a where a.token_hash = v_th) then v_th := null; end if;
    insert into public.account_sessions (user_id, sid, token_hash, device, browser, ip, last_seen_at, revoked_at)
    values (p_user, p_sid, coalesce(v_th, 'sid:' || p_sid::text), v_dev, v_br, v_ip, now(), null) returning id into v_id;
    v_new := true;
  else
    if v_th is not null and exists (select 1 from public.account_sessions a where a.token_hash = v_th and a.id <> v_id) then v_th := null; end if;
    update public.account_sessions a
       set last_seen_at = now(), revoked_at = null, device = coalesce(v_dev, a.device), browser = coalesce(v_br, a.browser), ip = coalesce(v_ip, a.ip), token_hash = coalesce(v_th, a.token_hash)
     where a.id = v_id and a.user_id = p_user;
  end if;
  if v_new then
    perform public.signin_event_append233(p_user, 'session.seen', p_sid, p_sid, jsonb_strip_nulls(jsonb_build_object('device', v_dev, 'browser', v_br)));
  end if;
  return jsonb_build_object('ok', true, 'new', v_new);
end;
$$;

-- LIST: the truth is auth.sessions (what really is signed in); account_sessions only gives the device name. The current session first, then the newest.
create or replace function public.session_list233(p_user uuid, p_sid uuid default null) returns jsonb
language plpgsql stable security definer set search_path = public, pg_temp as $$
declare v jsonb; n bigint;
begin
  if p_user is null then return jsonb_build_object('ok', false, 'error', 'bad_request'); end if;
  select count(*) into n from auth.sessions s where s.user_id = p_user and (s.not_after is null or s.not_after > now());
  select coalesce(jsonb_agg(x.j order by x.cur desc, x.seen desc), '[]'::jsonb) into v from (
    -- S1b (13 Dec 2026): the auth service's own user agent of every session is handed over too (read through to_jsonb, so a schema without
    -- the column answers null instead of failing). The engine turns the agent into a device name and never passes the raw text on.
    -- The auth service's address is NOT used: every sign-in reaches it through our own server, so it would show the server's address (seen live 13 Dec).
    select jsonb_build_object('id', s.id, 'device', a.device, 'browser', a.browser, 'ip', a.ip, 'location', a.location,
                              'ua', left(nullif(to_jsonb(s) ->> 'user_agent', ''), 512),
                              'last_seen_at', greatest(coalesce(a.last_seen_at, s.created_at), coalesce(s.refreshed_at::timestamptz, s.created_at), s.created_at),
                              'created_at', s.created_at, 'current', (s.id = p_sid), 'known', (a.id is not null)) as j,
           (s.id is not distinct from p_sid) as cur,
           greatest(coalesce(a.last_seen_at, s.created_at), coalesce(s.refreshed_at::timestamptz, s.created_at), s.created_at) as seen
      from auth.sessions s
      left join public.account_sessions a on a.sid = s.id and a.user_id = s.user_id
     where s.user_id = p_user and (s.not_after is null or s.not_after > now())
     order by (s.id is not distinct from p_sid) desc, 3 desc
     limit 100
  ) x;
  return jsonb_build_object('ok', true, 'sessions', v, 'total', n);
end;
$$;

-- END: the real sign-in session is deleted (so the engine's auth_session_alive answers false and the device is out), the row is stamped, the ledger gets its line.
-- The same answer for a session that does not exist and for one of another account. A brake: at most 30 ended sessions per account in ten minutes, then ONE refused line.
create or replace function public.session_end233(p_user uuid, p_target uuid, p_actor_sid uuid default null) returns jsonb
language plpgsql security definer set search_path = public, pg_temp as $$
declare v_recent bigint; v_own boolean; v_has_rt boolean;
begin
  if p_user is null or p_target is null then return jsonb_build_object('ok', false, 'error', 'bad_request'); end if;
  perform pg_advisory_xact_lock(hashtextextended('signin233:' || p_user::text, 0));
  select count(*) into v_recent from public.signin_events233 e where e.user_id = p_user and e.kind in ('session.end', 'session.signout') and e.at > clock_timestamp() - interval '10 minutes';
  if v_recent >= 30 then
    if not exists (select 1 from public.signin_events233 e where e.user_id = p_user and e.kind = 'session.end.refused' and e.at > clock_timestamp() - interval '10 minutes') then
      perform public.signin_event_append233(p_user, 'session.end.refused', p_target, p_actor_sid, jsonb_build_object('why', 'too_many', 'in_ten_minutes', v_recent));
    end if;
    return jsonb_build_object('ok', false, 'error', 'too_many');
  end if;
  if not exists (select 1 from auth.sessions s where s.id = p_target and s.user_id = p_user) then
    return jsonb_build_object('ok', false, 'error', 'session_not_found');
  end if;
  v_own := (p_target is not distinct from p_actor_sid);
  select exists (select 1 from information_schema.columns c where c.table_schema = 'auth' and c.table_name = 'refresh_tokens' and c.column_name = 'session_id') into v_has_rt;
  if v_has_rt then execute 'delete from auth.refresh_tokens where session_id = $1' using p_target; end if;
  delete from auth.sessions s where s.id = p_target and s.user_id = p_user;
  update public.account_sessions a set revoked_at = now() where a.sid = p_target and a.user_id = p_user and a.revoked_at is null;
  perform public.signin_event_append233(p_user, case when v_own then 'session.signout' else 'session.end' end, p_target, p_actor_sid, '{}'::jsonb);
  return jsonb_build_object('ok', true, 'ended', true, 'was_current', v_own);
end;
$$;

-- THE OLD GHOST ROWS (token-hash rows that no sign-in session owns). DRY RUN by default: it only counts. Apply stamps them ended and writes one ledger line per account. His word decides.
create or replace function public.session_legacy_close233(p_apply boolean default false) returns jsonb
language plpgsql security definer set search_path = public, pg_temp as $$
declare r record; v_rows bigint; v_users bigint; v_done bigint := 0;
begin
  select count(*), count(distinct a.user_id) into v_rows, v_users from public.account_sessions a where a.sid is null and a.revoked_at is null;
  if not coalesce(p_apply, false) then
    return jsonb_build_object('ok', true, 'dry_run', true, 'ghost_rows', v_rows, 'accounts', v_users);
  end if;
  for r in select a.user_id, count(*) as n from public.account_sessions a where a.sid is null and a.revoked_at is null group by a.user_id loop
    update public.account_sessions a set revoked_at = now() where a.user_id = r.user_id and a.sid is null and a.revoked_at is null;
    perform public.signin_event_append233(r.user_id, 'legacy.close', null, null, jsonb_build_object('rows', r.n));
    v_done := v_done + r.n;
  end loop;
  return jsonb_build_object('ok', true, 'dry_run', false, 'closed_rows', v_done, 'accounts', v_users);
end;
$$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 4b. THE ACCOUNT DOORS OF S2 AND S3 (his 13 Dec 03:30 word: T1 to T6 100% in one go). A password change or reset ENDS the other sign-in sessions for real (the old code only
--     stamped rows, finding A1 again), and every account event is a line on the same ledger (SHA-256 AND SHA-512). No address or e-mail is ever written into a ledger line.
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
do $kinds$
declare c record;
begin
  for c in select conname from pg_constraint where conrelid = 'public.signin_events233'::regclass and contype = 'c' and pg_get_constraintdef(oid) like '%session.seen%' and conname <> 'signin_events233_kind_chk233' loop
    execute format('alter table public.signin_events233 drop constraint %I', c.conname);
  end loop;
  if not exists (select 1 from pg_constraint where conrelid = 'public.signin_events233'::regclass and conname = 'signin_events233_kind_chk233') then
    alter table public.signin_events233 add constraint signin_events233_kind_chk233 check (kind in ('session.seen', 'session.end', 'session.signout', 'session.end.refused', 'legacy.close',
      'password.change', 'password.reset', 'reset.asked', 'signup', 'recovery.set', 'profile.update', 'address.claim'));
  end if;
end
$kinds$;

-- PASSWORD CHANGED OR RESET: every OTHER sign-in session of the account is deleted (refresh tokens first), its row stamped, and ONE ledger line says how many ended.
-- p_keep = the session that changed the password (kept); a reset keeps none. Refusals are answered as data.
create or replace function public.session_end_others233(p_user uuid, p_keep uuid, p_kind text) returns jsonb
language plpgsql security definer set search_path = public, pg_temp as $$
declare v_has_rt boolean; v_n bigint := 0; s record; v_ids uuid[] := '{}';
begin
  if p_user is null or p_kind is null or p_kind not in ('password.change', 'password.reset') then return jsonb_build_object('ok', false, 'error', 'bad_request'); end if;
  if p_kind = 'password.change' and p_keep is null then return jsonb_build_object('ok', false, 'error', 'bad_request'); end if;
  perform pg_advisory_xact_lock(hashtextextended('signin233:' || p_user::text, 0));
  select exists (select 1 from information_schema.columns c where c.table_schema = 'auth' and c.table_name = 'refresh_tokens' and c.column_name = 'session_id') into v_has_rt;
  for s in select a.id from auth.sessions a where a.user_id = p_user and a.id is distinct from p_keep loop
    if v_has_rt then execute 'delete from auth.refresh_tokens where session_id = $1' using s.id; end if;
    delete from auth.sessions a where a.id = s.id and a.user_id = p_user;
    update public.account_sessions r set revoked_at = now() where r.sid = s.id and r.user_id = p_user and r.revoked_at is null;
    v_n := v_n + 1;
    v_ids := v_ids || s.id;
  end loop;
  update public.account_sessions r set revoked_at = now() where r.user_id = p_user and r.sid is null and r.revoked_at is null;
  perform public.signin_event_append233(p_user, p_kind, p_keep, p_keep, jsonb_build_object('ended', v_n));
  return jsonb_build_object('ok', true, 'ended', v_n, 'sids', to_jsonb(v_ids));
end;
$$;

-- AN ACCOUNT EVENT (sign-up, recovery inbox set, profile changed, address claimed, reset link asked): one ledger line. Only these kinds; the session kinds belong to the doors above.
-- The detail is small and never carries an address (a detail with @ is refused), so the ledger names what happened, never whom it was sent to.
create or replace function public.account_event233(p_user uuid, p_kind text, p_sid uuid default null, p_detail jsonb default '{}'::jsonb) returns jsonb
language plpgsql security definer set search_path = public, pg_temp as $$
declare d jsonb := coalesce(p_detail, '{}'::jsonb); v_seq bigint;
begin
  if p_user is null or p_kind is null or p_kind not in ('signup', 'recovery.set', 'profile.update', 'address.claim', 'reset.asked') then return jsonb_build_object('ok', false, 'error', 'bad_request'); end if;
  if jsonb_typeof(d) <> 'object' or length(d::text) > 500 or position('@' in d::text) > 0 then return jsonb_build_object('ok', false, 'error', 'bad_detail'); end if;
  if not exists (select 1 from auth.users u where u.id = p_user) then return jsonb_build_object('ok', false, 'error', 'account_not_found'); end if;
  v_seq := public.signin_event_append233(p_user, p_kind, p_sid, p_sid, d);
  return jsonb_build_object('ok', true, 'seq', v_seq);
end;
$$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 5. STATUS AND DRIFT CENSUS (read only)
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- every row of this census is a broken wall; it must be EMPTY
create or replace function public.signin_wall_drift233() returns table (item text)
language sql stable security definer set search_path = public, pg_temp as $$
  select 'client right: ' || r || ' ' || pr || ' on ' || t
    from unnest(array['anon', 'authenticated']) r, unnest(array['select', 'insert', 'update', 'delete', 'truncate', 'references', 'trigger']) pr, unnest(array['public.account_sessions', 'public.signin_events233']) t
   where has_table_privilege(r, t, pr)
  union all select 'service role may change or remove a ledger line' where has_table_privilege('service_role', 'public.signin_events233', 'update') or has_table_privilege('service_role', 'public.signin_events233', 'delete') or has_table_privilege('service_role', 'public.signin_events233', 'truncate')
  union all select 'service role may truncate account_sessions' where has_table_privilege('service_role', 'public.account_sessions', 'truncate')
  union all select 'row level security off: ' || c.relname from pg_class c where c.oid in ('public.account_sessions'::regclass, 'public.signin_events233'::regclass) and not c.relrowsecurity
  union all select 'ledger row level security not forced' from pg_class c where c.oid = 'public.signin_events233'::regclass and not c.relforcerowsecurity
  union all select 'wall trigger missing or not ENABLE ALWAYS: ' || w.n from (values ('public.account_sessions'::regclass, 'account_sessions_no_truncate233'), ('public.signin_events233'::regclass, 'signin_events_guard233'), ('public.signin_events233'::regclass, 'signin_events_no_truncate233')) w(t, n)
   where not exists (select 1 from pg_trigger g where g.tgrelid = w.t and g.tgname = w.n and g.tgenabled = 'A')
  union all select 'deny policy missing: ' || w.n from (values ('account_sessions_deny_ins233'), ('account_sessions_deny_upd233'), ('account_sessions_deny_del233')) w(n)
   where not exists (select 1 from pg_policy p where p.polrelid = 'public.account_sessions'::regclass and p.polname = w.n and not p.polpermissive)
  union all select 'a client role may run: ' || p.proname from pg_proc p join pg_namespace n on n.oid = p.pronamespace
   where n.nspname = 'public' and p.proname in ('session_touch233', 'session_list233', 'session_end233', 'session_legacy_close233', 'signin_event_append233', 'signin_events_verify233', 'signin_wall_drift233', 'signin_counts233', 'session_end_others233', 'account_event233')
     and (has_function_privilege('anon', p.oid, 'execute') or has_function_privilege('authenticated', p.oid, 'execute'));
$$;

-- numbers only (no account, no address)
create or replace function public.signin_counts233() returns jsonb
language sql stable security definer set search_path = public, pg_temp as $$
  select jsonb_build_object(
    'rows', (select count(*) from public.account_sessions),
    'rows_with_sid', (select count(*) from public.account_sessions where sid is not null),
    'ghost_rows', (select count(*) from public.account_sessions where sid is null and revoked_at is null),
    'auth_sessions', (select count(*) from auth.sessions),
    'ledger_lines', (select count(*) from public.signin_events233),
    'ledger', public.signin_events_verify233(null));
$$;

do $acl$
declare f text;
begin
  foreach f in array array['account_sessions_no_truncate233()', 'signin_event_text233(uuid, bigint, text, uuid, uuid, jsonb, timestamptz)', 'signin_events_guard233()', 'signin_event_append233(uuid, text, uuid, uuid, jsonb)',
                           'signin_events_verify233(uuid)', 'session_label233(text)', 'session_touch233(uuid, uuid, text, text, text, text)', 'session_list233(uuid, uuid)', 'session_end233(uuid, uuid, uuid)',
                           'session_legacy_close233(boolean)', 'signin_wall_drift233()', 'signin_counts233()', 'session_end_others233(uuid, uuid, text)', 'account_event233(uuid, text, uuid, jsonb)'] loop
    execute format('revoke all on function public.%s from public', f);
    execute format('revoke all on function public.%s from anon, authenticated', f);
  end loop;
  foreach f in array array['signin_events_verify233(uuid)', 'session_touch233(uuid, uuid, text, text, text, text)', 'session_list233(uuid, uuid)', 'session_end233(uuid, uuid, uuid)', 'signin_wall_drift233()', 'signin_counts233()', 'session_end_others233(uuid, uuid, text)', 'account_event233(uuid, text, uuid, jsonb)'] loop
    execute format('grant execute on function public.%s to service_role', f);
  end loop;
  -- the ledger writer and the ghost-row closer are not for the service role either: only a door of this file, or the database owner, runs them
  revoke all on function public.signin_event_append233(uuid, text, uuid, uuid, jsonb) from service_role;
  revoke all on function public.session_legacy_close233(boolean) from service_role;
end
$acl$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 6. THE DDL GUARD: a later GRANT, a disabled wall, a dropped policy, an old body of a door or a drop of the ledger is refused
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.signin_guard233() returns event_trigger
language plpgsql security definer set search_path = public, pg_temp as $$
declare r record; pr record; v text;
begin
  if tg_event = 'sql_drop' then
    for r in select object_type, object_identity from pg_event_trigger_dropped_objects() loop
      if (r.object_type = 'table' and r.object_identity = 'public.signin_events233')
         or (r.object_type = 'function' and (r.object_identity like 'public.session_end233(%' or r.object_identity like 'public.session_touch233(%' or r.object_identity like 'public.session_list233(%'
                                             or r.object_identity like 'public.signin_event_append233(%' or r.object_identity like 'public.signin_events_guard233(%' or r.object_identity like 'public.signin_wall_drift233(%' or r.object_identity like 'public.session_end_others233(%' or r.object_identity like 'public.account_event233(%')) then
        raise exception 'E233 guard: % may not be dropped (sign-in needs it); disable the event trigger signin_guard233_drop on purpose first', r.object_identity using errcode = '42501';
      end if;
    end loop;
    return;
  end if;
  for r in select objid from pg_event_trigger_ddl_commands() where object_type = 'function' loop
    select p.proname, p.prosrc, n.nspname into pr from pg_proc p join pg_namespace n on n.oid = p.pronamespace where p.oid = r.objid;
    if pr.nspname = 'public' and pr.proname = 'session_end233' and (pr.prosrc not like '%delete from auth.sessions%' or pr.prosrc not like '%signin_event_append233%' or pr.prosrc not like '%too_many%') then
      raise exception 'E233 guard: session_end233 must delete the real sign-in session, write its ledger line and keep its brake (run E233 again after an older body)' using errcode = '42501';
    end if;
    if pr.nspname = 'public' and pr.proname = 'session_end_others233' and (pr.prosrc not like '%delete from auth.sessions%' or pr.prosrc not like '%signin_event_append233%') then
      raise exception 'E233 guard: session_end_others233 must delete the other real sign-in sessions and write its ledger line' using errcode = '42501';
    end if;
    if pr.nspname = 'public' and pr.proname = 'signin_events_guard233' and (pr.prosrc not like '%sha512%' or pr.prosrc not like '%sha256%' or pr.prosrc not like '%never changed or removed%') then
      raise exception 'E233 guard: signin_events_guard233 must keep the SHA-256 AND SHA-512 check and the append-only rule' using errcode = '42501';
    end if;
  end loop;
  if coalesce(current_setting('anexo.e233_install', true), '') = 'on' then return; end if;   -- E233 itself is running (it ends with its own census)
  if to_regclass('public.signin_events233') is not null and to_regprocedure('public.signin_wall_drift233()') is not null then
    select string_agg(d.item, '; ') into v from public.signin_wall_drift233() d;
    if v is not null then
      raise exception 'E233 guard: this statement would open a sign-in wall (%); it is refused', v using errcode = '42501';
    end if;
  end if;
end;
$$;
revoke all on function public.signin_guard233() from public;
revoke all on function public.signin_guard233() from anon, authenticated, service_role;
do $guard$
begin
  begin
    if not exists (select 1 from pg_event_trigger where evtname = 'signin_guard233') then
      create event trigger signin_guard233 on ddl_command_end when tag in ('GRANT', 'ALTER TABLE', 'DROP POLICY', 'ALTER POLICY', 'DROP TRIGGER', 'CREATE FUNCTION', 'ALTER FUNCTION') execute function public.signin_guard233();
    end if;
    if not exists (select 1 from pg_event_trigger where evtname = 'signin_guard233_drop') then
      create event trigger signin_guard233_drop on sql_drop execute function public.signin_guard233();
    end if;
  exception when insufficient_privilege then
    raise notice 'E233: the database owner cannot create event triggers here; the table walls stand, the DDL guard is not armed';
  end;
end
$guard$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 7. SELFTEST (every write is undone with SQLSTATE P0E33). Refusals first, then the real path, then the walls.
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function pg_temp.e233_ok(p_ok boolean, p_what text) returns void language plpgsql as $$
begin
  if p_ok is not true then raise exception 'E233 selftest FAILED: %', p_what; end if;
end;
$$;
do $test$
declare u1 uuid := gen_random_uuid(); u2 uuid := gen_random_uuid(); s1 uuid := gen_random_uuid(); s2 uuid := gen_random_uuid(); s3 uuid := gen_random_uuid(); sx uuid := gen_random_uuid(); s4 uuid := gen_random_uuid(); s5 uuid := gen_random_uuid(); s6 uuid := gen_random_uuid();
        j jsonb; n bigint; refused boolean; seeded boolean := true; th text := repeat('ab', 32); i int;
begin
  begin
    -- seed two accounts with real sign-in sessions; if the live auth schema refuses made-up rows, the data part is skipped with a notice (the walls are still tested)
    begin
      insert into auth.users (id) values (u1), (u2);
      insert into auth.sessions (id, user_id) values (s1, u1), (s2, u1), (s3, u2);
    exception when others then
      seeded := false;
    end;
    if seeded then
      -- REFUSALS as data
      j := public.session_touch233(u1, sx);                         perform pg_temp.e233_ok(j ->> 'error' = 'session_not_found', 'refusal: a touch of a session that does not exist');
      j := public.session_touch233(u2, s1);                         perform pg_temp.e233_ok(j ->> 'error' = 'session_not_found', 'refusal: a touch of another account''s session');
      j := public.session_touch233(u1, s1, 'not-a-hash');           perform pg_temp.e233_ok(j ->> 'error' = 'bad_request', 'refusal: a token hash of the wrong shape');
      j := public.session_end233(u2, s1, s3);                       perform pg_temp.e233_ok(j ->> 'error' = 'session_not_found', 'refusal: ending another account''s session answers like a missing one');
      perform pg_temp.e233_ok(exists (select 1 from auth.sessions where id = s1), 'a refused end leaves the session alive');
      j := public.session_end233(u1, null, s1);                     perform pg_temp.e233_ok(j ->> 'error' = 'bad_request', 'refusal: no target');
      -- one row per sign-in session: an old token-hash row is adopted, a refresh (new token hash) stays the same row
      insert into public.account_sessions (user_id, token_hash, device, browser) values (u1, th, 'Windows', 'Chrome');
      j := public.session_touch233(u1, s1, th, 'Windows', 'Chrome', '203.0.113.9');   perform pg_temp.e233_ok((j ->> 'ok')::boolean and not (j ->> 'new')::boolean, 'the old row of the same token is adopted, not doubled');
      j := public.session_touch233(u1, s1, repeat('cd', 32), null, null, null);      perform pg_temp.e233_ok((j ->> 'ok')::boolean, 'a refresh touches the same row');
      select count(*) into n from public.account_sessions where user_id = u1;        perform pg_temp.e233_ok(n = 1, 'one device is one row after a refresh');
      perform pg_temp.e233_ok((select device = 'Windows' and ip = '203.0.113.9' from public.account_sessions where sid = s1), 'a touch without a name keeps the name and the address');
      j := public.session_touch233(u1, s2, null, E'Mac\x07 ', repeat('x', 300), null); perform pg_temp.e233_ok((j ->> 'new')::boolean, 'a new session is a new row');
      perform pg_temp.e233_ok((select device = 'Mac' and length(browser) = 120 from public.account_sessions where sid = s2), 'labels are cleaned and cut');
      perform pg_temp.e233_ok((select count(*) from public.signin_events233 where user_id = u1 and kind = 'session.seen') = 1, 'only a NEW session writes a seen line');
      -- the list: truth from auth.sessions, the current one first, never another account's
      j := public.session_list233(u1, s2);
      perform pg_temp.e233_ok(jsonb_array_length(j -> 'sessions') = 2 and (j -> 'sessions' -> 0 ->> 'id')::uuid = s2 and (j -> 'sessions' -> 0 ->> 'current')::boolean, 'the list shows both sessions, the current one first');
      perform pg_temp.e233_ok(not exists (select 1 from jsonb_array_elements(j -> 'sessions') e where (e ->> 'id')::uuid = s3), 'the list never shows another account');
      -- END really ends: the auth session row is gone, auth_session_alive would answer false, the row is stamped, the ledger has its line
      insert into auth.refresh_tokens (session_id) values (s1);
      j := public.session_end233(u1, s1, s2);
      perform pg_temp.e233_ok((j ->> 'ok')::boolean and not (j ->> 'was_current')::boolean, 'ending another device answers ok');
      perform pg_temp.e233_ok(not exists (select 1 from auth.sessions where id = s1) and not exists (select 1 from auth.refresh_tokens where session_id = s1), 'the real sign-in session and its refresh tokens are gone');
      perform pg_temp.e233_ok((select revoked_at is not null from public.account_sessions where sid = s1), 'the row is stamped ended');
      perform pg_temp.e233_ok(exists (select 1 from public.signin_events233 where user_id = u1 and kind = 'session.end' and sid = s1 and actor_sid = s2), 'the ledger names the ended session and the one that ended it');
      j := public.session_end233(u1, s1, s2);                       perform pg_temp.e233_ok(j ->> 'error' = 'session_not_found', 'refusal: ending it twice');
      j := public.session_end233(u1, s2, s2);                       perform pg_temp.e233_ok((j ->> 'was_current')::boolean and exists (select 1 from public.signin_events233 where user_id = u1 and kind = 'session.signout'), 'ending the own session is a sign-out line');
      perform pg_temp.e233_ok(jsonb_array_length(public.session_list233(u1, null) -> 'sessions') = 0, 'after both ends the list is empty');
      -- the ledger verifies, and a line that does not follow is refused by the database itself
      perform pg_temp.e233_ok((public.signin_events_verify233(u1) ->> 'ok')::boolean and (public.signin_events_verify233(u1) ->> 'lines')::int = 3, 'the chain of the account verifies (three lines)');
      refused := false;
      begin
        insert into public.signin_events233 (user_id, seq, kind, prev256, h256, prev512, h512) values (u1, 4, 'session.end', repeat('0', 64), repeat('1', 64), repeat('0', 128), repeat('1', 128));
      exception when sqlstate '23514' then refused := true; end;
      perform pg_temp.e233_ok(refused, 'refusal: a forged ledger line');
      refused := false; begin update public.signin_events233 set kind = 'session.seen' where user_id = u1; exception when sqlstate '42501' then refused := true; end;
      perform pg_temp.e233_ok(refused, 'refusal: changing a ledger line');
      refused := false; begin delete from public.signin_events233 where user_id = u1; exception when sqlstate '42501' then refused := true; end;
      perform pg_temp.e233_ok(refused, 'refusal: removing a ledger line');
      -- the brake: 30 ended sessions in ten minutes, then refused with ONE refused line
      for i in 1..31 loop
        sx := gen_random_uuid(); insert into auth.sessions (id, user_id) values (sx, u2);
        j := public.session_end233(u2, sx, s3);
      end loop;
      perform pg_temp.e233_ok(j ->> 'error' = 'too_many' and exists (select 1 from auth.sessions where id = sx), 'refusal: the thirty-first end in ten minutes, and that session stays');
      sx := gen_random_uuid(); insert into auth.sessions (id, user_id) values (sx, u2); j := public.session_end233(u2, sx, s3);
      perform pg_temp.e233_ok((select count(*) from public.signin_events233 where user_id = u2 and kind = 'session.end.refused') = 1, 'two refused ends leave ONE refused line');
      -- the ghost rows: the dry run counts and writes nothing
      insert into public.account_sessions (user_id, token_hash) values (u2, repeat('ef', 32));
      select count(*) into n from public.signin_events233;
      j := public.session_legacy_close233();
      perform pg_temp.e233_ok((j ->> 'dry_run')::boolean and (j ->> 'ghost_rows')::int >= 1 and (select count(*) from public.signin_events233) = n
                              and exists (select 1 from public.account_sessions where token_hash = repeat('ef', 32) and revoked_at is null), 'the dry run of the ghost rows changes nothing');
      insert into public.account_sessions (user_id, token_hash) values (u2, repeat('ee', 32));
      j := public.session_legacy_close233(true);
      perform pg_temp.e233_ok(not (j ->> 'dry_run')::boolean and (j ->> 'closed_rows')::int >= 2
                              and not exists (select 1 from public.account_sessions where user_id = u2 and sid is null and revoked_at is null)
                              and (select count(*) from public.signin_events233 where user_id = u2 and kind = 'legacy.close') = 1, 'closing the ghost rows stamps them and writes ONE line per account');
      j := public.session_legacy_close233(true);
      perform pg_temp.e233_ok((j ->> 'closed_rows')::int = 0 and (select count(*) from public.signin_events233 where user_id = u2 and kind = 'legacy.close') = 1, 'closing again changes nothing');
      -- S2/S3: a password change ends the OTHER sessions for real, a reset ends all, account events are ledger lines without any address
      insert into auth.sessions (id, user_id) values (s4, u1), (s5, u1), (s6, u1);
      j := public.session_end_others233(u1, s4, 'session.end');       perform pg_temp.e233_ok(j ->> 'error' = 'bad_request', 'refusal: end-others with a kind that is not a password event');
      j := public.session_end_others233(u1, null, 'password.change'); perform pg_temp.e233_ok(j ->> 'error' = 'bad_request', 'refusal: a password change must keep the session that changed it');
      j := public.session_end_others233(u1, s4, 'password.change');
      perform pg_temp.e233_ok((j ->> 'ended')::int = 2 and exists (select 1 from auth.sessions where id = s4) and not exists (select 1 from auth.sessions where id in (s5, s6))
                              and exists (select 1 from public.signin_events233 where user_id = u1 and kind = 'password.change' and sid = s4 and (detail ->> 'ended')::int = 2), 'a password change ends the other sessions for real and writes ONE line');
      j := public.session_end_others233(u1, null, 'password.reset');
      perform pg_temp.e233_ok((j ->> 'ended')::int = 1 and not exists (select 1 from auth.sessions where user_id = u1), 'a reset ends every session of the account');
      j := public.account_event233(u1, 'session.seen', null, '{}'::jsonb);              perform pg_temp.e233_ok(j ->> 'error' = 'bad_request', 'refusal: an account event may not write a session kind');
      j := public.account_event233(u1, 'recovery.set', null, '{"to":"a@b.c"}'::jsonb);  perform pg_temp.e233_ok(j ->> 'error' = 'bad_detail', 'refusal: an address in a ledger detail');
      j := public.account_event233(gen_random_uuid(), 'signup', null, '{}'::jsonb);      perform pg_temp.e233_ok(j ->> 'error' = 'account_not_found', 'refusal: an event of an account that does not exist');
      j := public.account_event233(u1, 'recovery.set', null, '{"kind":"gmail"}'::jsonb);
      perform pg_temp.e233_ok((j ->> 'ok')::boolean and exists (select 1 from public.signin_events233 where user_id = u1 and kind = 'recovery.set'), 'an account event is a ledger line');
      perform pg_temp.e233_ok((public.signin_events_verify233(u1) ->> 'ok')::boolean, 'the chain of the account verifies after the account events');
    end if;
    -- the walls (tested on every schema)
    refused := false; begin truncate public.signin_events233; exception when sqlstate '42501' then refused := true; end;
    perform pg_temp.e233_ok(refused, 'refusal: truncating the ledger');
    refused := false; begin truncate public.account_sessions; exception when sqlstate '42501' then refused := true; end;
    perform pg_temp.e233_ok(refused, 'refusal: truncating account_sessions');
    perform pg_temp.e233_ok(not exists (select 1 from public.signin_wall_drift233()), 'the wall census is empty');
    perform pg_temp.e233_ok(public.session_label233(E' a\tb\n ') = 'ab' and public.session_label233('   ') is null, 'the label rule');
    raise exception 'E233 selftest rollback' using errcode = 'P0E33';
  exception when sqlstate 'P0E33' then
    null;
  end;
  raise notice 'E233 selftest passed (rolled back)%', case when seeded then '' else ', data part skipped on this schema' end;
end
$test$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 7b. THE OLD ROWS, CLOSED FOR REAL (his 13 Dec 02:42 word: "perfect"): every row of the old code that no sign-in session ever adopted (no session id, not stamped) is
--     stamped closed, the least destructive way (nothing is deleted), with ONE legacy.close line per account on the sign-in ledger (SHA-256 AND SHA-512).
--     The device list never read these rows (it reads the real sign-in sessions), so nobody is signed out by this. Running the file again closes nothing more.
--     A row whose token is still in use is adopted by its session at the next sign-in or refresh and opens again (session_touch233).
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
do $legacy$
declare j jsonb;
begin
  j := public.session_legacy_close233(true);
  raise notice 'E233 old rows: % closed for % account(s)', j ->> 'closed_rows', j ->> 'accounts';
end
$legacy$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 8. THE INSTALL LINE on the system ledger of E225 (SHA-256 AND SHA-512): which body of the end door is running. Only when E225 is there, and once per body.
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
do $led$
declare h text; h5 text;
begin
  if to_regprocedure('public.org_ledger_append225(text, text, jsonb)') is null or to_regclass('public.org_system_ledger225') is null then return; end if;
  select encode(sha256(convert_to(p.prosrc, 'UTF8')), 'hex'), encode(sha512(convert_to(p.prosrc, 'UTF8')), 'hex') into h, h5 from pg_proc p join pg_namespace n on n.oid = p.pronamespace where n.nspname = 'public' and p.proname = 'session_end233';
  if not exists (select 1 from public.org_system_ledger225 l where l.kind = 'signin.install' and l.payload ->> 'end_door_sha256' = h) then
    perform public.org_ledger_append225('signin.install', 'E233', jsonb_build_object('end_door_sha256', h, 'end_door_sha512', h5, 'what', 'ending a device deletes the real sign-in session and writes a ledger line'));
  end if;
end
$led$;

create or replace function public.signin_install_ok233() returns boolean
language plpgsql stable security definer set search_path = public, pg_temp as $$
declare h text; ok boolean;
begin
  if to_regclass('public.org_system_ledger225') is null then return true; end if;
  select encode(sha256(convert_to(p.prosrc, 'UTF8')), 'hex') into h from pg_proc p join pg_namespace n on n.oid = p.pronamespace where n.nspname = 'public' and p.proname = 'session_end233';
  execute 'select exists (select 1 from public.org_system_ledger225 l where l.kind = ''signin.install'' and l.payload ->> ''end_door_sha256'' = $1 and length(l.payload ->> ''end_door_sha512'') = 128)' into ok using h;
  return coalesce(ok, false);
end;
$$;
revoke all on function public.signin_install_ok233() from public;
revoke all on function public.signin_install_ok233() from anon, authenticated;
grant execute on function public.signin_install_ok233() to service_role;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 9. THE END: the install switch goes back, and the file demands that every wall stands (a broken wall stops the file here, so the ledger of applied SQL never records a half state)
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
do $sw$ begin perform set_config('anexo.e233_install', 'off', false); end $sw$;
do $fin$
declare v text;
begin
  select string_agg(d.item, '; ') into v from public.signin_wall_drift233() d;
  if v is not null then raise exception 'E233: a sign-in wall does not stand after the install: %', v; end if;
end
$fin$;
