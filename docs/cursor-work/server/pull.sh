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
# Web (/opt/anexomail-web) AUR, sirf jab server/rust badla ho, Rust engine bhi isi ek line mein (his 10 Dec 2026 20:46 word: EK hi web install). Brain (anexomail-leo) alag.
# polar-rust-payment ko yeh script kabhi nahi chhuta.
set -u -o pipefail

W="${W:-/opt/anexomail-web}"
APP="${APP:-anexomail-web}"
BK="${BK:-/root/i9/sync-$(date +%Y%m%d-%H%M%S)}"
MANIFEST="docs/cursor-work/server/DEPLOY-MANIFEST.txt"
MEMORY="docs/cursor-work/CLAUDE-CHAT-CONTEXT-WITH-FOUNDER-NAUMAN-SHERWANI.md"

# SHORT ENDING (his 16 Dec 2026 04:00 word: tail -80 is too long to copy). The whole output is also written to PULL_LOG; at the very end a
# SHORT SUMMARY of about 15 lines repeats only what matters (build, health, sync, proofs, every !! / FAIL line, test accounts), so the install
# line needs only tail -20. The full log stays on the server for Claude when something fails.
PULL_LOG="${PULL_LOG:-/root/i9/pull-last.log}"
mkdir -p "$(dirname "$PULL_LOG")" 2>/dev/null
# NO TAIL (his 27 Dec 2026 22:54 word: "YEH TAIL WALA MASLA KERTA HAI"): the whole output goes ONLY to PULL_LOG; the screen gets one start line and,
# at the end, the SHORT SUMMARY, so the install line needs no tail and nothing important is ever cut off. If the script stops early, the last
# 25 lines of the log come to the screen by themselves.
exec 3>&1
exec >"$PULL_LOG" 2>&1
SUM_DONE=""
trap '[ -n "$SUM_DONE" ] || { echo "KUCH GALAT - install beech mein ruk gaya, aakhri lines (poora log: $PULL_LOG):" >&3; tail -25 "$PULL_LOG" >&3; }' EXIT
echo "Install chal raha hai (kuch minute). Poora log: $PULL_LOG — aakhir mein SHORT SUMMARY yahan aayegi." >&3
short_summary(){  # $1 = OK or FAIL; written to the log AND to the screen
  sleep 0.5
  SUM_DONE=1
  short_body "$1" > "$PULL_LOG.summary" 2>&1
  cat "$PULL_LOG.summary"; cat "$PULL_LOG.summary" >&3
}
short_body(){
  # INSTALL SCREEN (his 30 Dec 2026 12:43 word): WEB INSTALL SUCCESS, or WEB INSTALL FAILED with the reason. Only three named side matters that do not
  # touch the website (key copy road, test accounts, an old witness copy line) are kept off the screen as errors; they are named in one calm line and
  # stay in the log. Every other !! or FAIL line, also one nobody knows yet, still makes the install FAILED, so nothing real is ever hidden.
  local problems side
  problems="$(awk '/^== /{sec=$0} /^================ /{next} /!!|FAIL/{ if (sec ~ /^== (KEY COPY DIRECT ROAD|TEST ACCOUNTS)/ || /witness b journal records/ || /!! TEST ACCOUNTS/) next; if (!seen[$0]++) print }' "$PULL_LOG" 2>/dev/null | cut -c1-300 | tail -8)"
  side="$(awk '/^== /{sec=$0} /!!|FAIL/{ if (/witness b journal records/) s["witness copy"]=1; else if (/!! TEST ACCOUNTS/ || sec ~ /^== TEST ACCOUNTS/) s["test accounts"]=1; else if (sec ~ /^== KEY COPY DIRECT ROAD/) s["key copy road"]=1 } END{ for (k in s) printf "%s%s", (n++ ? ", " : ""), k }' "$PULL_LOG" 2>/dev/null)"
  if [ "$1" = OK ] && [ -z "$problems" ]; then echo "================ WEB INSTALL SUCCESS (SHORT SUMMARY, full log: $PULL_LOG)"
  else echo "================ WEB INSTALL FAILED (SHORT SUMMARY, full log: $PULL_LOG)"; echo "WAJAH (reason):"; printf '%s\n' "${problems:-the build or the health check did not pass; see the lines below}"; fi
  grep -E '^(PROOF gate lock:|build       :|web /health :|server==repo:)' "$PULL_LOG" 2>/dev/null | head -4
  grep -E '^== BRAIN (MATCH|SYNC):|^   PROOF brain:|^   !! BRAIN (DIFF|SYNC)' "$PULL_LOG" 2>/dev/null | awk '!seen[$0]++' | tail -6 | cut -c1-600
  grep -E '^   PROOF (rust|witness|kernel|answers|pin|road|direct road|webtransport: engine)|^   mail-size: PROOF|^== (RUST ENGINE|AWAM EDGE|ORG WITNESS):|^   test companies|^DONE\. Test accounts|^(ban gaya|.*aap ka password laga diya)' "$PULL_LOG" 2>/dev/null | awk '!seen[$0]++' | cut -c1-200 | head -16
  [ -z "$side" ] || echo "Side notes for Claude (website theek hai): $side"
  # 28 Dec 2026 (his word: WEB INTALLL BHUT TIME LETA HAI): every timed step on one line, so the slow step is a fact, never a guess
  printf 'time        : %s\n' "$(grep -oE 'TIME [a-z -]*\(seconds\): [^ ]+( [a-z-]+=[0-9]+)*|TIME tests \(seconds\): [0-9]+' "$PULL_LOG" 2>/dev/null | sed -E 's/TIME //; s/ ?\(seconds\)//; s/^: /web: /' | tr '\n' ';' | sed 's/;$//')"
}
T_ALL=$SECONDS
cd "$W" || { echo "FAIL: $W nahi mila"; exit 1; }
git fetch -q origin main </dev/null || { echo "FAIL: git fetch nahi chala (network?)"; exit 1; }
echo "origin/main = $(git rev-parse --short origin/main) · $(git log -1 --format=%s origin/main | cut -c1-80)"
# GATE LOCK, asked once more on his server (his 1 Jan 2027 01:47 word): a commit that went around the gate is never installed; docs/cursor-work/server/gate-lock.sh
if GL="$(bash <(git show origin/main:docs/cursor-work/server/gate-lock.sh) check origin/main 2>&1)"; then echo "PROOF gate lock: ${GL##*GATE LOCK: }"
else echo "FAIL: GATE LOCK, a commit did not pass the gate; nothing was changed"; printf '%s\n' "$GL" | head -5; exit 1; fi

T_START=$SECONDS
echo "--- server tree: badli hui files (git status --short, pehli 40)"
git status --short </dev/null | head -40
echo "--- server vs repo (src, bun.lock): jo file origin/main se alag hai (sync SE PEHLE ka haal)"
git diff --stat origin/main -- src bun.lock </dev/null | tail -25
echo "---"
T_STATUS=$((SECONDS - T_START))

mkdir -p "$BK"

# 1) memory + qaide (docs only; build ki zaroorat nahi). 10 Dec: ek hi git hash-object process (pehle har file par git show + cmp = ~2000 process, slow)
T_START=$SECONDS
docs_changed=0
dP=(); dW=(); dX=()
while IFS= read -r -d '' rec; do
  meta="${rec%%$'\t'*}"; path="${rec#*$'\t'}"
  dP+=("$path"); dW+=("${meta##* }")
  if [ -f "$path" ]; then dX+=("$path"); fi
done < <(git ls-tree -r -z origin/main -- AGENTS.md docs .cursor/rules </dev/null)
dH=(); if [ "${#dX[@]}" -gt 0 ]; then mapfile -t dH < <(printf '%s\n' "${dX[@]}" | git hash-object --stdin-paths 2>/dev/null); fi
declare -A dLOCAL=()
for i in "${!dX[@]}"; do dLOCAL["${dX[$i]}"]="${dH[$i]:-}"; done
for i in "${!dP[@]}"; do
  f="${dP[$i]}"
  if [ "${dLOCAL[$f]:-}" != "${dW[$i]}" ]; then
    tmp="$(mktemp)"
    git show "origin/main:$f" > "$tmp" 2>/dev/null </dev/null || { rm -f "$tmp"; continue; }
    if [ -f "$f" ]; then mkdir -p "$BK/$(dirname "$f")"; cp -p "$f" "$BK/$f"; fi
    mkdir -p "$(dirname "$f")"
    cp "$tmp" "$f"
    docs_changed=$((docs_changed + 1))
    rm -f "$tmp"
  fi
done
echo "memory/docs: $docs_changed file(s) taza kiye"
T_DOCS=$((SECONDS - T_START))

# 2) code (manifest): sha-guarded, build, restore-on-fail
# 10 Dec: ek hi python3 process + ek git cat-file --batch (pehle 1487 files x (git show + sha256sum + cmp) = ~4500 process, slow). Wahi sha guard, wahi lines.
T_START=$SECONDS
changed=()
had_backup=()
fail=0
manifest_fast() {
python3 - "$MANIFEST" "$BK" <<'PY'
import hashlib, os, shutil, subprocess, sys
manifest, bk = sys.argv[1], sys.argv[2]
raw = subprocess.run(["git", "show", "origin/main:" + manifest], capture_output=True).stdout.decode("utf-8", "replace")
ents = []
for line in raw.splitlines():
    s = line.strip()
    if not s or s.startswith("#"):
        continue
    parts = s.split()
    ents.append((parts[0], parts[1] if len(parts) > 1 else ""))
cat = subprocess.Popen(["git", "cat-file", "--batch"], stdin=subprocess.PIPE, stdout=subprocess.PIPE)
def blob(path):
    cat.stdin.write(("origin/main:" + path + "\n").encode()); cat.stdin.flush()
    head = cat.stdout.readline().split()
    if len(head) < 3 or head[1] != b"blob":
        return None
    data = cat.stdout.read(int(head[2])); cat.stdout.read(1)
    return data
for p, want in ents:
    data = blob(p)
    if data is None:
        print("MISSING\t" + p); continue
    got = hashlib.sha256(data).hexdigest()[:16]
    if got != want:
        print("MISMATCH\t%s\t%s\t%s" % (p, want, got)); continue
    if os.path.isfile(p):
        with open(p, "rb") as f:
            if f.read() == data:
                print("SAME\t" + p); continue
        d = os.path.join(bk, os.path.dirname(p)); os.makedirs(d, exist_ok=True)
        shutil.copy2(p, os.path.join(bk, p))
        print("BACKUP\t" + p)
    d = os.path.dirname(p)
    if d: os.makedirs(d, exist_ok=True)
    with open(p, "wb") as f:
        f.write(data)
    print("WROTE\t" + p)
cat.stdin.close(); cat.wait()
PY
}
manifest_slow() {
while read -r p want _; do
  case "${p:-}" in ''|'#'*) continue ;; esac
  tmp="$(mktemp)"
  if ! git show "origin/main:$p" > "$tmp" 2>/dev/null </dev/null; then
    printf 'MISSING\t%s\n' "$p"; rm -f "$tmp"; continue
  fi
  got="$(sha256sum "$tmp" | cut -c1-16)"
  if [ "$got" != "${want:-}" ]; then
    printf 'MISMATCH\t%s\t%s\t%s\n' "$p" "${want:-}" "$got"; rm -f "$tmp"; continue
  fi
  if [ -f "$p" ] && cmp -s "$tmp" "$p"; then
    printf 'SAME\t%s\n' "$p"; rm -f "$tmp"; continue
  fi
  if [ -f "$p" ]; then mkdir -p "$BK/$(dirname "$p")"; cp -p "$p" "$BK/$p"; printf 'BACKUP\t%s\n' "$p"; fi
  mkdir -p "$(dirname "$p")"
  cp "$tmp" "$p"; rm -f "$tmp"
  printf 'WROTE\t%s\n' "$p"
done < <(git show "origin/main:$MANIFEST" 2>/dev/null </dev/null)
}
if command -v python3 >/dev/null 2>&1; then runner=manifest_fast; else runner=manifest_slow; fi
while IFS=$'\t' read -r kind p w g; do
  case "$kind" in
    SAME)     echo "same   $p" ;;
    BACKUP)   had_backup+=("$p") ;;
    WROTE)    changed+=("$p"); echo "wrote  $p" ;;
    MISSING)  echo "MISSING repo mein: $p"; fail=1 ;;
    MISMATCH) echo "SHA MISMATCH $p (manifest $w, repo $g) - chhoda"; fail=1 ;;
  esac
done < <($runner)
T_MANIFEST=$((SECONDS - T_START))

build="skipped (code nahi badla)"
T_BUILD=0
if [ "${#changed[@]}" -gt 0 ]; then
  # a new dependency in package.json (QC1e: emojibase-data) must be installed BEFORE the build, else the build fails and the files are rolled back
  case " ${changed[*]} " in *" package.json "*) echo "--- package.json badli: bun install"; bun install > "$BK/install.log" 2>&1 </dev/null || { echo "bun install FAIL, aakhri 8 lines:"; tail -8 "$BK/install.log"; }; ;; esac
  T_START=$SECONDS
  # THE SITE STAYS WHOLE WHILE IT IS BUILT (31 Dec 2026 21:09, seen live: a visitor who came during the install met "This page didn't load", because the build empties
  # .output while the old program still answers from it). The new site is built in a folder beside this one and takes the place of the old one in one moment;
  # the page files of the last three days stay beside the new ones, so a page that is open during the install still finds its own. A build that fails touches nothing.
  NEXT="$(dirname "$PWD")/.$(basename "$PWD")-next"
  site_build() {
    local p; rm -rf "$NEXT"; mkdir -p "$NEXT" || return 1
    for p in src public scripts web-wasm package.json bun.lock bunfig.toml vite.config.ts tsconfig.json components.json .gitignore .env .env.*; do [ -e "$p" ] && { cp -a "$p" "$NEXT/" || return 1; }; done
    cp -al node_modules "$NEXT/node_modules" 2>/dev/null || cp -a node_modules "$NEXT/node_modules" || return 1
    rm -rf "$NEXT/node_modules/.vite"
    (cd "$NEXT" && bun run build:bun) </dev/null || return 1
    [ -s "$NEXT/.output/server/index.mjs" ] && [ -d "$NEXT/.output/public/assets" ] || { echo "the build made no whole site"; return 1; }
    if [ -d .output/public/assets ]; then (cd .output/public/assets && find . -maxdepth 1 -type f -mtime -3 -exec cp -aln -t "$NEXT/.output/public/assets/" {} +) 2>/dev/null || true; fi
    rm -rf .output-old; if [ -e .output ]; then mv .output .output-old || return 1; fi
    mv "$NEXT/.output" .output || { mv .output-old .output; return 1; }
  }
  if site_build > "$BK/build.log" 2>&1; then
    T_BUILD=$((SECONDS - T_START))
    build="OK"
  else
    echo "--- build log (aakhri 15 lines)"; tail -15 "$BK/build.log"
    for p in "${changed[@]}"; do
      if [ -f "$BK/$p" ]; then cp -p "$BK/$p" "$p"; else rm -f "$p"; fi
    done
    build="FAIL - purani files wapas rakh di, site waisi hi chal rahi hai"; fail=1
  fi
  rm -rf "$NEXT"
fi

# 3) pm2 restart HAMESHA (founder ka qaida)
pm2 restart "$APP" --update-env >/dev/null 2>&1 </dev/null
pm2 save >/dev/null 2>&1 </dev/null
rm -rf .output-old   # the old program has ended
sleep "${SETTLE:-4}"
# WAIT FOR THE APP (his 11 Dec 2026 21:5x paste: health was 000 right after the restart, so the Rust, witness, proof and account steps were all skipped and the line said KUCH GALAT):
# ask every 2 seconds, up to HEALTH_TRIES times (default 20 = 40 seconds), and go on as soon as it answers 200.
h=""; for _ in $(seq 1 "${HEALTH_TRIES:-20}"); do
  h="$(curl -s -o /dev/null -w '%{http_code}' --max-time 5 "http://127.0.0.1:3000/health" 2>/dev/null)"
  [ "$h" = "200" ] && break
  sleep 2
done
d="$(curl -s -o /dev/null -w '%{http_code}' --max-time 5 "http://127.0.0.1:3000/app/domains" 2>/dev/null)"

# 4) server == repo saboot (sync KE BAAD): src/ ki har file ka git-blob sha origin/main se
same=0; differ=0; missing=0; dl=()
T_START=$SECONDS
sP=(); sW=(); sX=()
while IFS= read -r -d '' rec; do
  meta="${rec%%$'\t'*}"; path="${rec#*$'\t'}"
  case "$path" in *.md) continue;; esac   # rule/readme files are repo-only, never synced: not part of the server==repo proof (11 Nov: 38 false MISSING lines)
  sP+=("$path"); sW+=("${meta##* }")
  if [ -f "$path" ]; then sX+=("$path"); fi
done < <(git ls-tree -r -z origin/main -- src </dev/null)
sH=(); if [ "${#sX[@]}" -gt 0 ]; then mapfile -t sH < <(printf '%s\n' "${sX[@]}" | git hash-object --stdin-paths 2>/dev/null); fi
declare -A sLOCAL=()
for i in "${!sX[@]}"; do sLOCAL["${sX[$i]}"]="${sH[$i]:-}"; done
for i in "${!sP[@]}"; do
  path="${sP[$i]}"
  if [ ! -f "$path" ]; then missing=$((missing + 1)); dl+=("MISSING $path"); continue; fi
  if [ "${sLOCAL[$path]:-}" = "${sW[$i]}" ]; then same=$((same + 1)); else differ=$((differ + 1)); dl+=("DIFF    $path"); fi
done
T_PROOF=$((SECONDS - T_START))
echo "--- server vs repo (SYNC KE BAAD): src/ same=$same differ=$differ missing=$missing"
if [ "${#dl[@]}" -gt 0 ]; then printf '    %s\n' "${dl[@]:0:25}"; fi
up="$(pm2 jlist 2>/dev/null </dev/null | python3 -c 'import json,sys,time
try:
    for p in json.load(sys.stdin):
        if p.get("name")==sys.argv[1]:
            e=p["pm2_env"]; print("%s uptime=%ds restarts=%s"%(e.get("status"), int(time.time()-e.get("pm_uptime",0)/1000), e.get("restart_time")))
except Exception:
    print("?")' "$APP")"

# 5) ADVANCE TECHNOLOGY PROOF (his 10 Dec 2026 02:02 and 02:11 word: the WEB pull carries the advance technology like the Hub install and has NOTHING to do with the Rust engine). READ-ONLY lines, they never change the exit code.
pin="$(git show origin/main:src/lib/kernel/pin.gen.ts 2>/dev/null </dev/null)"
kurl="$(printf '%s\n' "$pin" | sed -n 's/.*url: "\([^"]*\)".*/\1/p' | head -1)"
ksha="$(printf '%s\n' "$pin" | sed -n 's/.*sha256: "\([0-9a-f]*\)".*/\1/p' | head -1)"
kver="$(printf '%s\n' "$pin" | sed -n 's/.*version: "\([^"]*\)".*/\1/p' | head -1)"
if [ -n "$kurl" ] && [ -n "$ksha" ]; then
  kgot="$(curl -s --max-time 8 "http://127.0.0.1:3000$kurl" 2>/dev/null </dev/null | sha256sum | cut -d' ' -f1)"
  if [ "$kgot" = "$ksha" ]; then kproof="SAME (Rust WASM kernel $kver, served sha ${ksha:0:12} = repo pin)"; else kproof="DIFFERENT or not reachable (served ${kgot:0:12}, repo pin ${ksha:0:12})"; fi
else kproof="repo pin not readable"; fi
echo "--- ADVANCE TECHNOLOGY PROOF (read only)"
echo "   PROOF kernel : $kproof"
echo "   PROOF source : web files on the server vs origin/main: same=$same differ=$differ missing=$missing"
echo "   TECH (awam footer): Rust WASM kernel verifies answers in the browser, Rust/Tokio/Axum engine, WebTransport/QUIC/HTTP3 with honest poll fallback, TLS 1.3 AES-256-GCM with X25519MLKEM768, Ed25519 + ML-DSA-65 hybrid signatures, PostgreSQL 16 row level security, hash chains and Merkle logs, React 19, TanStack, Tailwind 4. WebSocket, Bun runtime and Node are not part of a Max screen."

echo "================ RESULT"
echo "memory file : $W/$MEMORY"
echo "memory stamp: $(grep -m1 'Aakhri update' "$W/$MEMORY" 2>/dev/null | cut -c1-80)"
echo "build       : $build"
echo "web /health : ${h:-?}   /app/domains : ${d:-?}"
echo "pm2 $APP : ${up:-?}   (uptime chhota = abhi restart hua, purana cache nikal gaya)"
echo "server==repo: src same=$same differ=$differ missing=$missing"
echo "backup      : $BK"
echo "TIME (seconds): status=${T_STATUS:-0} docs-sync=${T_DOCS:-0} manifest=${T_MANIFEST:-0} build=${T_BUILD:-0} proof=${T_PROOF:-0} total=$((SECONDS - T_ALL))"
if [ "$fail" -eq 0 ] && [ "${h:-}" = "200" ]; then
  # RUST ENGINE INSIDE THE WEB LINE (his 10 Dec 2026 20:46 word, in anger: ONE web install carries EVERY awam change, the advance technology included; he does not run two
  # lines). Rust is installed only when server/rust on origin/main differs from the tree last installed here (marker holds the git tree id, no secret). The installer
  # (rust-engine-install.sh from origin/main) keeps its own unit tests, backup, build, one restart, health check and rollback; a failed Rust step prints a plain line, rolls
  # back by itself and does NOT change this script's exit code. SKIP_RUST=1 skips it. This replaces his 10 Dec 02:11 word that the web line has nothing to do with Rust.
  if [ -z "${SKIP_RUST:-}" ]; then
    RMARK="${RUST_MARK:-/var/lib/anexomail/rust-installed.tree}"
    # the marker covers the engine sources AND the installer and its Cargo helpers, so a faster build profile or an installer fix also reaches the server in this one line
    rtree="$(git -C "$W" rev-parse "origin/main:server/rust" 2>/dev/null </dev/null)"
    if [ -n "$rtree" ]; then
      rtree="$({ printf '%s\n' "$rtree"; for rf in rust-engine-install.sh cargo_fast_profile.py cargo_migration_deps.py; do git -C "$W" rev-parse "origin/main:docs/cursor-work/server/$rf" 2>/dev/null </dev/null; done; } | sha1sum | cut -c1-40)"
    fi
    rhave="$(cat "$RMARK" 2>/dev/null </dev/null)"
    T_RUST_START=$SECONDS
    if [ -z "$rtree" ]; then
      echo "== RUST ENGINE: server/rust origin/main par nahi mila, chhod diya"
    elif [ "$rtree" = "$rhave" ]; then
      echo "== RUST ENGINE: already same (server/rust tree ${rtree:0:12}), kuch install nahi karna"
    else
      echo "== RUST ENGINE: server/rust badla (${rhave:0:12} -> ${rtree:0:12}), isi line mein install ho raha hai (tests, backup, build, restart, health, rollback)"
      RS="$(mktemp)"
      if git -C "$W" show "origin/main:docs/cursor-work/server/rust-engine-install.sh" >"$RS" 2>/dev/null && [ -s "$RS" ]; then
        rout="$(bash "$RS" 2>&1 </dev/null)"; rrc=$?
        echo "$rout" | tail -14
        rh="$(curl -s -o /dev/null -w '%{http_code}' --max-time 6 "${RPC:-http://127.0.0.1:3200}/rpc/health" 2>/dev/null)"
        if [ "$rrc" -eq 0 ] && [ "${rh:-}" = "200" ]; then
          mkdir -p "$(dirname "$RMARK")" 2>/dev/null; printf '%s\n' "$rtree" >"$RMARK" 2>/dev/null
          echo "   PROOF rust   : engine installed = origin/main server/rust (tree ${rtree:0:12}), /rpc/health $rh"
        else
          # the reason itself in the short summary, so the log need not be opened (1 Jan 2027)
          echo "$rout" | grep -E '^(error|FAIL:|PATCH FAIL|!! .*(FAIL|health =))' | sort -u | head -4 | cut -c1-200 | sed 's/^/!! RUST REASON: /'
          echo "!! RUST ENGINE FAIL (rc=$rrc, health ${rh:-?}): installer ne khud rollback kiya; upar ki lines Claude ko bhejein. Web install khud theek hai."
        fi
      else
        echo "!! RUST ENGINE: installer origin/main se nahi aaya, chhod diya (web install khud theek hai)"
      fi
      rm -f "$RS"
    fi
    echo "TIME rust (seconds): $((SECONDS - T_RUST_START))"
    # P4 AW-R52-A proof (read only, prints only the PUBLIC key id): the dashboard answers carry Ed25519 AND ML-DSA-65 signatures the browser kernel checks
    ak="$(curl -s --max-time 6 "${RPC:-http://127.0.0.1:3200}/rpc/answer-keys" 2>/dev/null </dev/null)"
    akid="$(printf '%s' "$ak" | sed -n 's/.*"kid":"\([0-9a-f]*\)".*/\1/p')"
    aalg="$(printf '%s' "$ak" | sed -n 's/.*"alg":"\([^"]*\)".*/\1/p')"
    ahdr="$(curl -s -D - -o /dev/null --max-time 8 -X POST -H 'content-type: application/json' -H 'x-ax-nonce: 00112233445566778899aabbccddeeff' -d '{}' "${RPC:-http://127.0.0.1:3200}/rpc/dashboard.summary" 2>/dev/null </dev/null | grep -ci '^x-ax-sig: v1\.')"
    if [ -n "$akid" ] && [ "${ahdr:-0}" -ge 1 ]; then echo "   PROOF answers: dashboard answers signed ($aalg), key id $akid; the browser kernel checks both signatures (Data unavailable if one fails)"
    else echo "   PROOF answers: NOT signed yet (key page: ${akid:-none}, signed header: ${ahdr:-0}); the dashboard shows Data unavailable until the Rust step is installed. Send these lines to Claude."; fi
    # P4-6 (24 Dec 2026, read only): the served answer keys against the pin in the page code (src/lib/answer-key-pin.ts); DIFFERENT = every verified screen says Data unavailable
    apin="$(git show origin/main:src/lib/answer-key-pin.ts 2>/dev/null </dev/null | grep -o '"[0-9a-f]\{64\}\([0-9a-f]\{64\}\)\{0,1\}"' | tr -d '"' | tr '\n' ' ')"
    afp="$(printf '%s' "$ak" | python3 -c 'import sys,json,base64,hashlib
try:
  j=json.load(sys.stdin); d=lambda s: base64.urlsafe_b64decode(s+"="*(-len(s)%4)); b=d(j["ed25519"])+d(j["ml_dsa_65"]); print(hashlib.sha256(b).hexdigest()+" "+hashlib.sha512(b).hexdigest())
except Exception: print("")' 2>/dev/null)"
    afp5="${afp#* }"; afp="${afp%% *}"
    if [ -n "$afp" ] && [ -n "$afp5" ] && printf '%s' " $apin " | grep -q " $afp " && printf '%s' " $apin " | grep -q " $afp5 "; then echo "   PROOF pin: served answer keys = the pin in the page code, SHA-256 AND SHA-512 (SAME)"
    else echo "   !! PROOF pin: served answer keys ${afp:0:16} are NOT in the page pin (${apin:0:16}); verified screens would say Data unavailable. Send this line to Claude."; fi
    # WT-ALL + THE SEAL (13 Dec 2026, read only): what the engine's public key page says about the road and the proofs
    awt="$(printf '%s' "$ak" | grep -c '"wt":1')"; aseal="$(printf '%s' "$ak" | sed -n 's/.*"seal":"\([^"]*\)".*/\1/p')"
    echo "   PROOF road: WebTransport signed frames: $([ "${awt:-0}" -ge 1 ] && echo yes || echo no); seal (SHA-256 AND SHA-512): ${aseal:-not yet}"
  fi
  # P6 AW-R52-C awam edge (his 11 Dec 2026 words: AWAM KA VAADA PURA KERNA HAI, ONE WEB LINE FOR EVERYTHING). The awam TLS terminator (server/awam-edge, K5a, AES-256-only) gets the
  # post-quantum group X25519MLKEM768. This step runs awam-edge-update.sh from origin/main ONLY when the awam-edge tree or that script changed (marker holds a git tree id, no secret):
  # tests first (a failure installs nothing), one build, one restart of the SAME service on the SAME port, a proof on the public path, rollback of the binary on failure.
  # It never changes this script's exit code. SKIP_AWAM_EDGE=1 skips it.
  if [ -z "${SKIP_AWAM_EDGE:-}" ]; then
    AMARK="${AWAM_EDGE_MARK:-/var/lib/anexomail/awam-edge-installed.tree}"
    atree="$(git -C "$W" rev-parse "origin/main:server/awam-edge" 2>/dev/null </dev/null)"
    if [ -n "$atree" ]; then
      atree="$({ printf '%s\n' "$atree"; git -C "$W" rev-parse "origin/main:docs/cursor-work/server/awam-edge-update.sh" 2>/dev/null </dev/null; } | sha1sum | cut -c1-40)"
    fi
    ahave="$(cat "$AMARK" 2>/dev/null </dev/null)"
    T_AE_START=$SECONDS
    if [ -z "$atree" ]; then
      echo "== AWAM EDGE: server/awam-edge origin/main par nahi mila, chhod diya"
    elif [ "$atree" = "$ahave" ]; then
      echo "== AWAM EDGE: already same (tree ${atree:0:12}), kuch install nahi karna"
    else
      echo "== AWAM EDGE: server/awam-edge badla (${ahave:0:12} -> ${atree:0:12}), isi line mein update ho raha hai (tests, build, ONE restart, proof, rollback)"
      AS="$(mktemp)"
      if git -C "$W" show "origin/main:docs/cursor-work/server/awam-edge-update.sh" >"$AS" 2>/dev/null && [ -s "$AS" ]; then
        aout="$(REPO="$W" bash "$AS" 2>&1 </dev/null)"; arc=$?
        echo "$aout" | tail -14
        if [ "$arc" -eq 0 ]; then
          mkdir -p "$(dirname "$AMARK")" 2>/dev/null; printf '%s\n' "$atree" >"$AMARK" 2>/dev/null
        else
          echo "!! AWAM EDGE FAIL (rc=$arc): purana binary wapas ya chhua nahi gaya; upar ki lines Claude ko bhejein. Web install khud theek hai."
        fi
      else
        echo "!! AWAM EDGE: updater origin/main se nahi aaya, chhod diya (web install khud theek hai)"
      fi
      rm -f "$AS"
    fi
    echo "TIME awam-edge (seconds): $((SECONDS - T_AE_START))"
  fi
  # E271 MAIL DELIVER (his 24 Dec 2026 04:36 word: no Lovable setting may do nothing, one WEB line for everything): the incoming-mail program (server/rust/deliver_bin.rs) keeps the
  # read-receipt request header so the Read receipts setting gets its real effect. rust-deliver-install.sh from origin/main runs ONLY when deliver_bin.rs, imip_core.rs or that installer
  # changed (marker holds one sha1, no secret): unit tests first (a failure changes nothing), one build, two test deliveries to registered test names, Postfix untouched when it is already
  # on Rust, rollback on failure. It never changes this script's exit code. SKIP_MAIL_DELIVER=1 skips it.
  if [ -z "${SKIP_MAIL_DELIVER:-}" ]; then
    DMARK="${MAIL_DELIVER_MARK:-/var/lib/anexomail/mail-deliver-installed.tree}"
    dtree="$({ for f in server/rust/deliver_bin.rs server/rust/imip_core.rs docs/cursor-work/server/rust-deliver-install.sh; do git -C "$W" rev-parse "origin/main:$f" 2>/dev/null </dev/null; done; } | sha1sum | cut -c1-40)"
    dhave="$(cat "$DMARK" 2>/dev/null </dev/null)"
    T_MD_START=$SECONDS
    if [ "$dtree" = "$dhave" ]; then
      echo "== MAIL DELIVER: already same (${dtree:0:12}), kuch install nahi karna"
    else
      echo "== MAIL DELIVER: aane wali mail ka program badla (${dhave:0:12} -> ${dtree:0:12}), isi line mein update ho raha hai (tests, build, test mail, rollback)"
      DS="$(mktemp)"
      if git -C "$W" show "origin/main:docs/cursor-work/server/rust-deliver-install.sh" >"$DS" 2>/dev/null && [ -s "$DS" ]; then
        dout="$(REPO="$W" bash "$DS" 2>&1 </dev/null)"; drc=$?
        echo "$dout" | tail -10
        if [ "$drc" -eq 0 ]; then
          mkdir -p "$(dirname "$DMARK")" 2>/dev/null; printf '%s\n' "$dtree" >"$DMARK" 2>/dev/null
        else
          echo "!! MAIL DELIVER FAIL (rc=$drc): purana program wapas ya chhua nahi gaya, mail chalti rahi; upar ki lines Claude ko bhejein. Web install khud theek hai."
        fi
      else
        echo "!! MAIL DELIVER: installer origin/main se nahi aaya, chhod diya (web install khud theek hai)"
      fi
      rm -f "$DS"
    fi
    echo "TIME mail-deliver (seconds): $((SECONDS - T_MD_START))"
  fi
  # FINAL AUDIT 28 Dec 2026 (root): the shared files of the witness are read from the program's own #[path] lines (before: a fixed list, so a change of a
  # NEW shared file such as wimse2_core.rs would never have rebuilt the witness and the two programs could drift apart).
  # ORG-S2 (phase BL-AWAM-ORG, his 11 Dec 2026 words: S2 shuru kero; the head signer is inside the Rust step above, the witness is its own program): org-witness-install.sh from origin/main runs ONLY when the
  # witness sources, the four shared Rust files or the installer changed (marker holds a git tree id, no secret): tests first, one build, own system user, keys and token made once (never printed), registration with
  # PUBLIC values only, hardened systemd unit, proof. It writes NO data into any company (no fake rows, ever). It never changes this script's exit code. SKIP_ORG_WITNESS=1 skips it.
  # After it, org-heads-proof.sh (read only) prints in plain words what the signer and the witnesses have done so far.
  if [ -z "${SKIP_ORG_WITNESS:-}" ]; then
    OWMARK="${ORG_WITNESS_MARK:-/var/lib/anexomail/org-witness-installed.tree}"
    owtree="$(git -C "$W" rev-parse "origin/main:server/org-witness" 2>/dev/null </dev/null)"
    if [ -n "$owtree" ]; then
      owtree="$({ printf '%s\n' "$owtree"; for owf in $(git -C "$W" show origin/main:server/org-witness/src/main.rs 2>/dev/null </dev/null | grep -oE '#\[path = "\.\./\.\./rust/[a-z0-9_]+\.rs"\]' | sed -E 's#.*/rust/([a-z0-9_]+\.rs).*#server/rust/\1#' | sort -u) docs/cursor-work/server/org-witness-install.sh; do git -C "$W" rev-parse "origin/main:$owf" 2>/dev/null </dev/null; done; printf 'witness-b-env=%s\n' "$( [ -s "${ORG_WITNESS_ETC:-/etc/anexomail}/org-witness-b.env" ] && sha1sum <"${ORG_WITNESS_ETC:-/etc/anexomail}/org-witness-b.env" | cut -c1-40 || echo none )"; } | sha1sum | cut -c1-40)"
    fi
    owhave="$(cat "$OWMARK" 2>/dev/null </dev/null)"
    T_OW_START=$SECONDS
    if [ -z "$owtree" ]; then
      echo "== ORG WITNESS: server/org-witness origin/main par nahi mila, chhod diya"
    elif [ "$owtree" = "$owhave" ]; then
      echo "== ORG WITNESS: already same (tree ${owtree:0:12}), kuch install nahi karna"
    else
      echo "== ORG WITNESS: badla (${owhave:0:12} -> ${owtree:0:12}), isi line mein install ho raha hai (tests, build, user, keys, registration, service, proof)"
      OWS="$(mktemp)"
      if git -C "$W" show "origin/main:docs/cursor-work/server/org-witness-install.sh" >"$OWS" 2>/dev/null && [ -s "$OWS" ]; then
        owout="$(REPO="$W" bash "$OWS" 2>&1 </dev/null)"; owrc=$?
        echo "$owout" | tail -16
        if [ "$owrc" -eq 0 ] && ! echo "$owout" | grep -q "^SKIP:"; then
          mkdir -p "$(dirname "$OWMARK")" 2>/dev/null; printf '%s\n' "$owtree" >"$OWMARK" 2>/dev/null
          echo "   PROOF witness: org witness installed = origin/main server/org-witness (tree ${owtree:0:12})"
        elif [ "$owrc" -ne 0 ]; then
          echo "!! ORG WITNESS FAIL (rc=$owrc): kuch bhi adhoora nahi chhoda gaya; upar ki lines Claude ko bhejein. Web install khud theek hai."
        fi
      else
        echo "!! ORG WITNESS: installer origin/main se nahi aaya, chhod diya (web install khud theek hai)"
      fi
      rm -f "$OWS"
    fi
    echo "TIME org-witness (seconds): $((SECONDS - T_OW_START))"
  fi
  OHP="$(mktemp)"
  if git -C "$W" show "origin/main:docs/cursor-work/server/org-heads-proof.sh" >"$OHP" 2>/dev/null && [ -s "$OHP" ]; then
    echo "== ORG HEADS (read only: signer, witnesses, quorum, ledger)"
    bash "$OHP" 2>&1 </dev/null | tail -10
  fi
  rm -f "$OHP"
  # K11.1 V14-11 (his 26 Dec 2026 06:29 word): the key copy engine's own direct database road (attvault-db-login.sh, idempotent: SAME when it answers).
  # Runs only when SQL E283 made the role; never changes this script's exit code; never prints the password. SKIP_ATTVAULT_DB=1 skips it.
  if [ -z "${SKIP_ATTVAULT_DB:-}" ]; then
    ADL="$(mktemp)"
    if git -C "$W" show "origin/main:docs/cursor-work/server/attvault-db-login.sh" >"$ADL" 2>/dev/null && [ -s "$ADL" ]; then
      echo "== KEY COPY DIRECT ROAD (V14-11)"
      bash "$ADL" 2>&1 </dev/null | tail -4
    fi
    rm -f "$ADL"
  fi
  # P5 AW-R52-B certificate refresh (his 11 Dec 2026 words: P5 starts after P3 and P4 are green; the live feed must run on WebTransport). The Rust engine listens on UDP 3443 with a
  # one-time copy of Caddy's certificate that went stale (-28 days on 11 Dec). wt-cert-refresh.sh (from origin/main, idempotent) copies Caddy's renewed certificate when the copy is
  # missing, expired or older, restarts the engine ONCE only if the copy changed, and installs a daily job so nobody has to do it again. It never changes this script's exit code.
  # SKIP_WT_CERT=1 skips it. It runs BEFORE the proof below so the proof shows the result.
  if [ -z "${SKIP_WT_CERT:-}" ]; then
    WCR="$(mktemp)"
    if git -C "$W" show "origin/main:docs/cursor-work/server/wt-cert-refresh.sh" >"$WCR" 2>/dev/null && [ -s "$WCR" ]; then
      echo "== WEBTRANSPORT CERTIFICATE (copy of Caddy's certificate for the Rust engine)"
      bash "$WCR" 2>&1 </dev/null | tail -9
    fi
    rm -f "$WCR"
  fi
  # P5 AW-R52-B proof (read only, no secret, never changes the exit code): is the server side of WebTransport ready, and if not, which part is missing.
  WTP="$(mktemp)"
  if git -C "$W" show "origin/main:docs/cursor-work/server/wt-proof.sh" >"$WTP" 2>/dev/null && [ -s "$WTP" ]; then
    bash "$WTP" 2>&1 </dev/null | tail -6
  fi
  rm -f "$WTP"
  # MAIL SIZE (his 13 Dec 2026 23:16 word: only his note counts; the email attachment of his package table, 25 to 250 MB, must really go out). mail-size-raise.sh
  # (from origin/main, idempotent): Postfix and ClamAV are raised to carry the largest attachment of his table, backups first, rollback on any failure, and only then the database
  # door of E237 raises the ceiling and writes the promises as kept. It never changes this script's exit code. SKIP_MAIL_SIZE=1 skips it.
  if [ -z "${SKIP_MAIL_SIZE:-}" ]; then
    MSR="$(mktemp)"
    if git -C "$W" show "origin/main:docs/cursor-work/server/mail-size-raise.sh" >"$MSR" 2>/dev/null && [ -s "$MSR" ]; then
      echo "== MAIL SIZE (the attachment of his package table really goes out)"
      bash "$MSR" 2>&1 </dev/null | tail -8 || true
    fi
    rm -f "$MSR"
  fi
  # TEST ACCOUNTS (his 10 Dec 2026 03:23 word: the password is asked by the WEB install, twice, like the Hub; the SQL line stays untouched). max-account.sh comes from
  # origin/main, asks only when an account is missing or its password was not yet given, and never stores the password. It does not change this script's exit code.
  if [ -z "${SKIP_TEST_ACCOUNTS:-}" ]; then
    MAS="$(mktemp)"
    if git -C "$W" show "origin/main:docs/cursor-work/server/max-account.sh" >"$MAS" 2>/dev/null && [ -s "$MAS" ]; then
      echo "== TEST ACCOUNTS (Business Max + Business Premium)"; echo "   (and basic.test, his 16 Dec 2026 word)"
      mout="$(bash "$MAS" 2>&1 </dev/null)"; mrc=$?
      printf '%s\n' "$mout" | grep -E '^FAIL|PROOF login .*FAIL' | head -6   # 16 Dec: the reason line must reach the SHORT SUMMARY (tail -12 cut it)
      echo "$mout" | tail -12
      [ "$mrc" -eq 0 ] || echo "!! TEST ACCOUNTS FAIL (upar ki lines Claude ko bhejein; web install khud theek hai)"
    fi
    rm -f "$MAS"
  fi
  # SERVER = REPO MATCH (his 27 Dec 2026 22:23 + 22:54 law, docs/claude/SERVER-REPO-MATCH-LAW-27DEC.md: "REPO AUR SERVER KA CODES HAMESHA MATCH HOGA").
  # Every install compares the repo's Bun server files (server/*.ts, accounts, config, lib, mail, routes) with the live old server; when they differ,
  # brain-sync-install.sh brings the live files to the repo by itself (build first, backup, one restart, door proofs, restore on any failure), then
  # the match is counted again. routes/billing-sync.ts joined the match in K11.3.D by his 27 Dec 2026 23:54 word.
  BSRC="${BRAIN_SRC:-/opt/anexomail/src}"
  brain_count() {
    bs=0; bd=0; bm=0; blist=""; bapart=""
    for bp in $(git -C "$W" ls-tree -r --name-only origin/main server 2>/dev/null | grep -E '^server/([^/]+|accounts/[^/]+|config/[^/]+|lib/[^/]+|mail/[^/]+|routes/[^/]+)\.ts$' | grep -v '\.test\.ts$'); do
      brel="${bp#server/}"
      if [ ! -f "$BSRC/$brel" ]; then bm=$((bm+1)); blist="$blist $brel(missing)"; continue; fi
      if cmp -s <(git -C "$W" show "origin/main:$bp") "$BSRC/$brel"; then bs=$((bs+1));
      elif false; then bapart="";
      else bd=$((bd+1)); blist="$blist $brel"; fi
    done
  }
  if [ -d "$BSRC" ]; then
    brain_count
    if [ $((bd+bm)) -gt 0 ] && [ -z "${SKIP_BRAIN_SYNC:-}" ]; then
      BSY="$(mktemp)"
      if git -C "$W" show "origin/main:docs/cursor-work/server/brain-sync-install.sh" >"$BSY" 2>/dev/null && [ -s "$BSY" ]; then
        bash "$BSY" </dev/null 2>&1 | cut -c1-600
      fi
      rm -f "$BSY"
      brain_count
    fi
    echo "== BRAIN MATCH: same=$bs diff=$bd missing=$bm (repo Bun server files against the live old server)$bapart"
    [ $((bd+bm)) -eq 0 ] || echo "   !! BRAIN DIFF:$blist" | cut -c1-600
  else
    echo "== BRAIN MATCH: the live old server folder $BSRC is not on this machine"
  fi
  short_summary OK
  m="OK - memory taza, server taza. Browser mein Ctrl+Shift+R."
  grep -q "WEB INSTALL FAILED" "$PULL_LOG.summary" && m="Upar ki WAJAH Claude ko bhejein."; echo "$m"; echo "$m" >&3
else
  short_summary FAIL
  m="KUCH GALAT - yeh SHORT SUMMARY Claude ko paste karo (poora log: $PULL_LOG)."; echo "$m"; echo "$m" >&3
  exit 1
fi
