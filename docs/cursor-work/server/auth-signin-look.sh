#!/usr/bin/env bash
# ANEXOMAIL AWAM, AW-SIGNIN (P7-AUTH) step S0: the sign-in look (13 Dec 2026). READ ONLY: only SELECT, nothing is changed,
# no password, token, key, email address or network address is printed (counts, column names and yes or no only).
#   git -C /opt/anexomail-web fetch -q origin main && bash <(git -C /opt/anexomail-web show origin/main:docs/cursor-work/server/auth-signin-look.sh) 2>&1 | tail -60
# It asks the live database what the sign-in SQL (E233) must match: the real shape of account_sessions, who may write it,
# whether a door of ours is allowed to END a sign-in session, how many accounts still have two-step on, and the old-row load.
set -uo pipefail
[ -r /etc/anexomail/sync.env ] || { echo "FAIL: /etc/anexomail/sync.env nahi"; exit 2; }
. /etc/anexomail/sync.env
command -v psql >/dev/null || { echo "FAIL: psql nahi"; exit 2; }
P(){ psql "$WORKING_URL" -X -Atq "$@" 2>&1 | cut -c1-200; }

echo "== 1 account_sessions: columns (name type notnull)"
P -c "select attname||' '||format_type(atttypid,atttypmod)||case when attnotnull then ' NOT NULL' else '' end from pg_attribute where attrelid='public.account_sessions'::regclass and attnum>0 and not attisdropped order by attnum"
echo "== 2 account_sessions: who may do what (role: rights), row level security, policies, triggers"
P -c "select grantee||': '||string_agg(privilege_type,',' order by privilege_type) from information_schema.role_table_grants where table_schema='public' and table_name='account_sessions' and grantee in ('anon','authenticated','service_role') group by grantee order by 1"
P -c "select 'rls on='||relrowsecurity||' forced='||relforcerowsecurity from pg_class where oid='public.account_sessions'::regclass"
P -c "select 'policy: '||polname||' cmd='||polcmd::text||' roles='||(select string_agg(rolname,',') from pg_roles where oid=any(polroles)) from pg_policy where polrelid='public.account_sessions'::regclass order by 1"
P -c "select 'trigger: '||tgname from pg_trigger where tgrelid='public.account_sessions'::regclass and not tgisinternal order by 1"
echo "== 3 account_sessions: load (numbers only)"
P -c "select 'rows='||count(*)||' live='||count(*) filter (where revoked_at is null)||' accounts='||count(distinct user_id)||' most live rows on one account='||coalesce((select max(n) from (select count(*) n from public.account_sessions where revoked_at is null group by user_id) q),0) from public.account_sessions"
P -c "select 'live rows older than 30 days='||count(*) from public.account_sessions where revoked_at is null and last_seen_at < now() - interval '30 days'"
echo "== 4 the sign-in session table of the auth service: column names, and how many are alive"
P -c "select string_agg(attname,',' order by attnum) from pg_attribute where attrelid='auth.sessions'::regclass and attnum>0 and not attisdropped"
P -c "select 'auth sessions='||count(*)||' accounts with one='||count(distinct user_id) from auth.sessions"
echo "== 5 may a door of ours END a sign-in session? (the owner of auth_session_alive is the role our doors run as)"
P -c "select 'door owner='||pg_get_userbyid(proowner)||' select='||has_table_privilege(proowner,'auth.sessions','SELECT')||' delete='||has_table_privilege(proowner,'auth.sessions','DELETE')||' refresh_tokens delete='||has_table_privilege(proowner,'auth.refresh_tokens','DELETE')||' refresh_tokens update='||has_table_privilege(proowner,'auth.refresh_tokens','UPDATE') from pg_proc where pronamespace='public'::regnamespace and proname='auth_session_alive' limit 1"
P -c "select 'this connection='||current_user||' delete on auth.sessions='||has_table_privilege(current_user,'auth.sessions','DELETE')"
echo "== 6 two-step (his law: none in awam): how many accounts still have it on (numbers only)"
P -c "select case when to_regclass('auth.mfa_factors') is null then 'no mfa table' else (select 'factors='||count(*)||' verified='||count(*) filter (where status::text='verified')||' accounts with a verified factor='||count(distinct user_id) filter (where status::text='verified') from auth.mfa_factors) end"
echo "== 7 does a session row know its sign-in session id today? (needed so that End this device really ends it)"
P -c "select 'column sid on account_sessions: '||exists(select 1 from pg_attribute where attrelid='public.account_sessions'::regclass and attname in ('sid','session_id') and not attisdropped)"
echo "== 8 objects the sign-in code reads (1 = there, 0 = missing)"
for t in account_profiles account_organisations account_org_members trial_accounts family_accounts founder_accounts signup_holds identity_claims account_recovery; do
  echo "$t: $(P -c "select count(*) from pg_class where relnamespace='public'::regnamespace and relname='$t'")"
done
echo "== 9 SQL ledger: the newest five E files applied"
tail -5 "${LEDGER:-/var/lib/anexomail/sql-applied.tsv}" 2>/dev/null | cut -c1-90 || echo "ledger file not readable"
echo "== 10 after SQL E233 (numbers only)"
if [ "$(P -c "select to_regprocedure('public.signin_counts233()') is not null")" = "t" ]; then
  echo "E233 counts: $(P -c "select public.signin_counts233()::text" | cut -c1-400)"
  echo "wall census (must be EMPTY): $(P -c "select coalesce((select string_agg(item, '; ') from public.signin_wall_drift233()), 'EMPTY')" | cut -c1-400)"
  echo "old ghost rows (dry run, nothing changed): $(P -c "select public.session_legacy_close233(false)::text" | cut -c1-300)"
else
  echo "E233: not installed yet"
fi
echo "DONE: read only, nothing was changed"
