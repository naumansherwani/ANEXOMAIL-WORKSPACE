#!/usr/bin/env bash
# ANEXOMAIL AWAM, BL-AWAM-BASE step BASE-20 (13 Dec 2026): his 20:38 word LIVE CHROME, BUSINESS ACCOUNT KO BHI DEKHO.
# My live look of the Business test account (company Business Test, biztest.example.com) found on its Work page:
#   "Board didn't load: Chat is on Personal Pro, Business and Business Pro." and
#   "The decision ledger sits on Pro, Business and Business Pro." although the account IS Business.
# Read in code: both doors ask the SQL gates chat_access / chat_feature_allowed, which read entitlement_state and
# file_plan_for. This look prints, for every package's account, what each gate answers and the rows it reads.
# READ ONLY: only SELECT. Prints plan names, yes or no, dates and counts. Never a password, token or key.
#   git -C /opt/anexomail-web fetch -q origin main && bash <(git -C /opt/anexomail-web show origin/main:docs/cursor-work/server/account-walls-look.sh) 2>&1 | tail -70
set -uo pipefail
ENVF="${SYNC_ENV:-/etc/anexomail/sync.env}"
[ -r "$ENVF" ] || { echo "FAIL: $ENVF nahi"; exit 2; }
. "$ENVF"
command -v psql >/dev/null || { echo "FAIL: psql nahi"; exit 2; }
P(){ local i out; for i in 1 2 3; do out="$(psql "$WORKING_URL" -X -Atq "$@" 2>&1)" && { printf '%s\n' "$out" | cut -c1-230; return 0; }; sleep 2; done; printf '%s\n' "$out" | head -1 | cut -c1-200; }
HAS(){ [ "$(P -c "select to_regclass('$1') is not null")" = "t" ]; }
FN(){ [ "$(P -c "select exists(select 1 from pg_proc p join pg_namespace n on n.oid=p.pronamespace where n.nspname='public' and p.proname='$1')")" = "t" ]; }
ACCTS="${ACCTS:-basic.buyer pro.buyer business.test business.buyer bpro.buyer business.premium.test business.max.test}"
FEATS="work_chain decision_ledger promise_recovery safety_review"
BAD=0
for a in $ACCTS; do
  case "$a" in *[!a-z0-9.]*) echo "$a: bad name, skipped"; continue;; esac
  uid="$(P -c "select id from auth.users where lower(email)='$a@anexomail.com' limit 1")"
  case "$uid" in ????????-????-????-????-????????????) ;; *) echo "== $a: account not found"; continue;; esac
  echo "== $a"
  ta="no table"; HAS public.trial_accounts && ta="$(P -c "select coalesce((select coalesce(plan,'none')||'/'||status from public.trial_accounts where user_id='$uid' limit 1),'no row')")"
  es="no table"; HAS public.entitlement_state && es="$(P -c "select coalesce((select coalesce(plan,'none')||' | active_until='||coalesce(to_char(active_until,'YYYY-MM-DD'),'never ends')||' | still valid='||(active_until is null or active_until>now())::text from public.entitlement_state where user_id='$uid' limit 1),'NO ROW')")"
  echo "   sold plan (trial_accounts): $ta"
  echo "   entitlement_state        : $es"
  FN resolve_plan  && echo "   resolve_plan             : $(P -c "select public.resolve_plan('$uid'::uuid, '$a@anexomail.com')::text")"
  FN account_state && echo "   account_state plan       : $(P -c "select public.account_state('$uid')->>'plan'")"
  FN file_plan_for && echo "   file_plan_for plan       : $(P -c "select (public.file_plan_for('$uid')).plan")"
  if FN chat_access; then ca="$(P -c "select public.chat_access('$uid')::text")"; echo "   chat_access (ANEXOChat, Work board): $ca"; fi
  if FN chat_feature_allowed; then
    for ft in $FEATS; do
      r="$(P -c "select public.chat_feature_allowed('$uid','$ft')::text" | cut -c1-150)"
      echo "   chat_feature_allowed $ft: $r"
    done
  fi
  sold="${ta%%/*}"
  case "$sold" in business|business_pro|business_premium|business_max)
    [ "${ca:-}" = "true" ] || { echo "   !! WALL: this account is sold $sold but chat_access says ${ca:-n/a}"; BAD=1; };;
  esac
done
echo "== the chat plan list (E226) and the features of each plan (E228)"
HAS public.chat_plans226 && P -c "select 'chat_plans226: '||string_agg(plan||case when retired_at is null then '' else ' (retired)' end, ', ' order by plan) from public.chat_plans226"
HAS public.chat_phase_entitlements && P -c "select 'features per plan: '||string_agg(plan||'='||n, ', ' order by plan) from (select plan, count(*) n from public.chat_phase_entitlements group by plan) x"
echo "== how many accounts are sold a Business package but have no valid entitlement row (count only)"
if HAS public.trial_accounts && HAS public.entitlement_state; then
  P -c "select t.plan||' sold='||count(*)||' | no valid entitlement='||count(*) filter (where not exists (select 1 from public.entitlement_state e where e.user_id=t.user_id and (e.active_until is null or e.active_until>now())))||' | entitlement on another plan='||count(*) filter (where exists (select 1 from public.entitlement_state e where e.user_id=t.user_id and (e.active_until is null or e.active_until>now()) and e.plan is distinct from t.plan)) from public.trial_accounts t where t.status='active' and t.plan in ('pro','business','business_pro','business_premium','business_max') group by t.plan order by 1"
fi
echo "== VERDICT"
if [ "$BAD" = "0" ]; then echo "NO WALL from chat_access for a Business package account in this list."; else echo "WALL FOUND: see the !! lines; the rows printed above them say which table is the cause."; fi
echo "DONE: read only, nothing was changed"
