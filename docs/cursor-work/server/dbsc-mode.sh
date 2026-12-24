#!/usr/bin/env bash
# ANEXOMAIL AWAM, P7-AUTH AW-SIGNIN sub-phase T7 (14 Dec 2026): switch DEVICE BOUND SESSIONS on the awam engine. ONE line, his hands only.
#   MODE=observe  -> sign-in answers offer device binding, Chrome binds, every binding is recorded; NOBODY is ever refused or signed out
#   MODE=off      -> the way back: no offer, the two doors answer unknown_proc (existing bindings stay on the ledger)
#   MODE=enforce  -> his 24 Dec 2026 07:39 word ("ENFORCE IT NOW ... CHAIRMAN ORDER"; SQL E273 section 4j): a sign-in session that Chrome bound to a device renews its
#                    sign-in ONLY from that device; a renewal from anywhere else is refused and that session ends. Firefox and Safari do not bind and are never asked.
#                    Needs SQL E273 and the WEB line first (the page must send its bound cookie with the renewal); the script checks both and refuses otherwise.
# It changes exactly one line in /opt/anexomail-rust/.env (backup first), restarts the engine ONCE, checks /rpc/health and the door, prints the way back.
#   git -C /opt/anexomail-web fetch -q origin main && MODE=observe bash <(git -C /opt/anexomail-web show origin/main:docs/cursor-work/server/dbsc-mode.sh) 2>&1 | tail -15
set -uo pipefail
MODE="${MODE:-}"
case "$MODE" in observe|off|enforce) ;; *) echo "FAIL: MODE=observe, MODE=enforce or MODE=off"; exit 2;; esac
ENVF="${RUST_ENV:-/opt/anexomail-rust/.env}"
[ -w "$ENVF" ] || { echo "FAIL: $ENVF not writable"; exit 2; }
STAMP="$(date -u +%Y%m%d-%H%M%S)"
if [ "$MODE" = "enforce" ]; then
  # 1) the database must have the door (SQL E273), asked through the engine's own REST key; 2) the installed page must send the bound cookie with the renewal
  # the address and key the RUNNING engine uses: first its own process environment, then the env file (an "export " prefix or quotes allowed)
  rd() { tr '\0' '\n' <"$1" 2>/dev/null | sed -E 's/^[[:space:]]*(export[[:space:]]+)?//' | grep -E "^$2=" | head -1 | cut -d= -f2- | tr -d "\"'"; }
  EPID="$(pm2 pid anexomail-rust 2>/dev/null | tail -1)"; SBU=""; SBK=""
  if [ -n "$EPID" ] && [ "$EPID" != "0" ] && [ -r "/proc/$EPID/environ" ]; then SBU="$(rd /proc/$EPID/environ SUPABASE4_URL)"; SBK="$(rd /proc/$EPID/environ SUPABASE4_SERVICE_ROLE_KEY)"; fi
  [ -n "$SBU" ] || SBU="$(rd "$ENVF" 'SUPABASE4?_URL')"; [ -n "$SBK" ] || SBK="$(rd "$ENVF" 'SUPABASE4?_SERVICE_ROLE_KEY')"
  if [ -n "$SBU" ] && [ -n "$SBK" ]; then
    c="$(curl -s -o /tmp/dbsc-enf.$$ -w '%{http_code}' -X POST -H "apikey: $SBK" -H "authorization: Bearer $SBK" -H 'content-type: application/json' -d '{"p_sid":"00000000-0000-4000-8000-000000000000","p_cookie_bid":null,"p_from":null}' "$SBU/rest/v1/rpc/dbsc_enforce_check273" || true)"
    b="$(cut -c1-120 /tmp/dbsc-enf.$$ 2>/dev/null)"; rm -f /tmp/dbsc-enf.$$
    case "$c:$b" in 200:*allow*) echo "== database door dbsc_enforce_check273 answers (SQL E273 is in)";; *) echo "FAIL: SQL E273 is not installed yet (door answered $c). Run the SQL line first. Nothing changed."; exit 3;; esac
  else
    echo "!! could not read the database address from $ENVF; the door is not checked (the engine allows every renewal while the door is missing)"
  fi
  WEBDIR="${WEB_DIR:-/opt/anexomail-web}"
  if ! grep -rqs 'publicCredentials' "$WEBDIR/src/lib/answer-verify.ts" 2>/dev/null; then
    echo "FAIL: the installed page does not yet send its bound cookie with the renewal. Run the WEB line first. Nothing changed."; exit 3
  fi
  echo "== the installed page sends the bound cookie with the renewal"
fi
cp -p "$ENVF" "$ENVF.bak.dbsc.$STAMP"
grep -v -e '^AWAM_DBSC=' -e '^AWAM_DBSC_ENFORCE_FROM=' "$ENVF" > "$ENVF.tmp.$STAMP" && { [ "$MODE" = "off" ] || echo "AWAM_DBSC=$MODE" >> "$ENVF.tmp.$STAMP"; } && { [ "$MODE" != "enforce" ] || echo "AWAM_DBSC_ENFORCE_FROM=$(date -u +%Y-%m-%dT%H:%M:%SZ)" >> "$ENVF.tmp.$STAMP"; } && cat "$ENVF.tmp.$STAMP" > "$ENVF" && rm -f "$ENVF.tmp.$STAMP"
echo "== env: AWAM_DBSC $( [ "$MODE" = off ] && echo removed || echo "=$MODE" ) (backup $ENVF.bak.dbsc.$STAMP)"
if command -v pm2 >/dev/null && pm2 describe anexomail-rust >/dev/null 2>&1; then pm2 restart anexomail-rust --update-env >/dev/null 2>&1; else systemctl restart anexomail-rust 2>/dev/null; fi
ok=""; for i in $(seq 1 20); do c="$(curl -s -o /dev/null -w '%{http_code}' http://127.0.0.1:3200/rpc/health || true)"; [ "$c" = "200" ] && { ok=1; break; }; sleep 2; done
[ -n "$ok" ] || { echo "!! engine health not 200 after restart: putting the old env back"; cp -p "$ENVF.bak.dbsc.$STAMP" "$ENVF"; pm2 restart anexomail-rust --update-env >/dev/null 2>&1 || systemctl restart anexomail-rust; exit 1; }
r="$(curl -s -X POST -H 'content-type: application/json' -d '{"input":{}}' http://127.0.0.1:3200/rpc/dbsc.start | cut -c1-160)"
echo "== engine health 200; dbsc.start without a proof: $r"
case "$MODE:$r" in observe:*proof_required*) echo "OK: device binding is in OBSERVE (recorded, nobody refused)";; enforce:*proof_required*) echo "OK: device binding is ENFORCED (a bound sign-in renews only from its own device; sessions bound from now on, and older ones once they showed their device)";; off:*unknown_proc*) echo "OK: device binding is OFF";; *) echo "!! the answer is not what this mode should give; paste this to Claude";; esac
echo "way back: MODE=$( [ "$MODE" = enforce ] && echo observe || { [ "$MODE" = off ] && echo observe || echo off; } ) with the same line"
