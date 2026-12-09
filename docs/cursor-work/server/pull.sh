#!/usr/bin/env bash
# ANEXOMAIL server sync — founder ki EK command (AGENTS.md Rule 1 + Rule 18, 17 Oct 2026).
#
#   bash <(git -C /opt/anexomail-web fetch -q origin main && git -C /opt/anexomail-web show origin/main:docs/cursor-work/server/pull.sh)
#
# Kyun: server ki git tree installers se "dirty" hai, isliye `git pull --rebase` refuse karta hai.
# Yeh script tree ko chhere bina:
#   1. dirty files ki list dikhata hai (server ka sach, Rule 15),
#   2. memory/qaide taza karta hai: AGENTS.md, docs/, .cursor/rules/ (jo file badli uska backup),
#   3. DEPLOY-MANIFEST.txt ki code files sha-guard se lagata hai (badli ho to build; fail ho to purani wapas),
#   4. HAMESHA `pm2 restart anexomail-web --update-env && pm2 save`, phir health check.
# Sirf web (/opt/anexomail-web). Rust (anexomail-rust) aur Brain (anexomail-leo) ke deploy alag block hote hain.
# polar-rust-payment ko yeh script kabhi nahi chhuta.
set -u -o pipefail

W="${W:-/opt/anexomail-web}"
APP="${APP:-anexomail-web}"
BK="${BK:-/root/i9/sync-$(date +%Y%m%d-%H%M%S)}"
MANIFEST="docs/cursor-work/server/DEPLOY-MANIFEST.txt"
MEMORY="docs/cursor-work/CLAUDE-CHAT-CONTEXT-WITH-FOUNDER-NAUMAN-SHERWANI.md"

cd "$W" || { echo "FAIL: $W nahi mila"; exit 1; }
git fetch -q origin main </dev/null || { echo "FAIL: git fetch nahi chala (network?)"; exit 1; }
echo "origin/main = $(git rev-parse --short origin/main) · $(git log -1 --format=%s origin/main | cut -c1-80)"

echo "--- server tree: badli hui files (git status --short, pehli 40)"
git status --short </dev/null | head -40
echo "--- server vs repo (src, bun.lock): jo file origin/main se alag hai (sync SE PEHLE ka haal)"
git diff --stat origin/main -- src bun.lock </dev/null | tail -25
echo "---"

mkdir -p "$BK"

# 1) memory + qaide (docs only; build ki zaroorat nahi)
docs_changed=0
while IFS= read -r -d '' f; do
  tmp="$(mktemp)"
  git show "origin/main:$f" > "$tmp" 2>/dev/null </dev/null || { rm -f "$tmp"; continue; }
  if [ ! -f "$f" ] || ! cmp -s "$tmp" "$f"; then
    if [ -f "$f" ]; then mkdir -p "$BK/$(dirname "$f")"; cp -p "$f" "$BK/$f"; fi
    mkdir -p "$(dirname "$f")"
    cp "$tmp" "$f"
    docs_changed=$((docs_changed + 1))
  fi
  rm -f "$tmp"
done < <(git ls-tree -r -z --name-only origin/main -- AGENTS.md docs .cursor/rules </dev/null)
echo "memory/docs: $docs_changed file(s) taza kiye"

# 2) code (manifest): sha-guarded, build, restore-on-fail
changed=()
had_backup=()
fail=0
while read -r p want _; do
  case "${p:-}" in ''|'#'*) continue ;; esac
  tmp="$(mktemp)"
  if ! git show "origin/main:$p" > "$tmp" 2>/dev/null </dev/null; then
    echo "MISSING repo mein: $p"; fail=1; rm -f "$tmp"; continue
  fi
  got="$(sha256sum "$tmp" | cut -c1-16)"
  if [ "$got" != "${want:-}" ]; then
    echo "SHA MISMATCH $p (manifest $want, repo $got) - chhoda"; fail=1; rm -f "$tmp"; continue
  fi
  if [ -f "$p" ] && cmp -s "$tmp" "$p"; then
    echo "same   $p"; rm -f "$tmp"; continue
  fi
  if [ -f "$p" ]; then mkdir -p "$BK/$(dirname "$p")"; cp -p "$p" "$BK/$p"; had_backup+=("$p"); fi
  mkdir -p "$(dirname "$p")"
  cp "$tmp" "$p"; rm -f "$tmp"
  changed+=("$p"); echo "wrote  $p"
done < <(git show "origin/main:$MANIFEST" 2>/dev/null </dev/null)

build="skipped (code nahi badla)"
if [ "${#changed[@]}" -gt 0 ]; then
  # a new dependency in package.json (QC1e: emojibase-data) must be installed BEFORE the build, else the build fails and the files are rolled back
  case " ${changed[*]} " in *" package.json "*) echo "--- package.json badli: bun install"; bun install > "$BK/install.log" 2>&1 </dev/null || { echo "bun install FAIL, aakhri 8 lines:"; tail -8 "$BK/install.log"; }; ;; esac
  if bun run build:bun > "$BK/build.log" 2>&1 </dev/null; then
    build="OK"
  else
    echo "--- build log (aakhri 15 lines)"; tail -15 "$BK/build.log"
    for p in "${changed[@]}"; do
      if [ -f "$BK/$p" ]; then cp -p "$BK/$p" "$p"; else rm -f "$p"; fi
    done
    bun run build:bun > "$BK/build-restore.log" 2>&1 </dev/null || true
    build="FAIL - purani files wapas rakh di"; fail=1
  fi
fi

# 3) pm2 restart HAMESHA (founder ka qaida)
pm2 restart "$APP" --update-env >/dev/null 2>&1 </dev/null
pm2 save >/dev/null 2>&1 </dev/null
sleep "${SETTLE:-4}"
h="$(curl -s -o /dev/null -w '%{http_code}' --max-time 5 "http://127.0.0.1:3000/health" 2>/dev/null)"
d="$(curl -s -o /dev/null -w '%{http_code}' --max-time 5 "http://127.0.0.1:3000/app/domains" 2>/dev/null)"

# 4) server == repo saboot (sync KE BAAD): src/ ki har file ka git-blob sha origin/main se
same=0; differ=0; missing=0; dl=()
while IFS= read -r -d '' rec; do
  meta="${rec%%$'\t'*}"; path="${rec#*$'\t'}"; want="${meta##* }"
  case "$path" in *.md) continue;; esac   # rule/readme files are repo-only, never synced: not part of the server==repo proof (11 Nov: 38 false MISSING lines)
  if [ ! -f "$path" ]; then missing=$((missing + 1)); dl+=("MISSING $path"); continue; fi
  if [ "$(git hash-object -- "$path" 2>/dev/null </dev/null)" = "$want" ]; then same=$((same + 1)); else differ=$((differ + 1)); dl+=("DIFF    $path"); fi
done < <(git ls-tree -r -z origin/main -- src </dev/null)
echo "--- server vs repo (SYNC KE BAAD): src/ same=$same differ=$differ missing=$missing"
if [ "${#dl[@]}" -gt 0 ]; then printf '    %s\n' "${dl[@]:0:25}"; fi
up="$(pm2 jlist 2>/dev/null </dev/null | python3 -c 'import json,sys,time
try:
    for p in json.load(sys.stdin):
        if p.get("name")==sys.argv[1]:
            e=p["pm2_env"]; print("%s uptime=%ds restarts=%s"%(e.get("status"), int(time.time()-e.get("pm_uptime",0)/1000), e.get("restart_time")))
except Exception:
    print("?")' "$APP")"

# 5) ADVANCE TECHNOLOGY PROOF (his 10 Dec 2026 02:02 word: WEB PULL MEIN SAB ADVANCE TECHNOLOGY AYE JAISE HUB AUR FOUNDER). READ-ONLY lines, they never change the exit code.
pin="$(git show origin/main:src/lib/kernel/pin.gen.ts 2>/dev/null </dev/null)"
kurl="$(printf '%s\n' "$pin" | sed -n 's/.*url: "\([^"]*\)".*/\1/p' | head -1)"
ksha="$(printf '%s\n' "$pin" | sed -n 's/.*sha256: "\([0-9a-f]*\)".*/\1/p' | head -1)"
kver="$(printf '%s\n' "$pin" | sed -n 's/.*version: "\([^"]*\)".*/\1/p' | head -1)"
if [ -n "$kurl" ] && [ -n "$ksha" ]; then
  kgot="$(curl -s --max-time 8 "http://127.0.0.1:3000$kurl" 2>/dev/null </dev/null | sha256sum | cut -d' ' -f1)"
  if [ "$kgot" = "$ksha" ]; then kproof="SAME (Rust WASM kernel $kver, served sha ${ksha:0:12} = repo pin)"; else kproof="DIFFERENT or not reachable (served ${kgot:0:12}, repo pin ${ksha:0:12})"; fi
else kproof="repo pin not readable"; fi
rs_same=0; rs_diff=0; rs_list=()
RT="${RT:-/opt/anexomail-rust}"
if [ -d "$RT/src" ]; then
  while IFS= read -r -d '' rec; do
    meta="${rec%%$'\t'*}"; path="${rec#*$'\t'}"; want="${meta##* }"; base="${path##*/}"
    case "$base" in *_core.rs|*_glue.rs) ;; *) continue ;; esac
    if [ -f "$RT/src/$base" ] && [ "$(git hash-object -- "$RT/src/$base" 2>/dev/null </dev/null)" = "$want" ]; then rs_same=$((rs_same + 1)); else rs_diff=$((rs_diff + 1)); rs_list+=("$base"); fi
  done < <(git ls-tree -r -z origin/main -- server/rust </dev/null)
  rproof="installed engine files same=$rs_same differ=$rs_diff"
else rproof="engine folder $RT/src not found (not checked)"; fi
echo "--- ADVANCE TECHNOLOGY PROOF (read only)"
echo "   PROOF kernel : $kproof"
echo "   PROOF rust   : $rproof"
if [ "$rs_diff" -gt 0 ]; then
  printf '      differs: %s\n' "${rs_list[*]:0:12}"
  echo "      the Rust engine on the server is older than the repo. Only if a step said Rust is needed, run:"
  echo "      git -C $W fetch -q origin main && bash <(git -C $W show origin/main:docs/cursor-work/server/rust-engine-install.sh) 2>&1 | tail -15"
fi
echo "   TECH (awam footer): Rust WASM kernel verifies answers in the browser, Rust/Tokio/Axum engine, WebTransport/QUIC/HTTP3 with honest poll fallback, TLS 1.3 AES-256-GCM with X25519MLKEM768, Ed25519 + ML-DSA-65 hybrid signatures, PostgreSQL 16 row level security, hash chains and Merkle logs, React 19, TanStack, Tailwind 4. WebSocket, Bun runtime and Node are not part of a Max screen."

echo "================ RESULT"
echo "memory file : $W/$MEMORY"
echo "memory stamp: $(grep -m1 'Aakhri update' "$W/$MEMORY" 2>/dev/null | cut -c1-80)"
echo "build       : $build"
echo "web /health : ${h:-?}   /app/domains : ${d:-?}"
echo "pm2 $APP : ${up:-?}   (uptime chhota = abhi restart hua, purana cache nikal gaya)"
echo "server==repo: src same=$same differ=$differ missing=$missing"
echo "backup      : $BK"
if [ "$fail" -eq 0 ] && [ "${h:-}" = "200" ]; then
  echo "OK - memory taza, server taza. Browser mein Ctrl+Shift+R."
else
  echo "KUCH GALAT (upar dekho) - yeh poora output claude ko paste karo."
  exit 1
fi
