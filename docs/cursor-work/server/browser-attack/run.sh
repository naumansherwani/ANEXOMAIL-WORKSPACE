#!/usr/bin/env bash
# AW-BROWSER-WALL ATTACK RUN, SANDBOX ONLY, never his server: a signed-in browser tries every function, table and number of the database before and after SQL E300; then the engine must still have every door its code calls.
# Usage: run.sh <scratch database with E299>
set -u
BASE="$1"; HERE="$(cd "$(dirname "$0")" && pwd)"; cd "$HERE/../../../.."; DB=browseratk_$$; P="runuser -u postgres --"
$P createdb -T "$BASE" $DB || exit 2; trap '$P dropdb --if-exists --force $DB 2>/dev/null' EXIT
python3 "$HERE/hack.py" $DB "$BASE" | tee /var/tmp/browseratk.log; RC=${PIPESTATUS[0]}
[ "$RC" = 0 ] && { echo "run_utc $(date -u +%Y-%m-%dT%H:%M:%SZ)"; grep '^ATTACKS' /var/tmp/browseratk.log; sha256sum docs/cursor-work/sql/E300_browser_wall.sql docs/cursor-work/server/browser-attack/hack.py; } > docs/claude/state/BROWSER-ATTACK-RECEIPT.txt
exit "$RC"
