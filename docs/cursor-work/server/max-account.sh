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
  "business.max.test|Business Max Test|Business Max Test|maxcompany.example.com|business_max"
  "business.premium.test|Business Premium Test|Business Premium Test|premiumcompany.example.com|business_premium"
  # His 16 Dec 2026 04:00 word: basic.test@anexomail.com, made working (the name ends in test, so with the E76 row it signs in with the password only)
  "basic.test|Basic Test|Basic Test|basictest.example.com|basic"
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
  printf '%s\n' "Test accounts (Business Max, Business Premium, Basic): sirf naye account ko password chahiye; ek password rakhein (6 se zyada akshar), screen par nahi dikhega, kahin save nahi hota." >/dev/tty
  printf '%s' "   password: " >/dev/tty;       read -rs PW  </dev/tty; echo >/dev/tty
  printf '%s' "   dobara wohi: " >/dev/tty;    read -rs PW2 </dev/tty; echo >/dev/tty
  [ -n "$PW" ] && [ "$PW" = "$PW2" ] || { echo "FAIL: password khali ya dono baar alag — kuch nahi badla"; exit 2; }
  [ "${#PW}" -ge 6 ] || { echo "FAIL: password 6 se chhota hai — kuch nahi badla"; exit 2; }
  unset PW2
  pw_esc="${PW//\\/\\\\}"; pw_esc="${pw_esc//\'/\'\'}"     # psql \set ke liye escape (stdin se jata hai, ps mein nahi dikhta)
fi

rc=0
SETNOW=()   # accounts whose password was set in THIS run; only these are proven with the typed password
set_now(){ local x; for x in "${SETNOW[@]}"; do [ "$x" = "$1" ] && return 0; done; return 1; }
mask(){ local s; s="$(cat)"; [ -n "$PW" ] && s="${s//"$PW"/<password>}"; printf '%s\n' "$s"; }
# align_domain: the first seed used the founder's own company name (axonetis) as the test company domain. A new customer must see
# a neutral company domain, never the founder's. Runs every time, touches ONLY the organisation owned by this registered test
# account and ONLY while its domain still ends with .axonetis.com, so a later real domain is never overwritten.
align_domain(){  # user id, new domain, email
  local U="$1" DOM="$2" EM="$3" N
  [ -n "$U" ] || return 0
  N="$(P -c "with o as (update public.organisations set domain='$DOM' where owner_id='$U' and domain ilike '%.axonetis.com' returning id), a as (update public.account_organisations a set domain='$DOM' from o where a.id=o.id returning a.id) select count(*) from o" 2>&1)" \
    || { echo "FAIL: $EM company domain theek nahi hua ($(printf '%s\n' "$N" | head -c 160))"; rc=4; return; }
  [ "$N" = "0" ] || echo "   company domain theek kiya: $EM -> $DOM"
}
seed(){  # handle, display name, org name, domain, plan
  local H="$1" NM="$2" ORG="$3" DOM="$4" PLAN="$5"; local EM="$H@anexomail.com"
  # E76 (account class wall): a name ending in .test is a founder test name, so it must be in the test registry BEFORE the seed claims the address
  if [ "$(P -c "select (public.register_test_account('$EM','max-account.sh') ->> 'ok')")" != "true" ]; then echo "FAIL: $EM test registry (E76) ne register nahi kiya"; rc=4; return; fi
  if [ "$(P -c "select count(*) from auth.users where email='$EM'")" = 0 ]; then
    local OUT erc REL
    # 16 Dec 2026 (his 04:00 word "basic.test is ko working banao"): E126 (his 2 Nov order) deleted basic.test with the E24 purge, which keeps
    # the name reserved (reserved_handles reason 'deleted'), so the E28 address claim was refused. Release ONLY that quarantine, ONLY for a
    # name of this script's own list that is now a REGISTERED test name (E76 class test) and has no account; a 'system' reservation, a real
    # customer's name and any other reason are never touched. One line is printed; nothing else changes.
    REL="$(P -c "with d as (delete from public.reserved_handles r where r.handle = lower('$H') and r.reason = 'deleted' and public.account_class('$EM') = 'test' and not exists (select 1 from auth.users u where lower(u.email) = lower('$EM')) returning 1) select count(*) from d" 2>&1)"
    [ "$REL" = "1" ] && echo "   $EM: purane delete ka naam-lock hataya (reserved_handles 'deleted', E126 ke baad)"
    OUT="$( { printf '%s\n' "\\set pw '${pw_esc}'"; cat "$T/E28.sql"; } | psql "$WORKING_URL" -X -q -P pager=off -v ON_ERROR_STOP=1 \
          -v handle="$H" -v nm="$NM" -v org="$ORG" -v domain="$DOM" -v plan="$PLAN" -f - 2>&1 >/dev/null )"; erc=$?
    if [ "$erc" -ne 0 ]; then echo "FAIL: $EM seed, sab rollback ($(printf '%s\n' "$OUT" | mask | grep -m1 -i 'error' | head -c 220))"; rc=4; return; fi
    # E28 quits with exit 0 when the address claim is refused (taken / reserved / invalid); so the account itself is the proof
    if [ "$(P -c "select count(*) from auth.users where email='$EM'")" = 0 ]; then
      echo "FAIL: $EM seed ne account nahi banaya (address claim ruka: naam taken / reserved / invalid; reserved_handles: $(P -c "select coalesce(string_agg(reason, ','), 'none') from public.reserved_handles where handle = lower('$H')" 2>&1 | head -c 60); trial_accounts mein yeh naam: $(P -c "select count(*) from public.trial_accounts where lower(anexomail_handle) = lower('$H')" 2>&1 | head -c 20))"; rc=4; return
    fi
    echo "ban gaya: $EM ($PLAN)"; SETNOW+=("$H")
  elif ! have_done "$H"; then
    # account pehle se hai (random password wala): ab aap ka diya hua password lagao (hash, stdin se)
    local OUT erc
    OUT="$( { printf '%s\n' "\\set pw '${pw_esc}'"; printf '%s\n' "set search_path = public, extensions;" "update auth.users set encrypted_password = crypt(:'pw', gen_salt('bf')), updated_at = now() where email = '$EM';"; } \
          | psql "$WORKING_URL" -X -q -P pager=off -v ON_ERROR_STOP=1 -f - 2>&1 )"; erc=$?
    if [ "$erc" -ne 0 ]; then echo "FAIL: $EM password lagana ($(printf '%s\n' "$OUT" | mask | grep -m1 -i 'error' | head -c 220))"; rc=4; return; fi
    echo "$EM: aap ka password laga diya"; SETNOW+=("$H")
  else echo "$EM pehle se hai (password aap ka diya hua)"; fi
  local U; U="$(P -c "select id from auth.users where email='$EM'")"
  # 16 Dec 2026 (his 04:40/04:44 words: BASIC NAHI HUWA, LOOPHOLE AUTOFIX): an auth row that existed BEFORE the seed made this script skip
  # E28, so basic.test had no profile kind, address, company or plan ("Choose your plan"). A registered test account of this list that
  # still has no plan entitlement now gets the E28 steps 2 to 5 for its existing id (seed-complete-test-account.sql, one transaction).
  if [ "$(P -c "select count(*) from public.entitlement_state where user_id='$U'")" = 0 ]; then
    local CO cerc
    CO="$(git -C "$G" show origin/main:docs/cursor-work/sql/seed-complete-test-account.sql | psql "$WORKING_URL" -X -q -P pager=off -v ON_ERROR_STOP=1 \
          -v handle="$H" -v nm="$NM" -v org="$ORG" -v domain="$DOM" -v plan="$PLAN" -f - 2>&1)"; cerc=$?
    if [ "$cerc" -ne 0 ] || ! printf '%s' "$CO" | grep -q COMPLETED; then echo "FAIL: $EM half-made account complete nahi hua ($(printf '%s\n' "$CO" | mask | grep -m1 -iE 'error|nahi|not a test' | head -c 200))"; rc=4
    else echo "   $EM: adhoora account poora kiya (profile, address, company, plan $PLAN)"; fi
  fi
  # 16 Dec 2026 (his 04:29 paste: "basic.test: Email not confirmed"): an account of THIS list that is a REGISTERED test name (E76 class
  # test) and still has no confirmed email gets it confirmed, the same field the E28 seed sets and the confirmation link sets for a real
  # person (signin-try.sh step 1c precedent). A real customer, a non-test name and an already confirmed account are never touched.
  local CF; CF="$(P -c "with c as (update auth.users set email_confirmed_at = now(), updated_at = now() where id = '$U' and email_confirmed_at is null and public.account_class('$EM') = 'test' returning 1) select count(*) from c" 2>&1)"
  [ "$CF" = "1" ] && echo "   $EM: email confirm kiya (test account, E76 class test)"
  align_domain "$U" "$DOM" "$EM"
  echo "   plan (entitlement): $(P -c "select plan from public.entitlement_state where user_id='$U'")"
}
for row in "${ACCOUNTS[@]}"; do
  IFS='|' read -r H NM ORG DOM PLAN <<<"$row"
  seed "$H" "$NM" "$ORG" "$DOM" "$PLAN"
done

# 1b) AXONETIS OUT AT THE ROOT (his 13 Dec 2026 19:5x word: a real user must see a neutral company domain, Google and Zoho style, never
# the founder's other website). Runs EVERY time, no password needed. Touches ONLY organisations OWNED by a REGISTERED test account (E76
# test_accounts) and ONLY a domain that still ends with .axonetis.com; the first label is kept (probuyer.axonetis.com -> probuyer.example.com).
# organisations, account_organisations and the not-yet-verified or removed org_domains rows of those companies move together in ONE
# transaction; a verified domain, a real customer domain and a taken name are never touched (a name already in use gets a numeric suffix).
align_all_test_companies(){
  local OUT erc
  OUT="$(psql "$WORKING_URL" -X -Atq -v ON_ERROR_STOP=1 2>&1 <<'SQL'
begin;
with t as (
  select o.id, o.domain as old, split_part(o.domain, '.', 1) as lbl
  from public.organisations o
  join auth.users u on u.id = o.owner_id
  where o.domain ilike '%.axonetis.com'
    and (exists (select 1 from public.test_accounts ta where ta.email = lower(u.email))
         -- his 13 Dec 20:18 paste: the six buyer seeds are E76 class real, so the registry alone missed them;
         -- these are HIS OWN seed accounts made by the repo seed scripts, never a customer
         or lower(u.email) in ('basic.buyer@anexomail.com','pro.buyer@anexomail.com','pro.buyer2@anexomail.com',
                               'business.buyer@anexomail.com','bpro.buyer@anexomail.com',
                               'business.max.test@anexomail.com','business.premium.test@anexomail.com',
                               'basic.test@anexomail.com'))
), n as (
  select t.id, t.old, t.lbl || '.example.com' as dom from t
), o1 as (
  update public.organisations o set domain = n.dom
  from n where o.id = n.id
    and not exists (select 1 from public.organisations x where x.domain = n.dom and x.id <> n.id)
  returning o.id, n.old, n.dom
), a1 as (
  update public.account_organisations a set domain = o1.dom from o1 where a.id = o1.id returning a.id
), d1 as (
  update public.org_domains d set domain = o1.dom
  from o1 where d.org_id = o1.id and d.domain = o1.old and d.status in ('pending','removed')
    and not exists (select 1 from public.org_domains y where y.domain = o1.dom and y.id <> d.id)
  returning d.id
)
select (select count(*) from o1) || ' ' || (select count(*) from a1) || ' ' || (select count(*) from d1);
commit;
SQL
)"; erc=$?
  if [ "$erc" -ne 0 ]; then echo "FAIL: test companies ka axonetis naam nahi hata ($(printf '%s\n' "$OUT" | grep -m1 -i 'error' | head -c 200))"; rc=4; return; fi
  OUT="$(printf '%s\n' "$OUT" | tail -1)"
  case "$OUT" in "0 0 0") ALIGN_LINE="test companies: axonetis naam pehle se saaf";; *) ALIGN_LINE="test companies: axonetis naam hata diya (organisations accounts domains) = $OUT";; esac
  echo "$ALIGN_LINE"
}
align_all_test_companies
# E237 (13 Dec 2026, BASE-21): a registered test account (E76) is a real user that does not pay; its package never ends.
# The E36 seed gave 31 days, so a test account lost its walls after a month; this refresh keeps every registered test account on its package.
# Real accounts are never touched. Skipped quietly when E237 is not installed yet.
TEST_ENT_LINE="$(P -c "select case when to_regprocedure('public.package_test_entitlement_refresh237(boolean)') is null then 'E237 not installed yet' else (select 'test packages refreshed: ' || jsonb_array_length(public.package_test_entitlement_refresh237(true) -> 'test_accounts')::text) end" 2>&1 | tail -1)"
echo "   $TEST_ENT_LINE"

# 2) asli saboot: GoTrue password-grant (wahi raasta jo website login ka hai). Password kahin print nahi hota.
if [ "$rc" -eq 0 ] && [ -n "$PW" ]; then
  envval() { grep -m1 "^$1=" "$APP_ENV" 2>/dev/null | cut -d= -f2- | tr -d "\"' "; }
  U="$(envval SUPABASE4_URL)"; K="$(envval SUPABASE4_ANON_KEY)"
  if [ -n "$U" ] && [ -n "$K" ] && command -v curl >/dev/null && command -v python3 >/dev/null; then
    for row in "${ACCOUNTS[@]}"; do
      IFS='|' read -r H NM ORG DOM PLAN <<<"$row"; EM="$H@anexomail.com"
      # his 04:29 paste: Max and Premium kept their earlier password (not changed this run), so the typed password must not be tried on them
      if ! set_now "$H"; then echo "   PROOF login $EM: chhoda (is run mein password nahi badla, pehle wala hi chalta hai; sab ka ek naya password: RESET=1)"; continue; fi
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

# 2b) WEBSITE RASTA DEKHNA (koi password nahi, sirf padhna): server ki apni service key se har account ka session token banta hai (Supabase admin magic-link, wahi tareeka
#     login-probe.sh ka), phir wohi calls jo website login ke baad karti hai: Brain /api/auth/session aur Rust /rpc/billing.subscription. Sirf sab ki HTTP code aur plan/price ki
#     sidhi fields chhapti hain (token, key, password kabhi nahi). Maqsad: aap ka "login nahi hota / price gate" ek hi paste mein kahan ruka wo saamne aaye.
#     Mukabla ke liye ek purana theek account (pro.buyer) bhi dekhta hai. Isse DONE ya exit code nahi badalta.
website_look() {
  command -v curl >/dev/null && command -v python3 >/dev/null || return 0
  local URL KEY em LINK HASH SESS TOK
  envv2(){ for f in /opt/anexomail/.env "$SYNC_ENV"; do [ -r "$f" ] && grep -m1 -E "^$1=" "$f" | cut -d= -f2- | sed -e "s/^[\"']//" -e "s/[\"']$//"; done | head -1; }
  URL="$(envv2 SUPABASE4_URL)"; [ -n "$URL" ] || URL="$(envv2 SUPABASE_URL)"
  KEY="$(envv2 SUPABASE4_SERVICE_ROLE_KEY)"; [ -n "$KEY" ] || KEY="$(envv2 SUPABASE_SERVICE_ROLE_KEY)"
  [ -n "$URL" ] && [ -n "$KEY" ] || { echo "   (website rasta dekhna chhoda: service key nahi mili)"; return 0; }
  URL="${URL%/}"; BRAIN="${BRAIN:-http://127.0.0.1:3100}"; RUST="${RUST:-http://127.0.0.1:3200}"
  echo "== WEBSITE RASTA (padhna, koi password nahi): login ke baad website jo calls karti hai"
  for em in business.max.test@anexomail.com business.premium.test@anexomail.com basic.test@anexomail.com pro.buyer@anexomail.com; do
    LINK="$(curl -s -m 20 -H "apikey: $KEY" -H "authorization: Bearer $KEY" -H 'content-type: application/json' -d "{\"type\":\"magiclink\",\"email\":\"$em\"}" "$URL/auth/v1/admin/generate_link")"
    HASH="$(printf '%s' "$LINK" | python3 -c 'import json,sys
try: print(json.load(sys.stdin).get("hashed_token",""))
except Exception: print("")')"
    [ -n "$HASH" ] || { echo "   $em: login token nahi bana (account hai?)"; continue; }
    SESS="$(curl -s -m 20 -H "apikey: $KEY" -H 'content-type: application/json' -d "{\"type\":\"magiclink\",\"token_hash\":\"$HASH\"}" "$URL/auth/v1/verify")"
    TOK="$(printf '%s' "$SESS" | python3 -c 'import json,sys
try: print(json.load(sys.stdin).get("access_token",""))
except Exception: print("")')"
    [ -n "$TOK" ] || { echo "   $em: session token nahi mila"; continue; }
    echo "   -- $em"
    local B R BC RC
    B="$(curl -s -m 20 -w '\n%{http_code}' -H "authorization: Bearer $TOK" "$BRAIN/api/auth/session")"; BC="${B##*$'\n'}"
    printf '%s' "${B%$'\n'*}" | python3 -c '
import sys,json
code=sys.argv[1]
try: d=json.loads(sys.stdin.read())
except Exception: print("      Brain /api/auth/session HTTP "+code+" (jawab JSON nahi)"); sys.exit()
keep=("plan","billed","featurePlan","hasChosenPlan","onboarded","anexomail_address","account_kind","kind","is_founder","state")
out=[]
def walk(o,dep,pre):
    if isinstance(o,dict):
        for k,v in o.items():
            if isinstance(v,(str,int,bool)) or v is None:
                if any(k==x or k.lower()==x.lower() for x in keep): out.append("%s%s=%s"%(pre,k,v))
            elif dep<2: walk(v,dep+1,pre+k+".")
walk(d,0,"")
print("      Brain /api/auth/session HTTP "+code+": "+(", ".join(out[:14]) if out else "plan fields nahi mili"))
if isinstance(d,dict) and d.get("error"): print("      error="+str(d.get("error"))[:100])' "$BC"
    R="$(curl -s -m 20 -w '\n%{http_code}' -H "authorization: Bearer $TOK" "$RUST/rpc/billing.subscription")"; RC="${R##*$'\n'}"
    printf '%s' "${R%$'\n'*}" | python3 -c '
import sys,json
code=sys.argv[1]
raw=sys.stdin.read()
try: d=json.loads(raw)
except Exception: print("      Rust /rpc/billing.subscription HTTP "+code+" (jawab: "+raw[:80].replace("\n"," ")+")"); sys.exit()
if isinstance(d,dict) and "plan" in d:
    keys=("plan","kind","display_name","state","price_per_seat","user_cap","seats","interval")
    print("      Rust /rpc/billing.subscription HTTP "+code+": "+", ".join("%s=%s"%(k,d.get(k)) for k in keys))
else: print("      Rust /rpc/billing.subscription HTTP "+code+": "+raw[:140].replace("\n"," "))' "$RC"
    # the rest of the first calls after login (login-probe.sh list): passkey status and trial state; plus the account class from the E76 registry. Scalars only, never a token or key field.
    local PATHX
    for PATHX in /api/auth/passkey/status /api/trial/state; do
      curl -s -m 20 -w '\n%{http_code}' -H "authorization: Bearer $TOK" "$BRAIN$PATHX" | python3 -c '
import sys,json
raw=sys.stdin.read(); body,_,code=raw.rpartition("\n")
bad=("token","secret","key","hash","password","cookie")
try: d=json.loads(body)
except Exception: print("      Brain "+sys.argv[1]+" HTTP "+code+" (jawab: "+body[:80].replace("\n"," ")+")"); sys.exit()
out=[]
def walk(o,dep,pre):
    if isinstance(o,dict):
        for k,v in o.items():
            if any(b in k.lower() for b in bad): continue
            if isinstance(v,(str,int,bool)) or v is None: out.append("%s%s=%s"%(pre,k,str(v)[:40]))
            elif dep<1: walk(v,dep+1,pre+k+".")
walk(d,0,"")
print("      Brain "+sys.argv[1]+" HTTP "+code+": "+(", ".join(out[:12]) if out else body[:100]))' "$PATHX"
    done
    echo "      account class (E76): $(P -c "select public.account_class('$em')" 2>/dev/null)"
    unset TOK SESS LINK HASH
  done
  unset KEY
}
website_look

if [ "$rc" -ne 0 ]; then echo "KUCH GALAT (upar dekho): password ka marker nahi likha, dobara chalana safe hai. Yeh poora output claude ko paste karo."; exit "$rc"; fi

# 3) sab theek: sirf handle marker (koi secret nahi), phir purani random password files (agar is script ne pehle banayi thi) hata do
if [ "$NEED" = 1 ]; then
  for row in "${ACCOUNTS[@]}"; do
    IFS='|' read -r H _ <<<"$row"
    grep -qx "$H" "$DONE_FILE" 2>/dev/null || printf '%s\n' "$H" >> "$DONE_FILE"
    [ -e "$OLD_PW_DIR/$H.pw" ] && rm -f "$OLD_PW_DIR/$H.pw" && echo "   purani random password file hata di: $OLD_PW_DIR/$H.pw"
  done
fi
[ -n "${ALIGN_LINE:-}" ] && echo "   $ALIGN_LINE"
[ -n "${TEST_ENT_LINE:-}" ] && echo "   $TEST_ENT_LINE"
echo "DONE. Test accounts taiyar: business.max.test, business.premium.test, basic.test (@anexomail.com), password = jo aap ne diya (passkey bani hui hai to passkey se sign in; abhi nahi bani to pehli dafa Recover my account aur yeh password)."
exit 0
