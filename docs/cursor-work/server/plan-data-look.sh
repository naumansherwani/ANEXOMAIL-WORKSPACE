#!/usr/bin/env bash
# ANEXOMAIL AWAM — plan data look (12 Dec 2026). READ ONLY: sirf SELECT, kuch badalta nahi, koi password ya token print nahi hota.
#   git -C /opt/anexomail-web fetch -q origin main && bash <(git -C /opt/anexomail-web show origin/main:docs/cursor-work/server/plan-data-look.sh) 2>&1 | tail -70
# Poochta hai (koi guess nahi): E227, E228, E229 database mein hain ya nahi? file_plan_limits, chat_phase_entitlements,
# storage_plans, plan_catalog mein Premium aur Max ki rows hain ya nahi? Max test account ko kaun sa plan mil raha hai?
set -uo pipefail
[ -r /etc/anexomail/sync.env ] || { echo "FAIL: /etc/anexomail/sync.env nahi"; exit 2; }
. /etc/anexomail/sync.env
command -v psql >/dev/null || { echo "FAIL: psql nahi"; exit 2; }
P(){ psql "$WORKING_URL" -X -Atq "$@" 2>&1; }
LEDGER="${LEDGER:-/var/lib/anexomail/sql-applied.tsv}"

echo "== 1 SQL ledger: E227, E228, E229 chali hain? (file ka naam | sha ka shuru)"
if [ -r "$LEDGER" ]; then
  grep -E "^E22[6-9]_|^E23[0-9]_" "$LEDGER" | cut -c1-110 || true
  grep -cE "^E22[6-9]_|^E23[0-9]_" "$LEDGER" | sed 's/^/ledger lines for E226 and newer: /'
else
  echo "ledger file nahi mili: $LEDGER"
fi

echo "== 2 objects in the database (1 = hai, 0 = nahi)"
for f in resolve_plan_pure227 plan_data_census228 plan_chart229 package_limit_report229 package_limit_drift229 file_plan_for chat_feature_allowed; do
  echo "$f: $(P -c "select count(*) from pg_proc where pronamespace='public'::regnamespace and proname='$f'")"
done

echo "== 3 file_plan_limits: plan | max_file_gb | pool_tb | max_users (agar column hai)"
P -c "select plan||' | file_gb='||round(max_file_bytes/1073741824.0,2)||' | pool_tb='||round(pool_bytes/1099511627776.0,2)||' | users='||coalesce((to_jsonb(f)->>'max_users'),'-') from public.file_plan_limits f order by 1"

echo "== 3b file_plan_limits shape: generated columns, triggers, the chart guard of phase61 (E228 and E229 must follow exactly this shape)"
P -c "select 'generated column: '||attname from pg_attribute where attrelid='public.file_plan_limits'::regclass and attnum>0 and not attisdropped and attgenerated<>'' order by attnum"
P -c "select 'trigger: '||tgname from pg_trigger where tgrelid='public.file_plan_limits'::regclass and not tgisinternal order by 1"
P -c "select 'file_chart: '||v.p||' file_bytes='||c.max_file_bytes||' users='||c.max_users from (values ('business'),('business_pro'),('business_premium'),('business_max'),('enterprise')) v(p) join lateral public.file_chart(v.p) c on true" | head -8

echo "== 4 chat_phase_entitlements: plan | features (kitni) | allowed (kitni)"
P -c "select plan||' | features='||count(*)||' | allowed='||count(*) filter (where allowed) from public.chat_phase_entitlements group by plan order by plan"
echo "-- business_pro ke features jo business_premium ya business_max ke paas nahi (khali chahiye)"
P -c "select 'MISSING '||p.plan||' <- '||s.feature from (values ('business_premium'),('business_max')) p(plan), (select distinct feature from public.chat_phase_entitlements where plan='business_pro') s where not exists (select 1 from public.chat_phase_entitlements e where e.plan=p.plan and e.feature=s.feature) order by 1" | head -40

echo "== 5 storage_plans: har row (poori row JSON mein, kuch chhupa nahi)"
P -c "select to_jsonb(s)::text from public.storage_plans s order by 1" | cut -c1-230

echo "== 6 plan_catalog: plan | rank | users | storage | attachment"
P -c "select to_jsonb(c)::text from public.plan_catalog c order by 1" | cut -c1-230

echo "== 7 census (E228) aur drift (E229): khali chahiye"
P -c "select 'census228: '||coalesce((select count(*)::text from public.plan_data_census228()),'function nahi')" | head -2
P -c "select 'drift229: '||coalesce((select count(*)::text from public.package_limit_drift229()),'function nahi')" | head -2

echo "== 8 Max test account (business.max.test): plan jo Work ko dikhta hai"
UID_="$(P -c "select id from auth.users where lower(email)='business.max.test@anexomail.com' limit 1")"
if [ -n "$UID_" ] && [ "${#UID_}" -ge 32 ]; then
  echo "account_state plan: $(P -c "select public.account_state('$UID_')->>'plan'")"
  echo "file_plan_for plan: $(P -c "select (public.file_plan_for('$UID_')).plan")"
  for ft in promise_recovery decision_ledger safety_review work_chain; do
    echo "chat_feature_allowed $ft: $(P -c "select public.chat_feature_allowed('$UID_','$ft')::text")" | cut -c1-200
  done
else
  echo "Max test account nahi mila (ya email alag hai)"
fi
echo "== 9 E230 package door (12 Dec 2026): census khali chahiye; billing card har package ka apna"
P -c "select 'plan rows missing: '||coalesce((select count(*)::text from public.package_plan_rows_missing230()),'function nahi')" | head -2
P -c "select 'closed lists missing a plan: '||coalesce((select count(*)::text from public.package_closed_lists_missing230()),'function nahi')" | head -2
P -c "select 'drift (Premium, Max, door plans): '||coalesce((select count(*)::text from public.package_plan_drift230()),'function nahi')" | head -2
P -c "select 'plans added by the door: '||coalesce((select string_agg(subject, ', ') from public.org_system_ledger225 where kind = 'package.plan.add'),'none')" | head -2
P -c "select 'code that still names only business_premium: '||coalesce((select string_agg(fn, ', ') from public.package_code_sites230('business_premium','x_new_plan')),'function nahi')" | cut -c1-600 | head -2
for em in business.max.test@anexomail.com business.premium.test@anexomail.com; do
  U2="$(P -c "select id from auth.users where lower(email)='$em' limit 1")"
  if [ -n "$U2" ] && [ "${#U2}" -ge 32 ]; then
    echo "billing card $em: $(P -c "select (b->>'display_name')||' | GBP '||(b->>'price_per_seat')||' | state '||(b->>'state')||' | users '||coalesce(b->>'user_cap','(unlimited card)')||' | storage GB '||coalesce(b->>'storage_pooled_gb','-') from (select public.get_billing_subscription('$U2') as b from (select set_config('request.jwt.claim.role','service_role',true)) s) x" | head -1)"
  fi
done
echo "== 10 support rule as data (E230 section 14)"
P -c "select 'support hours: '||coalesce((select string_agg(plan||'='||hours, ', ' order by hours desc, plan) from public.package_support_hours230),'table nahi (E230 section 14 abhi nahi chali)')" | head -1
P -c "select 'reply queue accepts hours: '||coalesce(array_to_string(public.package_support_queue_hours230(), ','),'function nahi')" 2>/dev/null | head -1
P -c "select 'support ladder breaks: '||count(*) from public.package_support_ladder230()" 2>/dev/null | head -1
P -c "select 'enqueue_founder_reply reads the table: '||(prosrc like '%package_support_hours230%')::text||' | still names business_max: '||(prosrc like '%business_max%')::text from pg_proc where proname='enqueue_founder_reply' limit 1" | head -1
P -c "select 'entitlement summary business_max: '||coalesce((public.package_entitlements230('business_max') - 'features')::text,'function nahi')" 2>/dev/null | cut -c1-400 | head -1
echo "DONE: read only, nothing was changed"
