#!/usr/bin/env bash
# ANEXOMAIL AWAM, P7-AUTH AW-SIGNIN sub-phase T7 (14 Dec 2026): switch DEVICE BOUND SESSIONS on the awam engine. ONE line, his hands only.
#   MODE=observe  -> sign-in answers offer device binding, Chrome binds, every binding is recorded; NOBODY is ever refused or signed out
#   MODE=off      -> the way back: no offer, the two doors answer unknown_proc (existing bindings stay on the ledger)
#   (MODE=enforce is NOT accepted by this script: the lock comes only on his own word, with its own step and rollback)
# It changes exactly one line in /opt/anexomail-rust/.env (backup first), restarts the engine ONCE, checks /rpc/health and the door, prints the way back.
#   git -C /opt/anexomail-web fetch -q origin main && MODE=observe bash <(git -C /opt/anexomail-web show origin/main:docs/cursor-work/server/dbsc-mode.sh) 2>&1 | tail -15
set -uo pipefail
MODE="${MODE:-}"
case "$MODE" in observe|off) ;; *) echo "FAIL: MODE=observe or MODE=off (enforce only on the chairman's word, a separate step)"; exit 2;; esac
ENVF="${RUST_ENV:-/opt/anexomail-rust/.env}"
[ -w "$ENVF" ] || { echo "FAIL: $ENVF not writable"; exit 2; }
STAMP="$(date -u +%Y%m%d-%H%M%S)"
cp -p "$ENVF" "$ENVF.bak.dbsc.$STAMP"
grep -v '^AWAM_DBSC=' "$ENVF" > "$ENVF.tmp.$STAMP" && { [ "$MODE" = "off" ] || echo "AWAM_DBSC=$MODE" >> "$ENVF.tmp.$STAMP"; } && cat "$ENVF.tmp.$STAMP" > "$ENVF" && rm -f "$ENVF.tmp.$STAMP"
echo "== env: AWAM_DBSC $( [ "$MODE" = off ] && echo removed || echo "=$MODE" ) (backup $ENVF.bak.dbsc.$STAMP)"
if command -v pm2 >/dev/null && pm2 describe anexomail-rust >/dev/null 2>&1; then pm2 restart anexomail-rust --update-env >/dev/null 2>&1; else systemctl restart anexomail-rust 2>/dev/null; fi
ok=""; for i in $(seq 1 20); do c="$(curl -s -o /dev/null -w '%{http_code}' http://127.0.0.1:3200/rpc/health || true)"; [ "$c" = "200" ] && { ok=1; break; }; sleep 2; done
[ -n "$ok" ] || { echo "!! engine health not 200 after restart: putting the old env back"; cp -p "$ENVF.bak.dbsc.$STAMP" "$ENVF"; pm2 restart anexomail-rust --update-env >/dev/null 2>&1 || systemctl restart anexomail-rust; exit 1; }
r="$(curl -s -X POST -H 'content-type: application/json' -d '{"input":{}}' http://127.0.0.1:3200/rpc/dbsc.start | cut -c1-160)"
echo "== engine health 200; dbsc.start without a proof: $r"
case "$MODE:$r" in observe:*proof_required*) echo "OK: device binding is in OBSERVE (recorded, nobody refused)";; off:*unknown_proc*) echo "OK: device binding is OFF";; *) echo "!! the answer is not what this mode should give; paste this to Claude";; esac
echo "way back: MODE=$( [ "$MODE" = off ] && echo observe || echo off ) with the same line"
