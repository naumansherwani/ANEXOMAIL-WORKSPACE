#!/usr/bin/env bash
# ANEXOMAIL AWAM, WAVE B (AW-FOUNDATION, P7-BASE) step B0: the settings, security proof and CRM look (13 Dec 2026).
# READ ONLY: only SELECT, nothing is changed; no password, token, key, email address or network address is printed
# (column names, yes or no and counts only).
#   git -C /opt/anexomail-web fetch -q origin main && bash <(git -C /opt/anexomail-web show origin/main:docs/cursor-work/server/wave-b-look.sh) 2>&1 | tail -80
# It asks the live database what the three SQL files of wave B must match: the real shape of the 14 tables the Lovable
# routes use, which of them know a company (org_id), who may write them, and what is waiting inside them today.
set -uo pipefail
ENVF="${SYNC_ENV:-/etc/anexomail/sync.env}"
[ -r "$ENVF" ] || { echo "FAIL: $ENVF nahi"; exit 2; }
. "$ENVF"
command -v psql >/dev/null || { echo "FAIL: psql nahi"; exit 2; }
P(){ psql "$WORKING_URL" -X -Atq "$@" 2>&1 | cut -c1-220; }

TABLES="setting_defs setting_values setting_versions setting_schedules security_proofs security_proof_checks security_ledger crm_activities crm_audit crm_shared_items crm_mentions crm_approvals crm_permissions crm_evidence"

echo "== 1 which of the 14 tables exist, rows, row level security, and does it know a company"
for t in $TABLES; do
  if [ "$(P -c "select to_regclass('public.$t') is not null")" = "t" ]; then
    echo "$t: rows=$(P -c "select count(*) from public.$t") rls=$(P -c "select relrowsecurity||'/forced='||relforcerowsecurity from pg_class where oid='public.$t'::regclass") company_column=$(P -c "select coalesce(string_agg(attname,','),'NONE') from pg_attribute where attrelid='public.$t'::regclass and attname in ('org_id','organisation_id','organization_id') and not attisdropped")"
  else
    echo "$t: MISSING"
  fi
done
echo "== 2 who may write them (a role with insert, update, delete or truncate is a hole)"
for t in $TABLES; do
  [ "$(P -c "select to_regclass('public.$t') is not null")" = "t" ] || continue
  r=$(P -c "select coalesce(string_agg(grantee||'='||p,' '),'none') from (select grantee, string_agg(privilege_type,',' order by privilege_type) p from information_schema.role_table_grants where table_schema='public' and table_name='$t' and grantee in ('anon','authenticated') group by grantee) x")
  echo "$t: $r"
done
echo "== 3 policies and triggers on them (count only)"
for t in $TABLES; do
  [ "$(P -c "select to_regclass('public.$t') is not null")" = "t" ] || continue
  echo "$t: policies=$(P -c "select count(*) from pg_policy where polrelid='public.$t'::regclass") triggers=$(P -c "select count(*) from pg_trigger where tgrelid='public.$t'::regclass and not tgisinternal")"
done
echo "== 4 settings: what is waiting (numbers only)"
if [ "$(P -c "select to_regclass('public.setting_schedules') is not null")" = "t" ]; then
  P -c "select 'schedules '||coalesce(string_agg(state||'='||n,' '),'none') from (select state::text state, count(*) n from public.setting_schedules group by 1) x"
  P -c "select 'due but still scheduled (nobody opened the page)='||count(*) from public.setting_schedules where state::text='scheduled' and apply_at <= now()"
  P -c "select 'applied with a rollback window='||count(*) from public.setting_schedules where state::text='applied' and auto_rollback_minutes is not null"
  P -c "select 'schedules whose key is not in setting_defs='||count(*) from public.setting_schedules s where not exists (select 1 from public.setting_defs d where d.key=s.key)" 
else echo "setting_schedules missing"; fi
echo "== 5 security proof: how many runs and for whose domain (counts only)"
if [ "$(P -c "select to_regclass('public.security_proofs') is not null")" = "t" ]; then
  P -c "select 'proofs='||count(*)||' accounts='||count(distinct user_id)||' distinct domains='||count(distinct domain) from public.security_proofs"
  P -c "select 'ledger lines='||count(*)||' accounts='||count(distinct user_id) from public.security_ledger"
else echo "security_proofs missing"; fi
echo "== 6 company domain tables (the ownership check needs the list of domains the company proved)"
DOMTABLES=$(P -c "select string_agg(relname,' ' order by relname) from pg_class where relnamespace='public'::regnamespace and relkind='r' and relname ~ 'domain'")
echo "tables with domain in the name: ${DOMTABLES:-none}"
for t in $DOMTABLES; do
  echo "$t: rows=$(P -c "select count(*) from public.$t") columns=$(P -c "select string_agg(a.attname,',' order by a.attnum) from pg_attribute a join pg_class c on c.oid=a.attrelid where c.relnamespace='public'::regnamespace and c.relname='$t' and a.attnum>0 and not a.attisdropped")"
done
echo "== 7 CRM: what the Lovable routes read without a company filter"
if [ "$(P -c "select to_regclass('public.crm_activities') is not null")" = "t" ]; then
  P -c "select 'activities='||count(*)||' kept after the 200 row cap of the old route='||least(count(*),200) from public.crm_activities"
fi
for t in crm_activities crm_audit crm_approvals crm_shared_items crm_mentions crm_permissions crm_evidence; do
  if [ "$(P -c "select to_regclass('public.$t') is not null")" = "t" ] && [ "$(P -c "select exists(select 1 from pg_attribute where attrelid='public.$t'::regclass and attname='org_id' and not attisdropped)")" = "t" ]; then
    echo "$t: rows with NO company (a company filter hides them)=$(P -c "select count(*) from public.$t where org_id is null") of $(P -c "select count(*) from public.$t")"
  fi
done
if [ "$(P -c "select to_regclass('public.crm_permissions') is not null")" = "t" ]; then
  P -c "select 'crm_permissions: can_approve=true on '||count(*) filter (where can_approve)||' of '||count(*)||' people (the old decide route never looks at it)' from public.crm_permissions"
fi
if [ "$(P -c "select to_regclass('public.crm_approvals') is not null")" = "t" ]; then
  P -c "select 'approvals '||coalesce(string_agg(state::text||'='||n,' '),'none') from (select state, count(*) n from public.crm_approvals group by 1) x"
  P -c "select 'approvals whose column list has a requester='||(count(*) filter (where attname in ('requested_by','requester','created_by')))::text from pg_attribute where attrelid='public.crm_approvals'::regclass and attnum>0 and not attisdropped"
fi
echo "== 8 package of the nine CRM doors and the six settings doors as the database knows it (for the capability law)"
if [ "$(P -c "select to_regprocedure('public.package_entitlements230(text)') is not null")" = "t" ]; then
  echo "package_entitlements230 exists (E230): the Rust doors will ask it, never a list of plan names"
else echo "package_entitlements230 missing"; fi
echo "== 9 the newest five E files applied"
tail -5 "${LEDGER:-/var/lib/anexomail/sql-applied.tsv}" 2>/dev/null | cut -c1-90 || echo "ledger file not readable"
echo "DONE: read only, nothing was changed"
