#!/usr/bin/env bash
# ANEXOMAIL AWAM — TEST accounts business.max.test and business.premium.test (10 Dec 2026, his words 02:21). Same E28 seed as basic/pro/business/bpro.buyer.
#   Normally it runs BY ITSELF at the end of the SQL line (sql-run.sh test_accounts_step), his rule: awam install = two lines, SQL then WEB. Direct form, only for a retry:
#   git -C /opt/anexomail-web fetch -q origin main && bash <(git -C /opt/anexomail-web show origin/main:docs/cursor-work/server/max-account.sh) 2>&1 | tail -25
# Maqsad: in accounts se dekhna ke awam ko Business Max aur Business Premium kaisa dikhta hai (UI/UX ki ghaltiyan saamne). Plan ids business_max, business_premium (E201).
# Password sirf /root/test-accounts/<handle>.pw (chmod 600), screen par NAHI. Dobara chalana safe. Kuch delete nahi karta.
# Har seed ek transaction hai: koi CHECK plan ko mana kare to POORA rollback aur asli error ki pehli line chhapti hai (guess nahi).
set -uo pipefail
G=/opt/anexomail-web
[ -r /etc/anexomail/sync.env ] || { echo "FAIL: /etc/anexomail/sync.env nahi"; exit 2; }
. /etc/anexomail/sync.env
command -v psql >/dev/null || { echo "FAIL: psql nahi"; exit 2; }
P(){ psql "$WORKING_URL" -X -Atq "$@"; }
mkdir -p /root/test-accounts; chmod 700 /root/test-accounts
[ "$(P -c "select count(*) from public.workspace_plans where id in ('business_max','business_premium')")" = 2 ] || { echo "FAIL: workspace_plans mein business_max ya business_premium nahi (E201 pehle: sql-run.sh)"; exit 3; }
[ "$(P -c "select count(*) from pg_constraint where conname='trial_accounts_plan_check' and pg_get_constraintdef(oid) ilike '%business_max%'")" = 1 ] || { echo "FAIL: E219 nahi chali (plan checks business_max ko mana karte hain): pehle SQL line (sql-run.sh) chalayen"; exit 3; }
[ "$(P -c "select count(*) from pg_constraint where conname='trial_accounts_plan_check' and pg_get_constraintdef(oid) ilike '%business_premium%'")" = 1 ] || { echo "FAIL: E220 nahi chali (plan checks business_premium ko mana karte hain): pehle SQL line (sql-run.sh) chalayen"; exit 3; }
git -C "$G" fetch -q origin main 2>/dev/null
T="$(mktemp -d)"; trap 'rm -rf "$T"' EXIT
git -C "$G" show origin/main:docs/cursor-work/sql/E28_seed_buyer_test_account.sql > "$T/E28.sql" || { echo "FAIL: E28 nahi mili"; exit 2; }
rc=0
seed(){  # handle, display name, org name, domain, plan
  local H="$1" NM="$2" ORG="$3" DOM="$4" PLAN="$5"; local EM="$H@anexomail.com" PWF="/root/test-accounts/$H.pw"
  # E76 (account class wall): a name ending in .test is a founder test name, so it must be in the test registry BEFORE the seed claims the address (the first run of this script failed with handle_reserved because this step was missing)
  if [ "$(P -c "select (public.register_test_account('$EM','max-account.sh') ->> 'ok')")" != "true" ]; then echo "FAIL: $EM test registry (E76) ne register nahi kiya"; rc=4; return; fi
  if [ "$(P -c "select count(*) from auth.users where email='$EM'")" = 0 ]; then
    local PW; PW="$(openssl rand -base64 24 | tr -dc 'A-Za-z0-9' | head -c 14)"
    psql "$WORKING_URL" -X -v ON_ERROR_STOP=1 -q -v handle="$H" -v nm="$NM" -v org="$ORG" -v domain="$DOM" -v plan=$PLAN -v pw="$PW" -f "$T/E28.sql" >/dev/null 2>"$T/err.$H" \
      || { echo "FAIL: $EM seed, sab rollback ($(grep -m1 -i 'error' "$T/err.$H" | head -c 220))"; rc=4; return; }
    (umask 077; printf '%s\n' "$PW" > "$PWF"); unset PW
    echo "ban gaya: $EM ($PLAN). password: $PWF (server par, chmod 600)"
  else echo "$EM pehle se hai"; fi
  local U; U="$(P -c "select id from auth.users where email='$EM'")"
  echo "   plan (entitlement): $(P -c "select plan from public.entitlement_state where user_id='$U'")"
}
seed business.max.test     "Business Max Test"     "Business Max Test"     businessmaxtest.axonetis.com     business_max
seed business.premium.test "Business Premium Test" "Business Premium Test" businesspremiumtest.axonetis.com business_premium
if [ "$rc" -ne 0 ]; then echo "KUCH GALAT (upar dekho): koi account nahi bana ya aadha, password file tab hi banti hai jab seed poora ho. Yeh poora output claude ko paste karo."; exit "$rc"; fi
echo "DONE. Dono accounts taiyar. Login: awam site, email business.max.test@anexomail.com aur business.premium.test@anexomail.com (founder test names: passkey nahi poochte, sirf password)."
echo "Password dekhne ki EK line (apne server par, chat mein paste mat karein): head /root/test-accounts/business.max.test.pw /root/test-accounts/business.premium.test.pw"
exit 0
