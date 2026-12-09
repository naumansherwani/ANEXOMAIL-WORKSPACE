#!/usr/bin/env bash
# ANEXOMAIL AWAM — Business Max TEST account max.buyer (10 Dec 2026). Same pattern as basic/pro/business/bpro.buyer (E28 seed).
#   git -C /opt/anexomail-web fetch -q origin main && bash <(git -C /opt/anexomail-web show origin/main:docs/cursor-work/server/max-account.sh) 2>&1 | tail -25
# Maqsad: us account se dekhna ke awam ko Business Max kaisa dikhta hai (UI/UX ki ghaltiyan saamne). Plan id business_max (E201).
# Password sirf /root/test-accounts/max.buyer.pw (chmod 600), screen par NAHI. Dobara chalana safe. Kuch delete nahi karta.
# Seed ek transaction hai: koi CHECK business_max ko mana kare to POORA rollback aur asli error ki pehli line chhapti hai (guess nahi).
set -uo pipefail
G=/opt/anexomail-web; H=max.buyer; EM=$H@anexomail.com; PWF=/root/test-accounts/$H.pw
[ -r /etc/anexomail/sync.env ] || { echo "FAIL: /etc/anexomail/sync.env nahi"; exit 2; }
. /etc/anexomail/sync.env
command -v psql >/dev/null || { echo "FAIL: psql nahi"; exit 2; }
P(){ psql "$WORKING_URL" -X -Atq "$@"; }
mkdir -p /root/test-accounts; chmod 700 /root/test-accounts
[ "$(P -c "select count(*) from public.workspace_plans where id='business_max'")" = 1 ] || { echo "FAIL: workspace_plans mein business_max nahi (E201 pehle: sql-run.sh)"; exit 3; }
[ "$(P -c "select count(*) from pg_constraint where conname='trial_accounts_plan_check' and pg_get_constraintdef(oid) ilike '%business_max%'")" = 1 ] || { echo "FAIL: E219 nahi chali (plan checks business_max ko mana karte hain): pehle SQL line (sql-run.sh) chalayen"; exit 3; }
git -C "$G" fetch -q origin main 2>/dev/null
T="$(mktemp -d)"; trap 'rm -rf "$T"' EXIT
git -C "$G" show origin/main:docs/cursor-work/sql/E28_seed_buyer_test_account.sql > "$T/E28.sql" || { echo "FAIL: E28 nahi mili"; exit 2; }
if [ "$(P -c "select count(*) from auth.users where email='$EM'")" = 0 ]; then
  PW="$(openssl rand -base64 24 | tr -dc 'A-Za-z0-9' | head -c 14)"
  psql "$WORKING_URL" -X -v ON_ERROR_STOP=1 -q -v handle=$H -v nm="Business Max Buyer" -v org="Business Max Buyer Test" -v domain=maxbuyer.axonetis.com -v plan=business_max -v pw="$PW" -f "$T/E28.sql" >/dev/null 2>"$T/err" \
    || { echo "FAIL: seed, sab rollback ($(grep -m1 -i 'error' "$T/err" | head -c 220))"; exit 4; }
  (umask 077; printf '%s\n' "$PW" > "$PWF"); unset PW
  echo "ban gaya: $EM (Business Max). password: $PWF (server par, chmod 600)"
else echo "$EM pehle se hai"; fi
UID2="$(P -c "select id from auth.users where email='$EM'")"
echo "plan (entitlement): $(P -c "select plan from public.entitlement_state where user_id='$UID2'")"
echo "workspace kind: $(P -c "select preferences->>'workspace_kind' from public.account_profiles where user_id='$UID2'")  domain: $(P -c "select o.domain from public.organisations o join public.org_members m on m.org_id=o.id where m.user_id='$UID2' limit 1")"
echo "DONE. Ab browser mein max.buyer@anexomail.com ka login aap khud (password file se, passkey/password jaisa awam mein hota hai). Dashboard par Max launcher upar aana chahiye."
