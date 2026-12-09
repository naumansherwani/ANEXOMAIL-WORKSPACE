#!/usr/bin/env bash
# ANEXOMAIL AWAM — TEST accounts business.max.test and business.premium.test (10 Dec 2026, his words 02:21 and 03:11). Same E28 seed as basic/pro/business/bpro.buyer.
#   It runs BY ITSELF at the end of the WEB line (pull.sh test_accounts, his 10 Dec 03:23 word: the WEB install asks the password, twice, like the Hub; the SQL line stays untouched). The install stays two lines, SQL then WEB. Direct form, only for a retry:
#   git -C /opt/anexomail-web fetch -q origin main && bash <(git -C /opt/anexomail-web show origin/main:docs/cursor-work/server/max-account.sh) 2>&1 | tail -25
# Maqsad: in accounts se dekhna ke awam ko Business Max aur Business Premium kaisa dikhta hai (UI/UX ki ghaltiyan saamne). Plan ids business_max, business_premium (E201).
# PASSWORD = WAHI UNIVERSAL TAREEKA jo Hub aur bizpro-login-fix.sh ka hai (his 03:11 word: web install, phir do bar password poochta hai, phir main login karta hoon):
#   1. Password SIRF silent prompt se leti hai (screen par nahi dikhta), do bar (dobara confirm). Kahin store nahi hota: na file, na history, na repo, na chat.
#   2. SQL ko plain password command line se NAHI jata (ps mein nahi dikhta): psql ko stdin se milta hai, aur woh crypt() se hash ho jata hai.
#   3. Error text mein password aaye to <password> likh kar mita diya jata hai.
#   4. Prompt sirf tab poochta hai jab ZARURAT ho: account abhi nahi hai, ya uska password abhi tak aap ne nahi diya. Ek bar de diya to /var/lib/anexomail/max-test-accounts.done
#      mein sirf handle likha jata hai (koi secret nahi) aur agli SQL runs mein dobara nahi poochta. Naya password lagana ho: RESET=1 bash <(...) ya woh marker file hata dein.
#   5. Asli saboot: GoTrue password-grant (wahi raasta jo website login ka hai). Password kisi bhi line mein print nahi hota.
# Dobara chalana safe. Kuch delete nahi karta (sirf purani random password files jo is script ne pehle banayi thi, password lagne ke baad).
# Har seed ek transaction hai: koi CHECK plan ko mana kare to POORA rollback aur asli error ki pehli line chhapti hai (guess nahi).
set -uo pipefail
G="${G:-/opt/anexomail-web}"
SYNC_ENV="${SYNC_ENV:-/etc/anexomail/sync.env}"
APP_ENV="${APP_ENV:-/opt/anexomail/.env}"
STATE_DIR="${STATE_DIR:-/var/lib/anexomail}"
DONE_FILE="$STATE_DIR/max-test-accounts.done"
OLD_PW_DIR="${OLD_PW_DIR:-/root/test-accounts}"
RESET="${RESET:-0}"
PW=""; PW2=""; pw_esc=""
trap 'unset PW PW2 pw_esc 2>/dev/null' EXIT
[ -r "$SYNC_ENV" ] || { echo "FAIL: $SYNC_ENV nahi"; exit 2; }
# shellcheck disable=SC1090
. "$SYNC_ENV"
[ -n "${WORKING_URL:-}" ] || { echo "FAIL: WORKING_URL khali ($SYNC_ENV)"; exit 2; }
command -v psql >/dev/null || { echo "FAIL: psql nahi"; exit 2; }
P(){ psql "$WORKING_URL" -X -Atq "$@"; }
[ "$(P -c "select count(*) from public.workspace_plans where id in ('business_max','business_premium')")" = 2 ] || { echo "FAIL: workspace_plans mein business_max ya business_premium nahi (E201 pehle: SQL line)"; exit 3; }
[ "$(P -c "select count(*) from pg_constraint where conname='trial_accounts_plan_check' and pg_get_constraintdef(oid) ilike '%business_max%'")" = 1 ] || { echo "FAIL: E219 nahi chali (plan checks business_max ko mana karte hain): pehle SQL line chalayen, phir WEB line"; exit 3; }
[ "$(P -c "select count(*) from pg_constraint where conname='trial_accounts_plan_check' and pg_get_constraintdef(oid) ilike '%business_premium%'")" = 1 ] || { echo "FAIL: E220 nahi chali (plan checks business_premium ko mana karte hain): pehle SQL line chalayen, phir WEB line"; exit 3; }
git -C "$G" fetch -q origin main 2>/dev/null
T="$(mktemp -d)"; trap 'rm -rf "$T"; unset PW PW2 pw_esc 2>/dev/null' EXIT
git -C "$G" show origin/main:docs/cursor-work/sql/E28_seed_buyer_test_account.sql > "$T/E28.sql" || { echo "FAIL: E28 nahi mili"; exit 2; }

# handle | display name | org name | test domain | plan
ACCOUNTS=(
  "business.max.test|Business Max Test|Business Max Test|businessmaxtest.axonetis.com|business_max"
  "business.premium.test|Business Premium Test|Business Premium Test|businesspremiumtest.axonetis.com|business_premium"
)
mkdir -p "$STATE_DIR" 2>/dev/null
have_done(){ [ "$RESET" != "1" ] && [ -r "$DONE_FILE" ] && grep -qx "$1" "$DONE_FILE" 2>/dev/null; }

# 1) kise password chahiye? (account nahi hai, ya password abhi tak aap ne nahi diya)
NEED=0
for row in "${ACCOUNTS[@]}"; do
  IFS='|' read -r H NM ORG DOM PLAN <<<"$row"
  EM="$H@anexomail.com"
  if [ "$(P -c "select count(*) from auth.users where email='$EM'")" = 0 ] || ! have_done "$H"; then NEED=1; fi
done

if [ "$NEED" = 1 ]; then
  [ -r /dev/tty ] || { echo "FAIL: terminal nahi — yeh script password poochti hai, WEB line ko terminal se chalayen (kuch nahi badla)"; exit 2; }
  printf '%s\n' "Business Max + Business Premium test accounts: ek password rakhein (6 se zyada akshar), screen par nahi dikhega, kahin save nahi hota." >/dev/tty
  printf '%s' "   password: " >/dev/tty;       read -rs PW  </dev/tty; echo >/dev/tty
  printf '%s' "   dobara wohi: " >/dev/tty;    read -rs PW2 </dev/tty; echo >/dev/tty
  [ -n "$PW" ] && [ "$PW" = "$PW2" ] || { echo "FAIL: password khali ya dono baar alag — kuch nahi badla"; exit 2; }
  [ "${#PW}" -ge 6 ] || { echo "FAIL: password 6 se chhota hai — kuch nahi badla"; exit 2; }
  unset PW2
  pw_esc="${PW//\\/\\\\}"; pw_esc="${pw_esc//\'/\'\'}"     # psql \set ke liye escape (stdin se jata hai, ps mein nahi dikhta)
fi

rc=0
mask(){ local s; s="$(cat)"; [ -n "$PW" ] && s="${s//"$PW"/<password>}"; printf '%s\n' "$s"; }
seed(){  # handle, display name, org name, domain, plan
  local H="$1" NM="$2" ORG="$3" DOM="$4" PLAN="$5"; local EM="$H@anexomail.com"
  # E76 (account class wall): a name ending in .test is a founder test name, so it must be in the test registry BEFORE the seed claims the address
  if [ "$(P -c "select (public.register_test_account('$EM','max-account.sh') ->> 'ok')")" != "true" ]; then echo "FAIL: $EM test registry (E76) ne register nahi kiya"; rc=4; return; fi
  if [ "$(P -c "select count(*) from auth.users where email='$EM'")" = 0 ]; then
    local OUT erc
    OUT="$( { printf '%s\n' "\\set pw '${pw_esc}'"; cat "$T/E28.sql"; } | psql "$WORKING_URL" -X -q -P pager=off -v ON_ERROR_STOP=1 \
          -v handle="$H" -v nm="$NM" -v org="$ORG" -v domain="$DOM" -v plan="$PLAN" -f - 2>&1 >/dev/null )"; erc=$?
    if [ "$erc" -ne 0 ]; then echo "FAIL: $EM seed, sab rollback ($(printf '%s\n' "$OUT" | mask | grep -m1 -i 'error' | head -c 220))"; rc=4; return; fi
    echo "ban gaya: $EM ($PLAN)"
  elif ! have_done "$H"; then
    # account pehle se hai (random password wala): ab aap ka diya hua password lagao (hash, stdin se)
    local OUT erc
    OUT="$( { printf '%s\n' "\\set pw '${pw_esc}'"; printf '%s\n' "set search_path = public, extensions;" "update auth.users set encrypted_password = crypt(:'pw', gen_salt('bf')), updated_at = now() where email = '$EM';"; } \
          | psql "$WORKING_URL" -X -q -P pager=off -v ON_ERROR_STOP=1 -f - 2>&1 )"; erc=$?
    if [ "$erc" -ne 0 ]; then echo "FAIL: $EM password lagana ($(printf '%s\n' "$OUT" | mask | grep -m1 -i 'error' | head -c 220))"; rc=4; return; fi
    echo "$EM: aap ka password laga diya"
  else echo "$EM pehle se hai (password aap ka diya hua)"; fi
  local U; U="$(P -c "select id from auth.users where email='$EM'")"
  echo "   plan (entitlement): $(P -c "select plan from public.entitlement_state where user_id='$U'")"
}
for row in "${ACCOUNTS[@]}"; do
  IFS='|' read -r H NM ORG DOM PLAN <<<"$row"
  seed "$H" "$NM" "$ORG" "$DOM" "$PLAN"
done

# 2) asli saboot: GoTrue password-grant (wahi raasta jo website login ka hai). Password kahin print nahi hota.
if [ "$rc" -eq 0 ] && [ -n "$PW" ]; then
  envval() { grep -m1 "^$1=" "$APP_ENV" 2>/dev/null | cut -d= -f2- | tr -d "\"' "; }
  U="$(envval SUPABASE4_URL)"; K="$(envval SUPABASE4_ANON_KEY)"
  if [ -n "$U" ] && [ -n "$K" ] && command -v curl >/dev/null && command -v python3 >/dev/null; then
    for row in "${ACCOUNTS[@]}"; do
      IFS='|' read -r H NM ORG DOM PLAN <<<"$row"; EM="$H@anexomail.com"
      BODY="$(python3 -c 'import sys,json
print(json.dumps({"email":sys.argv[1],"password":sys.stdin.read().rstrip("\n")}))' "$EM" <<<"$PW")"
      R="$(curl -s -m 15 -w '\n%{http_code}' "$U/auth/v1/token?grant_type=password" -H "apikey: $K" -H 'content-type: application/json' --data-binary @- <<<"$BODY" 2>/dev/null)"
      CODE="${R##*$'\n'}"; JS="${R%$'\n'*}"
      if printf '%s' "$JS" | grep -q '"access_token"'; then echo "   PROOF login $EM: GoTrue password-grant OK (HTTP $CODE)"
      else echo "   PROOF login $EM: FAIL (HTTP $CODE) — $(printf '%s' "$JS" | python3 -c 'import sys,json
try:
    d=json.loads(sys.stdin.read()); print((d.get("error_description") or d.get("msg") or d.get("message") or d.get("error") or "")[:160])
except Exception: print("jawab samajh nahi aya")')"; rc=5; fi
    done
  else echo "   (login saboot chhoda: $APP_ENV mein SUPABASE4_URL / SUPABASE4_ANON_KEY nahi mili)"; fi
fi

if [ "$rc" -ne 0 ]; then echo "KUCH GALAT (upar dekho): password ka marker nahi likha, dobara chalana safe hai. Yeh poora output claude ko paste karo."; exit "$rc"; fi

# 3) sab theek: sirf handle marker (koi secret nahi), phir purani random password files (agar is script ne pehle banayi thi) hata do
if [ "$NEED" = 1 ]; then
  for row in "${ACCOUNTS[@]}"; do
    IFS='|' read -r H _ <<<"$row"
    grep -qx "$H" "$DONE_FILE" 2>/dev/null || printf '%s\n' "$H" >> "$DONE_FILE"
    [ -e "$OLD_PW_DIR/$H.pw" ] && rm -f "$OLD_PW_DIR/$H.pw" && echo "   purani random password file hata di: $OLD_PW_DIR/$H.pw"
  done
fi
echo "DONE. Dono accounts taiyar. Login: awam site, email business.max.test@anexomail.com aur business.premium.test@anexomail.com, password = jo aap ne abhi diya (founder test names: passkey nahi poochte, sirf password)."
exit 0
