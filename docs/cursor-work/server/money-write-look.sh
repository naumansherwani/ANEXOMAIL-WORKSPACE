#!/usr/bin/env bash
# ANEXOMAIL AWAM P3 part 2: READ-ONLY look before the money write lockdown (E223). Changes nothing, only SELECT.
#   git -C /opt/anexomail-web fetch -q origin main && bash <(git -C /opt/anexomail-web show origin/main:docs/cursor-work/server/money-write-look.sh) 2>&1 | tail -40
set -uo pipefail
[ -r /etc/anexomail/sync.env ] || { echo "FAIL: /etc/anexomail/sync.env nahi"; exit 2; }
. /etc/anexomail/sync.env
command -v psql >/dev/null || { echo "FAIL: psql nahi"; exit 2; }
P(){ psql "$WORKING_URL" -X -Atq "$@"; }
echo "== 1 who can write which money table today (anon / authenticated)"
P -c "select t||' | anon_write='||coalesce(max(case when r='anon' and has_table_privilege(r,'public.'||t,p) then 'YES' end),'no')||' | authenticated_write='||coalesce(max(case when r='authenticated' and has_table_privilege(r,'public.'||t,p) then 'YES' end),'no') from (values ('revenue_leads'),('revenue_accounts'),('revenue_jobs'),('revenue_partners'),('revenue_targets'),('workspace_subscriptions')) v(t), (values ('anon'),('authenticated')) rr(r), (values ('insert'),('update'),('delete'),('truncate')) pp(p) where to_regclass('public.'||t) is not null group by t order by t"
echo "== 2 row level security policies that name a client role (cmd, role)"
P -c "select tablename||' | '||policyname||' | '||cmd||' | roles='||array_to_string(roles,',') from pg_policies where schemaname='public' and tablename in ('revenue_leads','revenue_accounts','revenue_jobs','revenue_partners','revenue_targets','workspace_subscriptions') order by 1" 2>&1 | head -20
echo "== 3 rows in the money tables (counts only)"
P -c "select 'revenue_accounts='||(select count(*) from public.revenue_accounts)||' revenue_jobs='||(select count(*) from public.revenue_jobs)||' workspace_subscriptions='||(select count(*) from public.workspace_subscriptions)" 2>&1 | head -3
echo "== 4 E223 already in the database? (to_regprocedure keeps this look free of errors when it is not)"
P -c "select coalesce((select 'yes, status ok='||(public.money_write_lock223_status()->>'ok')||', chain verifies='||(public.money_write_lock223_status()->>'chain_verifies')||', guard armed='||(public.money_write_lock223_status()->>'guard_armed') where to_regprocedure('public.money_write_lock223_status()') is not null),'not yet')"
echo "== 5 revenue_jobs rows by class (read only, nothing is moved; E222 function account_class_strict222 reads the class)"
P -c "select coalesce((select count(*)||' row(s), classes: '||coalesce(string_agg(c||'='||n, ', '),'none') from (select public.account_class_strict222(company) c, count(*) n from public.revenue_jobs group by 1) q where to_regprocedure('public.account_class_strict222(text)') is not null),'E222 not yet in the database')" 2>&1 | head -3
echo "DONE: read only, nothing was changed"
