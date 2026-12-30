#!/usr/bin/env bash
# FULL SITE BUILD (his 30 Dec 2026 09:05 word on the risk "the whole website build can not run here": "YEH KHAATRA ROOT SE FIX KERO IS KO HAMEHSA KE LIYE BURIED KERO").
# Builds the WHOLE awam website in Claude's sandbox with the very command his server uses (bun run build:bun), from the exact STAGED files, before a commit.
# Packages: the locked versions of bun.lock with their hashes checked; only the download address is the official npm registry. The repo lock is not changed.
# Then the built server is started and must answer the front page. Only when all of it passes, one receipt line is written:
#   docs/claude/state/FULL-SITE-BUILD-RECEIPT.txt   build:bun OK inputs=<sha256 of the staged build files> page=200 at=<utc>
# rules-gate.py FULL SITE BUILD refuses a commit that changes a build file without a receipt for exactly these files.
# Usage: git add <files>; bash docs/cursor-work/server/full-site-build.sh        (--key prints only the hash of the staged build files)
set -u
REPO="$(cd "$(dirname "$0")/../../.." && pwd)"; cd "$REPO" || exit 1
IN="src public scripts web-wasm package.json bun.lock vite.config.ts tsconfig.json components.json"
KEY="$(git ls-files -s -- $IN | sha256sum | cut -d' ' -f1)"
[ "${1:-}" = "--key" ] && { echo "$KEY"; exit 0; }
W="${FULL_BUILD_DIR:-/var/tmp/anexo-full-build}"; mkdir -p "$W"
for d in src public scripts web-wasm .output dist; do rm -rf "${W:?}/$d"; done
git ls-files -z -- $IN bunfig.toml | git checkout-index -z --stdin -f --prefix="$W/" || exit 1
cd "$W" || exit 1
sed -i -E 's#https://europe-west[0-9]-npm\.pkg\.dev/[^/]+/[^/]+/#https://registry.npmjs.org/#g' bun.lock
bun install --frozen-lockfile > install.log 2>&1 || { echo "FAIL: packages"; tail -5 install.log; exit 1; }
NODE_OPTIONS=--max-old-space-size=6000 bun run build:bun > build.log 2>&1 || { echo "FAIL: the website does not build"; grep -iE "error|failed" build.log | head -8 | cut -c1-300; exit 1; }
[ -s .output/server/index.mjs ] || { echo "FAIL: no built server"; exit 1; }
P=$(( 20000 + RANDOM % 20000 )); PORT=$P HOST=127.0.0.1 bun .output/server/index.mjs > run.log 2>&1 & S=$!
code=000; for i in $(seq 1 20); do sleep 1; code="$(curl -s --noproxy '*' -o page.html -w '%{http_code}' "http://127.0.0.1:$P/")"; [ "$code" = 200 ] && break; done
kill "$S" 2>/dev/null; wait "$S" 2>/dev/null
[ "$code" = 200 ] && grep -qi anexomail page.html || { echo "FAIL: the built website does not answer its front page ($code)"; tail -5 run.log | cut -c1-300; exit 1; }
echo "build:bun OK inputs=$KEY page=200 at=$(date -u +%FT%TZ)" > "$REPO/docs/claude/state/FULL-SITE-BUILD-RECEIPT.txt"
echo "OK: the whole website builds and answers. RECEIPT $KEY"
