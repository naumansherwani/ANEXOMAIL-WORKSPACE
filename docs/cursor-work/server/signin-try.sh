#!/usr/bin/env bash
# ANEXOMAIL AWAM — ROW 1 "SIGN-IN TRY" (P7-AUTH AW-SIGNIN, O-44). His 14 Dec 2026 words: "TUM KHUDI KERO" and
# "PEHLE SE 7 TEST ACCOUNTS HAIN ... MERE PASS EK EMAIL ADDRESS HAIN alikhan@anexomail.com IS KO KERO".
# NO NEW ACCOUNT IS MADE. It uses his own existing account alikhan@anexomail.com.
# Claude never types a password on the live site: this script asks HIS password twice at a silent prompt (the max-account way),
# never prints or stores it, and runs the try on his server through the real Rust doors (127.0.0.1:3200):
#   sign-up door refuses the name that is taken (no account made), sign-in, the DBSC offer header, forgot (same answer for a
#   known and an unknown name), sign-in link, reset by a one-time link to a temporary password, the same link refused twice,
#   his password refused while the temporary one is set, password change BACK to his own password (a wrong current refused first).
# AT THE END HIS PASSWORD IS THE SAME AS BEFORE. If anything stops half way, the exit step puts his password back by a fresh
# one-time link. No token is printed.
#   git -C /opt/anexomail-web fetch -q origin main && bash <(git -C /opt/anexomail-web show origin/main:docs/cursor-work/server/signin-try.sh) 2>&1 | tail -30
set -uo pipefail
SYNC_ENV="${SYNC_ENV:-/etc/anexomail/sync.env}"
RUST="${RUST:-http://127.0.0.1:3200}"
EM="alikhan@anexomail.com"
[ -r "$SYNC_ENV" ] || { echo "FAIL: $SYNC_ENV nahi"; exit 2; }
# shellcheck disable=SC1090
. "$SYNC_ENV"
[ -n "${WORKING_URL:-}" ] || { echo "FAIL: WORKING_URL khali"; exit 2; }
command -v psql >/dev/null && command -v python3 >/dev/null && command -v curl >/dev/null || { echo "FAIL: psql, python3 ya curl nahi"; exit 2; }
P(){ psql "$WORKING_URL" -X -Atq "$@"; }
T="$(mktemp -d)"; chmod 700 "$T"
PASS=0; FAILN=0; STATE="his"
ok(){ echo "OK   $1"; PASS=$((PASS+1)); }
bad(){ echo "FAIL $1"; FAILN=$((FAILN+1)); }
call(){ local auth=(); [ -n "${3:-}" ] && auth=(-H "authorization: Bearer $3")
  curl -s -m 25 -o "$T/out" -D "$T/hdr" -w '%{http_code}' -H 'content-type: application/json' "${auth[@]}" --data-binary @"$2" "$RUST/rpc/$1"; }
jget(){ python3 -c 'import json,sys
try:
  v=json.load(open(sys.argv[1]))
  for k in sys.argv[2].split("."): v=v.get(k) if isinstance(v,dict) else None
  print("" if v is None else (json.dumps(v) if isinstance(v,(dict,list,bool)) else v))
except Exception: print("")' "$T/out" "$1"; }
body(){ python3 - "$T/in" "$@" <<'PY'
import json,sys
d={}; kv=sys.argv[2:]
for i in range(0,len(kv),2): d[kv[i]]=kv[i+1]
json.dump({"input":d},open(sys.argv[1],"w"))
PY
}
code_of(){ jget error.code; }

UID_="$(P -c "select id from auth.users where lower(email)=lower('$EM') limit 1")"
[ -n "$UID_" ] || { echo "FAIL: $EM ka account nahi mila (koi naya account nahi banaya jata)"; exit 3; }
newlink(){ RAW="$(python3 -c 'import secrets; print(secrets.token_hex(32))')"
  P -c "insert into public.account_recovery_tokens(token_hash,user_id,expires_at) values (encode(extensions.digest('$RAW','sha256'),'hex'),'$UID_',now()+interval '30 minutes')" >/dev/null 2>&1 \
  || P -c "insert into public.account_recovery_tokens(token_hash,user_id,expires_at) values (encode(digest('$RAW','sha256'),'hex'),'$UID_',now()+interval '30 minutes')" >/dev/null; }
restore(){ if [ "$STATE" != "his" ] && [ -n "${PW:-}" ]; then newlink; body recovery "$RAW" password "$PW"; C="$(call auth.reset "$T/in")"
    [ "$C" = 200 ] && echo "RESTORE: aap ka apna password wapas laga diya" || echo "!! RESTORE HTTP $C: aap ka password wapas NAHI laga — Claude ko batayein, Forgot password se apna password dobara rakhein"; fi
  rm -rf "$T"; unset PW PW2 TMP RAW TOK 2>/dev/null; }
trap restore EXIT

[ "$(curl -s -m 8 -o /dev/null -w '%{http_code}' "$RUST/rpc/health")" = 200 ] || { echo "FAIL: engine health 200 nahi"; exit 3; }
[ -r /dev/tty ] || { echo "FAIL: password prompt ke liye terminal nahi"; exit 2; }
printf 'alikhan@anexomail.com ka apna password (dikhega nahi): ' >/dev/tty; IFS= read -rs PW </dev/tty; echo >/dev/tty
printf 'dobara wahi password: ' >/dev/tty; IFS= read -rs PW2 </dev/tty; echo >/dev/tty
[ -n "$PW" ] && [ "$PW" = "$PW2" ] || { echo "FAIL: dono password ek jaise nahi (kuch nahi badla)"; exit 4; }
TMP="$(python3 -c 'import secrets,string; a=string.ascii_letters+string.digits; print("Tx"+"".join(secrets.choice(a) for _ in range(10)))')"
echo "== ROW 1 SIGN-IN TRY ($EM, koi naya account nahi) — engine $RUST"

# 1 sign-up door: the name is taken, so it must refuse and make nothing
body email "$EM" password "$TMP" legal_name "Try" display_name "Try" recovery_kind other_email recovery_email "nobody.try@anexomail.com"
C="$(call auth.signup "$T/in")"
[ "$C" != 200 ] && ok "1 sign-up door refuses a name that is taken (HTTP $C $(code_of)); no account made" || bad "1 sign-up door answered 200 for a taken name"
# 2 sign-in with his password
body email "$EM" password "$PW"; C="$(call auth.login "$T/in")"; TOK="$(jget access_token)"
[ "$C" = 200 ] && [ -n "$TOK" ] && ok "2 sign-in with his password: HTTP 200" || { bad "2 sign-in: HTTP $C $(code_of) (password galat? kuch nahi badla)"; echo "RESULT: $PASS OK, $FAILN FAIL"; exit 5; }
grep -qi '^secure-session-registration:' "$T/hdr" && ok "2b the sign-in answer carries the DBSC offer (OBSERVE on)" || echo "INFO 2b no DBSC offer header on this answer"
# 3 forgot: same words for a known and an unknown name
body email "$EM"; C1="$(call auth.forgot "$T/in")"; A1="$(cat "$T/out")"
body email "no.such.person.$RANDOM@anexomail.com"; C2="$(call auth.forgot "$T/in")"; A2="$(cat "$T/out")"
[ "$C1" = 200 ] && [ "$C2" = 200 ] && [ "$A1" = "$A2" ] && ok "3 forgot password: same answer for a known and an unknown name" || bad "3 forgot: HTTP $C1/$C2"
# 4 sign-in link
body email "$EM"; C="$(call auth.link.send "$T/in")"; [ "$C" = 200 ] && ok "4 sign-in link: HTTP 200" || bad "4 sign-in link: HTTP $C $(code_of)"
# 5 reset by a one-time link to a temporary password
newlink; body recovery "$RAW" password "$TMP"; C="$(call auth.reset "$T/in")"
[ "$C" = 200 ] && { STATE="tmp"; ok "5 reset by a one-time link: HTTP 200, signed out everywhere: $(jget signed_out_everywhere)"; } || bad "5 reset: HTTP $C $(code_of)"
body recovery "$RAW" password "$TMP"; C="$(call auth.reset "$T/in")"
[ "$C" = 401 ] && ok "5b the same link a second time is refused (HTTP 401)" || bad "5b second use of the link: HTTP $C"
body email "$EM" password "$PW"; C="$(call auth.login "$T/in")"; [ "$C" = 401 ] && ok "5c his old password is refused while the temporary one is set" || bad "5c: HTTP $C"
body email "$EM" password "$TMP"; C="$(call auth.login "$T/in")"; TOK="$(jget access_token)"
[ "$C" = 200 ] && [ -n "$TOK" ] && ok "5d the temporary password signs in" || bad "5d: HTTP $C $(code_of)"
# 6 password change back to his own password, a wrong current first
body current_password "Wrong${RANDOM}x" new_password "$PW"; C="$(call me.password.change "$T/in" "$TOK")"
[ "$C" = 401 ] && ok "6 password change with a wrong current password is refused" || bad "6 wrong current: HTTP $C $(code_of)"
body current_password "$TMP" new_password "$PW"; C="$(call me.password.change "$T/in" "$TOK")"
[ "$C" = 200 ] && { STATE="his"; ok "6b password change back to his own password: HTTP 200"; } || bad "6b password change: HTTP $C $(code_of)"
body email "$EM" password "$PW"; C="$(call auth.login "$T/in")"
[ "$C" = 200 ] && ok "6c his own password signs in again (same as before)" || bad "6c: HTTP $C"
echo "RESULT: $PASS OK, $FAILN FAIL"
[ "$FAILN" = 0 ] && echo "DONE: row 1 passed; aap ka password wahi hai jo pehle tha." || echo "KUCH GALAT: upar ki FAIL lines Claude ko paste karein."
