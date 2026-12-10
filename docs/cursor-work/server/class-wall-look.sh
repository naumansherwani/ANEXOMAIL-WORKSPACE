#!/usr/bin/env bash
# ANEXOMAIL AWAM — test account vs real: READ-ONLY look at the money and the counts (10 Dec 2026). Kuch badalta nahi, sirf SELECT.
#   git -C /opt/anexomail-web fetch -q origin main && bash <(git -C /opt/anexomail-web show origin/main:docs/cursor-work/server/class-wall-look.sh) 2>&1 | tail -40
# Poochta hai: kya koi test, founder ya family account revenue_accounts (MRR) ya customer counts mein ginta ja raha hai? Koi guess nahi.
set -uo pipefail
[ -r /etc/anexomail/sync.env ] || { echo "FAIL: /etc/anexomail/sync.env nahi"; exit 2; }
. /etc/anexomail/sync.env
command -v psql >/dev/null || { echo "FAIL: psql nahi"; exit 2; }
P(){ psql "$WORKING_URL" -X -Atq "$@"; }
echo "== 1 E76 (account class) and E222 (the wall) in the database"
echo "account_class function: $(P -c "select count(*) from pg_proc where pronamespace='public'::regnamespace and proname='account_class'")  |  E222 wall trigger: $(P -c "select count(*) from pg_trigger where tgname='revenue_accounts_real_only'")  |  E222 views: $(P -c "select count(*) from pg_class where relname in ('real_revenue_accounts','real_customer_accounts')")"
echo "== 2 revenue_accounts (this is where the MRR comes from): rows and ACTIVE MRR by class"
P -c "select c||' | rows='||n||' | active_rows='||na||' | active_mrr_gbp='||m from (select public.account_class(company) as c, count(*) as n, count(*) filter (where status='active') as na, coalesce(sum(case when status='active' and mrr_gbp::text ~ '^-?[0-9]+(\.[0-9]+)?\$' then mrr_gbp::text::numeric else 0 end),0) as m from public.revenue_accounts group by 1) s order by c" 2>&1 | head -8
echo "== 3 the company names of non-real rows in revenue_accounts (your own test, founder, family emails only)"
P -c "select c||' | '||company||' | plan='||plan||' | status='||status||' | mrr='||mrr_gbp from (select public.account_class(company) as c, company, plan, status, mrr_gbp from public.revenue_accounts) s where c <> 'real' order by c, company limit 15" 2>&1 | head -16
echo "== 4 trial_accounts (the customers): rows by class and plan"
P -c "select c||' | plan='||pl||' | status='||st||' | n='||n from (select public.account_class(u.email) as c, coalesce(t.plan,'none') as pl, t.status as st, count(*) as n from public.trial_accounts t join auth.users u on u.id=t.user_id group by 1,2,3) s order by c, pl, st" 2>&1 | head -20
echo "== 5 does anything else write to revenue_accounts besides the payment payment door? (triggers on the table)"
P -c "select tgname from pg_trigger where tgrelid='public.revenue_accounts'::regclass and not tgisinternal order by 1" 2>&1 | head -8
echo "DONE: read only, nothing was changed"
