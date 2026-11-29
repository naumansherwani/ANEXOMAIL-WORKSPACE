#!/usr/bin/env bash
# ANEXOMAIL ADMIN DESK SQL PROOF, READ-ONLY (his 30 Nov 2026 00:0x PKT: the SQL install paste cut the newest file off with tail -25, so nothing proved it). Prints ONE line for the NEWEST Desk AD file on origin/main:
# "PROOF desk SQL (AD42): CHECK 12 of 12 true" or "FAIL ...". Runs only the CHECK (SELECTs), changes nothing. Called last by desk-sql-install.sh so it is always inside the last 25 lines.
set -uo pipefail
REPO="${REPO:-/opt/anexomail-web}"; ENVF="${ENVF:-/etc/anexomail-desk/db.env}"
[ -r "$ENVF" ] || { echo "FAIL: $ENVF missing"; exit 2; }
. "$ENVF"; [ -n "${DESK_DB_URL:-}" ] || { echo "FAIL: DESK_DB_URL empty"; exit 2; }
N=""; for x in $(git -C "$REPO" ls-tree --name-only origin/main admin-desk/sql/ | sed -n 's#.*/\(AD[0-9][0-9]*[a-z]*\)\.sql$#\1#p' | sort -V); do git -C "$REPO" show "origin/main:admin-desk/sql/$x.sql" | head -5 | grep -q '^-- TARGET-DB: AWAM' || N="$x"; done
[ -n "$N" ] || { echo "FAIL: no Desk SQL file found"; exit 2; }
T="$(mktemp)"; trap 'rm -f "$T"' EXIT
git -C "$REPO" show "origin/main:admin-desk/sql/checks/$N-check.sql" >"$T" 2>/dev/null || { echo "FAIL: $N has no CHECK file"; exit 2; }
OUT="$(env -u PGHOST -u PGPORT -u PGUSER -u PGDATABASE -u PGSERVICE psql "$DESK_DB_URL" -X -q -t -A -P pager=off -f "$T" 2>&1)"
TOT="$(echo "$OUT" | grep -cE '\|(t|f)$')"; OK="$(echo "$OUT" | grep -cE '\|t$')"
if echo "$OUT" | grep -qE 'ERROR' || [ "$TOT" -eq 0 ] || [ "$OK" -ne "$TOT" ]; then echo "FAIL: PROOF desk SQL ($N): CHECK $OK of $TOT true"; echo "$OUT" | grep -E '\|f$|ERROR' | head -5 | cut -c1-160; exit 1; fi
echo "PROOF desk SQL ($N): CHECK $OK of $TOT true"
