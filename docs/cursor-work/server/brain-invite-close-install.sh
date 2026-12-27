#!/usr/bin/env bash
# ANEXOMAIL Brain (Bun :3100): the old invite door CLOSED on the live copy (27 Dec 2026 loophole).
#   git -C /opt/anexomail-web fetch -q origin main && bash <(git -C /opt/anexomail-web show origin/main:docs/cursor-work/server/brain-invite-close-install.sh) 2>&1 | tail -8
# Live routes/workspace.ts (invite door = 410) and, if present, routes/org.ts (policy preview reads own company only). Backup, bun build
# pre-flight, ONE restart, health, proof (POST answers 410), restore on any failure. Rust, web, Polar, .env untouched.
set -uo pipefail
REPO="${REPO:-/opt/anexomail-web}"; SRC="${BRAIN_SRC:-/opt/anexomail/src}"
BUN="$(command -v bun || echo /root/.bun/bin/bun)"; STAMP="$(date +%Y%m%d-%H%M%S)"; B="/root/anexomail-backups/brain-invite-close-$STAMP"
WS="$SRC/routes/workspace.ts"; OG="$SRC/routes/org.ts"
[ -f "$SRC/index.ts" ] || { echo "FAIL: Brain src nahi mili: $SRC"; exit 2; }
proof() { curl -s -o /dev/null -w '%{http_code}' -X POST -H 'content-type: application/json' -d '{}' http://127.0.0.1:3100/api/workspace/invitations; }
if [ ! -f "$WS" ]; then echo "Live Brain mein workspace.ts nahi hai. PROOF /api/workspace/invitations = $(proof) (404 ya 410 = darwaza nahi). Kuch nahi badla."; exit 0; fi
git -C "$REPO" fetch -q origin main 2>/dev/null
T="$(mktemp -d)"; trap 'rm -rf "$T"' EXIT
git -C "$REPO" show origin/main:docs/cursor-work/server/brain_invite_close_patch.py > "$T/patch.py"; [ -s "$T/patch.py" ] || { echo "FAIL: patch file repo mein nahi mili"; exit 2; }
ST="$(python3 -I "$T/patch.py" "$WS" "$OG" "$T/workspace.ts" "$T/org.ts")"; RC=$?
[ "$RC" = 0 ] || { echo "$ST"; echo "(live file ke markers alag hain, kuch nahi badla. Output Claude ko bhejein.)"; exit 3; }
if [ "$ST" = same ]; then echo "Pehle se band hai. PROOF /api/workspace/invitations = $(proof) (410 chahiye)"; exit 0; fi
NM=""; d="$SRC"; for _ in 1 2 3; do [ -d "$d/node_modules" ] && { NM="$d/node_modules"; break; }; d="$(dirname "$d")"; done
[ -n "$NM" ] || { echo "FAIL: Brain ka node_modules nahi mila"; exit 2; }
mkdir -p "$T/pf/app/src"; (cd "$SRC" && tar cf - --exclude=node_modules .) | (cd "$T/pf/app/src" && tar xf -); ln -s "$NM" "$T/pf/app/node_modules"
cp "$T/workspace.ts" "$T/pf/app/src/routes/workspace.ts"; [ -f "$T/org.ts" ] && cp "$T/org.ts" "$T/pf/app/src/routes/org.ts"
"$BUN" build "$T/pf/app/src/index.ts" --target=bun --outfile "$T/pf/out.js" >"$T/b.log" 2>&1 || { tail -20 "$T/b.log"; echo "!! nayi files ka build FAIL, kuch install nahi hua."; exit 1; }
mkdir -p "$B"; cp -p "$WS" "$B/workspace.ts"; [ -f "$OG" ] && cp -p "$OG" "$B/org.ts"
cp "$T/workspace.ts" "$WS"; [ -f "$T/org.ts" ] && [ -f "$OG" ] && cp "$T/org.ts" "$OG"
restore() { cp -p "$B/workspace.ts" "$WS"; [ -f "$B/org.ts" ] && cp -p "$B/org.ts" "$OG"; pm2 restart anexomail-leo --update-env >/dev/null 2>&1; }
pm2 restart anexomail-leo --update-env >/dev/null 2>&1 && pm2 save >/dev/null 2>&1; sleep 7
H="$(curl -s -o /dev/null -w '%{http_code}' http://127.0.0.1:3100/health)"; P="$(proof)"
echo "Brain health $H (200) · PROOF old invite door /api/workspace/invitations = $P (410)"
if [ "$H" != "200" ] || [ "$P" != "410" ]; then restore; echo "!! check FAIL, purani files wapas lagi, health $(curl -s -o /dev/null -w '%{http_code}' http://127.0.0.1:3100/health)"; exit 1; fi
echo "DONE: purana invite darwaza live band. backup: $B"
