#!/usr/bin/env bash
# ENGINE TRY (1 Jan 2027, after the engine of c41e7445a did not build on his server): the REAL installer joins and builds the engine before a commit, not a hand-joined copy.
#   bash docs/cursor-work/server/engine-try.sh <crate that stands like his server: Cargo.toml, Cargo.lock, src> <cargo target dir> [dir for the joined src]
# The staged tree is what gets tried. Twice: over the engine of his server, and over its own result. Receipt: docs/claude/state/ENGINE-TRY-RECEIPT.txt, asked for by the gate.
set -uo pipefail
cd "$(git rev-parse --show-toplevel)" || exit 2
BASE="$(cd "$1" && pwd)"; TD="$2"; OUT="${3:-}"; W="$(mktemp -d)"; trap 'rm -rf "$W"' EXIT
R=docs/claude/state/ENGINE-TRY-RECEIPT.txt; rm -f "$R"
# what is tried is the staged tree and the receipt names the working files: they have to be the same, or an old engine gets the receipt of a new one (1 Jan 2027, found by the watch test)
LATE="$(git diff --name-only -- server/rust docs/cursor-work/server/rust-engine-install.sh; git ls-files --others --exclude-standard -- 'server/rust/*.rs')"
[ -z "$LATE" ] || { echo "ENGINE TRY: FAIL, not staged yet, so it would not be tried: $(echo $LATE)"; exit 1; }
git init -q --bare "$W/repo" && echo "$(git rev-parse --absolute-git-dir)/objects" >"$W/repo/objects/info/alternates" && git -C "$W/repo" update-ref refs/remotes/origin/main "$(git commit-tree "$(git write-tree)" -m try)" || exit 2
mkdir -p "$W/t" "$W/bin"; cp "$BASE/Cargo.toml" "$BASE/Cargo.lock" "$W/t/"; cp -r "$BASE/src" "$W/t/src"
REAL="$(command -v cargo)"
printf '#!/bin/sh\nexit 0\n' >"$W/bin/pm2"
printf '#!/bin/sh\n[ "$1" = build ] && { rm -rf "%s/joined"; cp -r src "%s/joined"; exec env CARGO_TARGET_DIR="%s" "%s" build --offline; }\nexec "%s" "$@"\n' "$W" "$W" "$TD" "$REAL" "$REAL" >"$W/bin/cargo"
chmod +x "$W/bin/"*
git show "$(git write-tree):docs/cursor-work/server/rust-engine-install.sh" >"$W/inst.sh"
for run in 1 2; do
  PATH="$W/bin:$PATH" REPO="$W/repo" TARGET="$W/t" RPC=http://127.0.0.1:1 bash "$W/inst.sh" </dev/null >"$W/log$run" 2>&1
  # the first run builds; the second one finds everything joined and changes nothing
  want='^   build OK'; [ "$run" = 2 ] && want='kuch badla nahi'
  if ! grep -q "$want" "$W/log$run"; then echo "ENGINE TRY $run: FAIL"; grep -E '^(error|FAIL|PATCH FAIL|!!)' -A6 "$W/log$run" | head -40 | cut -c1-200; tail -5 "$W/log$run" | cut -c1-200; exit 1; fi
  [ "$run" = 1 ] && { rm -rf "$W/t/src"; cp -r "$W/joined" "$W/t/src"; }
  echo "ENGINE TRY $run: $([ "$run" = 1 ] && echo 'the installer joined and built the engine' || echo 'run again, nothing to change')"
done
[ -n "$OUT" ] && { rm -rf "$OUT"; cp -r "$W/joined" "$OUT"; }
{ echo "ENGINE TRY $(TZ=Asia/Karachi date '+%d %b %Y %H:%M PKT')"; echo "installer over the engine of his server: build OK; again over its own result: nothing to change"
  echo "tree $(cat $(git ls-files 'server/rust/*.rs' | sort) docs/cursor-work/server/rust-engine-install.sh | sha256sum | cut -c1-64)"; } >"$R"
cat "$R"
