#!/usr/bin/env bash
# ANEXOMAIL AWAM — ROW 1 "SIGN-IN TRY" (P7-AUTH AW-SIGNIN, O-44), his 14 Dec 2026 03:36 PKT word: "TUM KHUDI KERO TUMHARA KAAM HAI".
# His 14 Dec 2026 04:52 PKT word: "ISI KO EK BAR ON KER KE PHIR DELETE KER DUN GA. MAIN IS PHASE KO GREEN KERNA CHATHA HOON": this ONE test account is made once for the try; he deletes it afterwards.
# Claude never types a password on the live site, so this script does the try ON HIS SERVER, through the real Rust doors (127.0.0.1:3200):
#   sign-up, sign-in, forgot password (same answer for a known and an unknown name), sign-in link, reset by a one-time link,
#   the old link refused the second time, the old password refused, password change, recovery read, and whether the sign-in answer
#   carries the DBSC offer header (OBSERVE on).
# Its own account: signin.try.test@anexomail.com, registered in the E76 test registry (class test, never counted as a customer).
# Passwords are made inside this script from the system random source, never printed, never stored. No token is printed.
# The forgot mail goes to signin.try.recovery@anexomail.com (our own domain, no outside person). It changes nothing else.
#   git -C /opt/anexomail-web fetch -q origin main && bash <(git -C /opt/anexomail-web show origin/main:docs/cursor-work/server/signin-try.sh) 2>&1 | tail -30
set -uo pipefail
SYNC_ENV="${SYNC_ENV:-/etc/anexomail/sync.env}"
RUST="${RUST:-http://127.0.0.1:3200}"
EM="${EM:-signin.try.test@anexomail.com}"
REC="signin.try.recovery@anexomail.com"
[ -r "$SYNC_ENV" ] || { echo "FAIL: $SYNC_ENV nahi"; exit 2; }
# shellcheck disable=SC1090
. "$SYNC_ENV"
[ -n "${WORKING_URL:-}" ] || { echo "FAIL: WORKING_URL khali"; exit 2; }
command -v psql >/dev/null && command -v python3 >/dev/null && command -v curl >/dev/null || { echo "FAIL: psql, python3 ya curl nahi"; exit 2; }
P(){ psql "$WORKING_URL" -X -Atq "$@"; }
T="$(mktemp -d)"; chmod 700 "$T"
trap 'rm -rf "$T"; unset P1 P2 P3 TOK RAW 2>/dev/null' EXIT
pw(){ python3 -c 'import secrets,string; a=string.ascii_letters+string.digits; print("Ax"+"".join(secrets.choice(a) for _ in range(10)))'; }
PASS=0; FAILN=0
ok(){ echo "OK   $1"; PASS=$((PASS+1)); }
bad(){ echo "FAIL $1"; FAILN=$((FAILN+1)); }
# call <proc> <json-file> [token] -> prints HTTP code; body in $T/out, headers in $T/hdr (never echoed)
call(){ local auth=(); [ -n "${3:-}" ] && auth=(-H "authorization: Bearer $3")
  curl -s -m 25 -o "$T/out" -D "$T/hdr" -w '%{http_code}' -H 'content-type: application/json' "${auth[@]}" --data-binary @"$2" "$RUST/rpc/$1"; }
tokv(){ local v; v="$(jget token)"; [ -n "$v" ] || v="$(jget access_token)"; echo "$v"; }   # the Rust doors answer "token"
jget(){ python3 -c 'import json,sys
try:
  d=json.load(open(sys.argv[1]))
  def walk(v):
    for k in sys.argv[2].split("."): v=(v or {}).get(k) if isinstance(v,dict) else None
    return v
  v=walk(d)
  if v is None and isinstance(d,dict) and isinstance(d.get("result"),dict): v=walk(d["result"].get("data"))   # the engine answers {"result":{"data":...}}
  print("" if v is None else (json.dumps(v) if isinstance(v,(dict,list,bool)) else v))
except Exception: print("")' "$T/out" "$1"; }
body(){ python3 - "$T/in" "$@" <<'PY'
import json,sys
out=sys.argv[1]; kv=sys.argv[2:]; d={}
for i in range(0,len(kv),2): d[kv[i]]=kv[i+1]
json.dump({"input":d},open(out,"w"))
PY
}
code_of(){ jget error.code; [ -n "$(jget error.code)" ] || jget code; }

echo "== ROW 1 SIGN-IN TRY ($EM) — engine $RUST"
[ "$(curl -s -m 8 -o /dev/null -w '%{http_code}' "$RUST/rpc/health")" = 200 ] || { echo "FAIL: engine health 200 nahi"; exit 3; }
[ "$(P -c "select (public.register_test_account('$EM','signin-try.sh row 1') ->> 'ok')")" = "true" ] && ok "account in the E76 test registry (class test)" || { bad "E76 test registry refused $EM"; exit 4; }
UID_="$(P -c "select id from auth.users where lower(email)=lower('$EM') limit 1")"

P1="$(pw)"; P2="$(pw)"; P3="$(pw)"
# 1 sign-up (or: the account is already there from an earlier run)
body email "$EM" password "$P1" legal_name "Sign In Try" display_name "Sign In Try" recovery_kind other_email recovery_email "$REC"
C="$(call auth.signup "$T/in")"
if [ "$C" = 200 ] && [ -n "$(tokv)" ]; then ok "1 sign-up: new account made, signed in (HTTP 200)"; NEW=1
elif [ "$C" = 200 ] && [ "$(jget confirmation_required)" = "true" ]; then ok "1 sign-up: account made, the answer asks to confirm the email first (HTTP 200, as for every new user)"; NEW=1
elif [ -n "$UID_" ]; then ok "1 sign-up: account already exists from an earlier run (HTTP $C, $(code_of)); the reset below sets its password"; NEW=0
else bad "1 sign-up: HTTP $C $(code_of)"; NEW=0; fi
UID_="$(P -c "select id from auth.users where lower(email)=lower('$EM') limit 1")"
[ -n "$UID_" ] || { bad "no auth user for $EM"; echo "RESULT: $PASS OK, $FAILN FAIL"; exit 5; }
# 1c the confirmation click: a real person clicks the link in the mail; for THIS test account only (class test in the E76 registry) the script sets the same field the link sets
if [ "$(P -c "select public.account_class('$EM')")" = "test" ]; then
  P -c "update auth.users set email_confirmed_at = coalesce(email_confirmed_at, now()) where id = '$UID_'" >/dev/null 2>&1 \
    && [ "$(P -c "select email_confirmed_at is not null from auth.users where id='$UID_'")" = "t" ] && ok "1c email confirmed (test account only, the step a real person does by clicking the link)" || bad "1c could not confirm the test account"
fi

newlink(){ RAW="$(python3 -c 'import secrets; print(secrets.token_hex(32))')"
  P -c "insert into public.account_recovery_tokens(token_hash,user_id,expires_at) values (encode(extensions.digest('$RAW','sha256'),'hex'),'$UID_',now()+interval '30 minutes')" >/dev/null 2>&1 \
  || P -c "insert into public.account_recovery_tokens(token_hash,user_id,expires_at) values (encode(digest('$RAW','sha256'),'hex'),'$UID_',now()+interval '30 minutes')" >/dev/null; }
if [ "$NEW" = 0 ]; then newlink; body recovery "$RAW" password "$P1"; C="$(call auth.reset "$T/in")"; [ "$C" = 200 ] || bad "set password of the earlier account by reset: HTTP $C $(code_of)"; fi

# 2 sign-in
body email "$EM" password "$P1"; C="$(call auth.login "$T/in")"; TOK="$(tokv)"
[ "$C" = 200 ] && [ -n "$TOK" ] && ok "2 sign-in with the password: HTTP 200, session given" || bad "2 sign-in: HTTP $C $(code_of)"
grep -qi '^secure-session-registration:' "$T/hdr" && ok "2b the sign-in answer carries the DBSC offer (Secure-Session-Registration, OBSERVE on)" || echo "INFO 2b no DBSC offer header on this answer (DBSC off, or the MAC key file is missing)"
# 3 forgot: same words for a known and an unknown name
body email "$EM"; C1="$(call auth.forgot "$T/in")"; A1="$(cat "$T/out")"
body email "no.such.person.$RANDOM@anexomail.com"; C2="$(call auth.forgot "$T/in")"; A2="$(cat "$T/out")"
[ "$C1" = 200 ] && [ "$C2" = 200 ] && [ "$A1" = "$A2" ] && ok "3 forgot password: same answer for a known and an unknown name (nothing is told)" || bad "3 forgot: HTTP $C1/$C2, answers equal: $([ "$A1" = "$A2" ] && echo yes || echo no)"
sleep 2
N="$(P -c "select count(*) from public.account_recovery_tokens where user_id='$UID_' and created_at > now()-interval '2 minutes'")"
[ "${N:-0}" -ge 1 ] && ok "3b forgot made a one-time reset link for the account (only its hash is stored)" || echo "INFO 3b no fresh reset link row seen (brake: at most 3 per name in 10 minutes)"
# 4 sign-in link
body email "$EM"; C="$(call auth.link.send "$T/in")"; [ "$C" = 200 ] && ok "4 sign-in link: HTTP 200 (the mail is sent by the auth service)" || bad "4 sign-in link: HTTP $C $(code_of)"
# 5 reset by a one-time link, then the same link again, then the old password
newlink; body recovery "$RAW" password "$P2"; C="$(call auth.reset "$T/in")"
[ "$C" = 200 ] && ok "5 reset with a one-time link: HTTP 200, signed out everywhere: $(jget signed_out_everywhere)" || bad "5 reset: HTTP $C $(code_of)"
body recovery "$RAW" password "$P3"; C="$(call auth.reset "$T/in")"
[ "$C" = 401 ] && ok "5b the same link a second time is refused (HTTP 401 $(code_of))" || bad "5b second use of the link: HTTP $C $(code_of)"
body email "$EM" password "$P1"; C="$(call auth.login "$T/in")"; [ "$C" = 401 ] && ok "5c the old password no longer signs in (HTTP 401)" || bad "5c old password: HTTP $C"
body email "$EM" password "$P2"; C="$(call auth.login "$T/in")"; TOK="$(tokv)"
[ "$C" = 200 ] && [ -n "$TOK" ] && ok "5d the new password signs in (HTTP 200)" || bad "5d new password: HTTP $C $(code_of)"
# 6 password change while signed in, wrong current first
body current_password "Wrong${RANDOM}x" new_password "$P3"; C="$(call me.password.change "$T/in" "$TOK")"
[ "$C" = 401 ] && ok "6 password change with a wrong current password is refused (HTTP 401)" || bad "6 wrong current: HTTP $C $(code_of)"
body current_password "$P2" new_password "$P3"; C="$(call me.password.change "$T/in" "$TOK")"
[ "$C" = 200 ] && ok "6b password change: HTTP 200, other devices signed out: $(jget other_devices_signed_out)" || bad "6b password change: HTTP $C $(code_of)"
body email "$EM" password "$P3"; C="$(call auth.login "$T/in")"; TOK="$(tokv)"
[ "$C" = 200 ] && ok "6c the changed password signs in (HTTP 200)" || bad "6c changed password: HTTP $C $(code_of)"
# 7 recovery read (only a hint is shown)
printf '{"input":{}}' > "$T/in"; C="$(call me.recovery.get "$T/in" "$TOK")"
[ "$C" = 200 ] && ok "7 recovery inbox read: HTTP 200, hint only ($(jget hint))" || bad "7 recovery read: HTTP $C $(code_of)"
# 8 ledger lines (counts only)
echo "INFO 8 sign-in ledger lines of this account (E233): $(P -c "select string_agg(kind||'='||n,', ') from (select kind,count(*) n from public.signin_events233 where user_id='$UID_' group by kind order by kind) x" 2>/dev/null)"
echo "RESULT: $PASS OK, $FAILN FAIL"
[ "$FAILN" = 0 ] && echo "DONE: row 1 sign-in try passed through the real Rust doors." || echo "KUCH GALAT: upar ki FAIL lines Claude ko paste karein."
