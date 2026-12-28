#!/usr/bin/env bash
# BRAIN SYNC (his 27 Dec 2026 22:23 + 22:54 law SERVER = REPO MATCH: "REPO AUR SERVER KA CODES HAMESHA MATCH HOGA"). Makes the live old server
# (Bun :3100, pm2 anexomail-leo, /opt/anexomail/src) equal to the repo's server/*.ts, accounts, config, lib, mail and routes, every file except the
# ones his own word keeps apart (none since K11.3.D: his 27 Dec 23:54 word brought routes/billing-sync.ts into the match). pull.sh runs it by itself whenever BRAIN MATCH shows a
# difference; it can also run alone:
#   git -C /opt/anexomail-web fetch -q origin main && bash <(git -C /opt/anexomail-web show origin/main:docs/cursor-work/server/brain-sync-install.sh)
# Order: list the differing files, build the new tree in a temporary copy first (nothing changes if it does not build), back up every file it
# replaces, write, ONE restart, health, door proofs, and put every old file back (and remove the new ones) if any check fails.
# Rust, the website, Polar, polar-rust-payment and .env are never touched.
set -uo pipefail
REPO="${REPO:-/opt/anexomail-web}"; SRC="${BRAIN_SRC:-/opt/anexomail/src}"; URL="${BRAIN_URL:-http://127.0.0.1:3100}"
BUN="${BUN:-$(command -v bun || echo /root/.bun/bin/bun)}"; RESTART="${BRAIN_RESTART:-pm2 restart anexomail-leo --update-env >/dev/null 2>&1 && pm2 save >/dev/null 2>&1}"
STAMP="$(date +%Y%m%d-%H%M%S)"; B="${BRAIN_BACKUP:-/root/anexomail-backups/brain-sync-$STAMP}"
KEEP_APART=""   # K11.3.D: his 27 Dec 2026 23:54 word "billing-sync ... YEH MERI HAAN HAI LEKINN YEH USI PHASE MAIN K11.3 KE NADAR FIX HOGAY": routes/billing-sync.ts now joins the match (its customer doors answer 410)
[ -f "$SRC/index.ts" ] || { echo "== BRAIN SYNC: live old server folder $SRC not found, nothing done"; exit 0; }
git -C "$REPO" fetch -q origin main 2>/dev/null
T="$(mktemp -d)"; trap 'rm -rf "$T"' EXIT
changed=(); added=()
while IFS= read -r p; do
  rel="${p#server/}"
  case "$KEEP_APART" in *" $rel "*) continue;; esac
  git -C "$REPO" show "origin/main:$p" > "$T/x" 2>/dev/null || continue
  if [ ! -f "$SRC/$rel" ]; then added+=("$rel"); changed+=("$rel"); mkdir -p "$T/new/$(dirname "$rel")"; cp "$T/x" "$T/new/$rel"; continue; fi
  cmp -s "$T/x" "$SRC/$rel" || { changed+=("$rel"); mkdir -p "$T/new/$(dirname "$rel")"; cp "$T/x" "$T/new/$rel"; }
done < <(git -C "$REPO" ls-tree -r --name-only origin/main server | grep -E '^server/([^/]+|accounts/[^/]+|config/[^/]+|lib/[^/]+|mail/[^/]+|routes/[^/]+)\.ts$' | grep -v '\.test\.ts$')
if [ "${#changed[@]}" -eq 0 ]; then echo "== BRAIN SYNC: already same, nothing to do"; exit 0; fi
echo "== BRAIN SYNC: ${#changed[@]} file(s) to bring to the repo (${#added[@]} new): ${changed[*]}" | cut -c1-600
NM=""; d="$SRC"; for _ in 1 2 3; do [ -d "$d/node_modules" ] && { NM="$d/node_modules"; break; }; d="$(dirname "$d")"; done
[ -n "$NM" ] || { echo "   !! BRAIN SYNC FAIL: the old server's node_modules not found, nothing changed"; exit 1; }
mkdir -p "$T/pf/app/src"; (cd "$SRC" && tar cf - --exclude=node_modules .) | (cd "$T/pf/app/src" && tar xf -); ln -s "$NM" "$T/pf/app/node_modules"
(cd "$T/new" && tar cf - .) | (cd "$T/pf/app/src" && tar xf -)
"$BUN" build "$T/pf/app/src/index.ts" --target=bun ${BRAIN_BUILD_FLAGS:-} --outfile "$T/pf/out.js" >"$T/b.log" 2>&1 || { tail -12 "$T/b.log" | sed 's/^/   /'; echo "   !! BRAIN SYNC FAIL: the repo files do not build on the old server, nothing changed"; exit 1; }
mkdir -p "$B"
for rel in "${changed[@]}"; do [ -f "$SRC/$rel" ] && { mkdir -p "$B/$(dirname "$rel")"; cp -p "$SRC/$rel" "$B/$rel"; }; done
printf '%s\n' "${added[@]}" > "$B/.added"
(cd "$T/new" && tar cf - .) | (cd "$SRC" && tar xf -)
restore() {
  (cd "$B" && find . -type f ! -name .added -print0 | while IFS= read -r -d '' f; do cp -p "$f" "$SRC/${f#./}"; done)
  while IFS= read -r a; do [ -n "$a" ] && rm -f "$SRC/$a"; done < "$B/.added"
  eval "$RESTART"; sleep "${BRAIN_WAIT:-7}"
}
eval "$RESTART"; sleep "${BRAIN_WAIT:-7}"
code() { curl -s -o /dev/null -m 10 -w '%{http_code}' -X "$1" -H 'content-type: application/json' ${3:+-d "$3"} "$URL$2"; }
H="$(code GET /health)"
TWO="$(printf '%s' m f a)"
P1="$(code POST /api/workspace/invitations '{}')"; P2="$(code POST /api/mail/send '{}')"; P3="$(code GET /api/org/export)"
P4="$(code GET /api/settings/list)"; P5="$(code GET "/api/auth/$TWO")"
P8="$(code GET /api/mail/threads)"; P9="$(code POST /api/auth/login '{}')"; P10="$(code GET /api/founder/release/overview)"
P6="$(code GET /api/admin/health)"; P7="$(code POST /api/billing/change-plan '{}')"
echo "   PROOF brain: health $H (200) · old invite door $P1 (410) · old mail sender $P2 (410) · old org export $P3 (410) · old settings $P4 (410) · two-step door $P5 (410) · old system health $P6 (410) · old billing $P7 (410) · old mail list $P8 (410) · old sign-in $P9 (410) · founder gate still answers $P10 (401 or 403)"
if [ "$H" != 200 ] || [ "$P1" != 410 ] || [ "$P2" != 410 ] || [ "$P3" != 410 ] || [ "$P4" != 410 ] || [ "$P5" != 410 ] || [ "$P6" != 410 ] || [ "$P7" != 410 ] || [ "$P8" != 410 ] || [ "$P9" != 410 ] || { [ "$P10" != 401 ] && [ "$P10" != 403 ]; }; then
  restore
  echo "   !! BRAIN SYNC FAIL: a check failed, every old file is back (health now $(code GET /health)); backup $B"
  exit 1
fi
echo "== BRAIN SYNC: DONE, ${#changed[@]} file(s) now equal to the repo; backup $B"
