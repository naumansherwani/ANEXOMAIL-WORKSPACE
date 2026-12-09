#!/usr/bin/env bash
# ANEXOMAIL AWAM — Business Max test account: READ-ONLY look BEFORE seeding (10 Dec 2026). Kuch badalta nahi, sirf SELECT.
#   git -C /opt/anexomail-web fetch -q origin main && bash <(git -C /opt/anexomail-web show origin/main:docs/cursor-work/server/max-account-look.sh) 2>&1 | tail -40
# Poochta hai: kya awam database business_max ko qabool karti hai (plan table, constraints, entitlement). Koi guess nahi.
set -uo pipefail
[ -r /etc/anexomail/sync.env ] || { echo "FAIL: /etc/anexomail/sync.env nahi"; exit 2; }
. /etc/anexomail/sync.env
command -v psql >/dev/null || { echo "FAIL: psql nahi"; exit 2; }
P(){ psql "$WORKING_URL" -X -Atq "$@"; }
echo "== 1 plan row (E201): workspace_plans business_max"
P -c "select id||' | '||name||' | '||price||' | active='||active from public.workspace_plans where id in ('business_pro','business_max') order by id" 2>&1 | head -5
echo "== 2 seat cap and facts (E201)"
P -c "select 'cap '||plan||'='||seat_cap from public.package_seat_cap where plan in ('business_pro','business_max') order by plan" 2>&1 | head -5
echo "== 3 CHECK constraints in public that name business_pro but NOT business_max (these may refuse a Max account)"
P -c "select conrelid::regclass||' | '||conname from pg_constraint where contype='c' and connamespace='public'::regnamespace and pg_get_constraintdef(oid) ilike '%business_pro%' and pg_get_constraintdef(oid) not ilike '%business_max%' order by 1" 2>&1 | head -30
echo "== 4 entitlement_state: plan column type and any trigger that names a plan list"
P -c "select column_name||' '||data_type from information_schema.columns where table_schema='public' and table_name='entitlement_state' and column_name='plan'" 2>&1 | head -3
P -c "select count(*) from pg_proc p join pg_namespace n on n.oid=p.pronamespace where n.nspname='public' and p.proname in ('trial_subscribe','activate_paid_account','team_seat_calc')" 2>&1 | head -2
echo "== 5 does any of those functions name business_pro without business_max (count)"
P -c "select p.proname||' | '||(case when pg_get_functiondef(p.oid) ilike '%business_max%' then 'knows business_max' else 'does NOT know business_max' end) from pg_proc p join pg_namespace n on n.oid=p.pronamespace where n.nspname='public' and p.proname in ('trial_subscribe','activate_paid_account','team_seat_calc') order by 1" 2>&1 | head -6
echo "== 6 existing test accounts (names only)"
P -c "select email from auth.users where email in ('basic.buyer@anexomail.com','pro.buyer@anexomail.com','business.buyer@anexomail.com','bpro.buyer@anexomail.com','max.buyer@anexomail.com') order by 1" 2>&1 | head -6
echo "DONE: read only, nothing was changed"
