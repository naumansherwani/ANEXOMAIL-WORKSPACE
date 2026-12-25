#!/usr/bin/env bash
# ANEXOMAIL Brain (Bun :3100): K11.1 ATT-42, the old Bun sender and its standby worker CLOSED for every package (his 25 Dec 2026 06:08 word D2).
#   git -C /opt/anexomail-web fetch -q origin main && bash <(git -C /opt/anexomail-web show origin/main:docs/cursor-work/server/brain-sender-close-install.sh) 2>&1 | tail -8
# Two live files, two surgical places (routes/mail.ts send = 410 moved_to_engine; mail-worker.ts startMailWorker returns). Backup, bun build
# pre-flight, ONE restart, health, proof (POST /api/mail/send answers 410), restore on any failure. Rust, web, Polar, .env untouched.
set -uo pipefail
REPO="${REPO:-/opt/anexomail-web}"; SRC="${BRAIN_SRC:-/opt/anexomail/src}"
BUN="$(command -v bun || echo /root/.bun/bin/bun)"; STAMP="$(date +%Y%m%d-%H%M%S)"; B="/root/anexomail-backups/brain-sender-close-$STAMP"
ML="$SRC/routes/mail.ts"; WK="$SRC/mail-worker.ts"
[ -f "$ML" ] && [ -f "$WK" ] && [ -f "$SRC/index.ts" ] || { echo "FAIL: Brain src nahi mili: $SRC"; exit 2; }
git -C "$REPO" fetch -q origin main 2>/dev/null
T="$(mktemp -d)"; trap 'rm -rf "$T"' EXIT
git -C "$REPO" show origin/main:docs/cursor-work/server/brain_sender_close_patch.py > "$T/patch.py"; [ -s "$T/patch.py" ] || { echo "FAIL: patch file repo mein nahi mili"; exit 2; }
ST="$(python3 -I "$T/patch.py" "$ML" "$WK" "$T/mail.ts" "$T/mail-worker.ts")"; RC=$?
[ "$RC" = 0 ] || { echo "$ST"; echo "(live file ke markers alag hain, kuch nahi badla. Output Claude ko bhejein.)"; exit 3; }
if [ "$ST" = same ]; then
  P="$(curl -s -o /dev/null -w '%{http_code}' -X POST -H 'content-type: application/json' -d '{}' http://127.0.0.1:3100/api/mail/send)"
  echo "Pehle se band hai. PROOF old Bun sender: /api/mail/send = $P (410 chahiye)"; exit 0
fi
NM=""; d="$SRC"; for _ in 1 2 3; do [ -d "$d/node_modules" ] && { NM="$d/node_modules"; break; }; d="$(dirname "$d")"; done
[ -n "$NM" ] || { echo "FAIL: Brain ka node_modules nahi mila"; exit 2; }
mkdir -p "$T/pf/app/src"; (cd "$SRC" && tar cf - --exclude=node_modules .) | (cd "$T/pf/app/src" && tar xf -); ln -s "$NM" "$T/pf/app/node_modules"
cp "$T/mail.ts" "$T/pf/app/src/routes/mail.ts"; cp "$T/mail-worker.ts" "$T/pf/app/src/mail-worker.ts"
"$BUN" build "$T/pf/app/src/index.ts" --target=bun --outfile "$T/pf/out.js" >"$T/b.log" 2>&1 || { tail -20 "$T/b.log"; echo "!! nayi files ka build FAIL, kuch install nahi hua."; exit 1; }
mkdir -p "$B"; cp -p "$ML" "$B/mail.ts"; cp -p "$WK" "$B/mail-worker.ts"; cp "$T/mail.ts" "$ML"; cp "$T/mail-worker.ts" "$WK"
restore() { cp -p "$B/mail.ts" "$ML"; cp -p "$B/mail-worker.ts" "$WK"; pm2 restart anexomail-leo --update-env >/dev/null 2>&1; }
pm2 restart anexomail-leo --update-env >/dev/null 2>&1 && pm2 save >/dev/null 2>&1; sleep 7
H="$(curl -s -o /dev/null -w '%{http_code}' http://127.0.0.1:3100/health)"
P="$(curl -s -o /dev/null -w '%{http_code}' -X POST -H 'content-type: application/json' -d '{}' http://127.0.0.1:3100/api/mail/send)"
L="$(pm2 logs anexomail-leo --lines 80 --nostream 2>/dev/null | grep -c 'Bun worker closed')"
echo "Brain health $H (200) · PROOF old Bun sender /api/mail/send = $P (410) · worker closed log lines: $L (1 ya zyada)"
if [ "$H" != "200" ] || [ "$P" != "410" ]; then restore; echo "!! check FAIL, purani files wapas lagi, health $(curl -s -o /dev/null -w '%{http_code}' http://127.0.0.1:3100/health)"; exit 1; fi
echo "DONE: purana Bun sender aur worker band (K11.1 ATT-42). backup: $B"
