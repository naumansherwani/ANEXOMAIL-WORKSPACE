#!/usr/bin/env bash
# READ ONLY (his 27 Dec 2026 22:23 SERVER = REPO MATCH law): for every file where the live old server (/opt/anexomail/src) differs from the repo,
# print how many lines differ and which functions (hunk headers), so the sync is planned from facts. Nothing is changed.
#   git -C /opt/anexomail-web fetch -q origin main && bash <(git -C /opt/anexomail-web show origin/main:docs/cursor-work/server/brain-drift-diff.sh) 2>&1 | tail -80
set -uo pipefail
REPO="${REPO:-/opt/anexomail-web}"; SRC="${BRAIN_SRC:-/opt/anexomail/src}"
git -C "$REPO" fetch -q origin main 2>/dev/null
T="$(mktemp -d)"; trap 'rm -rf "$T"' EXIT
for p in $(git -C "$REPO" ls-tree -r --name-only origin/main server | grep -E '^server/([^/]+|accounts/[^/]+|config/[^/]+|lib/[^/]+|mail/[^/]+|routes/[^/]+)\.ts$' | grep -v '\.test\.ts$'); do
  rel="${p#server/}"; live="$SRC/$rel"
  [ -f "$live" ] || { echo "== $rel: MISSING live (repo $(git -C "$REPO" show "origin/main:$p" | wc -l) lines)"; continue; }
  git -C "$REPO" show "origin/main:$p" > "$T/r"
  cmp -s "$T/r" "$live" && continue
  d="$(diff -u "$live" "$T/r")"
  add="$(printf '%s\n' "$d" | grep -c '^+[^+]')"; del="$(printf '%s\n' "$d" | grep -c '^-[^-]')"
  echo "== $rel: repo adds $add lines, live has $del lines the repo does not"
  printf '%s\n' "$d" | grep '^-' | grep -v '^---' | grep -iE 'router\.|\.(get|post|patch|delete|put)\(|export (async )?function|BUN_|CLOSED' | cut -c1-150 | head -4 | sed 's/^/   live only: /'
  printf '%s\n' "$d" | grep '^+' | grep -v '^+++' | grep -iE 'router\.|\.(get|post|patch|delete|put)\(|export (async )?function|410|moved_to' | cut -c1-150 | head -4 | sed 's/^/   repo only: /'
done
echo "(read only, nothing changed)"
