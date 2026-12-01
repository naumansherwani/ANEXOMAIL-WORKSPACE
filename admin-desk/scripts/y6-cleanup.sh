#!/usr/bin/env bash
# ANEXOMAIL ADMIN DESK: retire the Y6 TEST package timing_check (his 1 Dec 2026 20:31 paste: his SQL install stopped at AD06d CHECK FALSE because this test package made the package list hold a 7th key).
# One data statement, same as the AI-package retire in AD06d: sets retired_at on the row timing_check, deletes nothing, never touches a real plan. Uses the Desk's own /etc/anexomail-desk/db.env (root-only). Only schema desk.
set -uo pipefail
ENVF="${ENVF:-/etc/anexomail-desk/db.env}"
[ -r "$ENVF" ] || { echo "FAIL: $ENVF is missing"; exit 2; }
. "$ENVF"; [ -n "${DESK_DB_URL:-}" ] || { echo "FAIL: DESK_DB_URL is empty"; exit 2; }
command -v psql >/dev/null || { echo "FAIL: psql not found"; exit 2; }
Q() { env -u PGHOST -u PGPORT -u PGUSER -u PGDATABASE -u PGSERVICE psql "$DESK_DB_URL" -X -q -t -A -P pager=off -v ON_ERROR_STOP=1 "$@"; }
N="$(Q -c "update desk.fadm_pkg set retired_at = now(), retired_reason = 'Y6 timing test package made by Claude on 1 Dec 2026 (test, not a plan)' where pkg_id = 'timing_check' and retired_at is null returning 1" 2>&1)"
case "$N" in 1|"") ;; *) echo "FAIL: $N"; exit 1;; esac
L="$(Q -c "select string_agg(pkg_id, ',' order by pkg_id) from desk.fadm_pkg_list()" 2>&1)"
case "$L" in *timing_check*) echo "FAIL: timing_check is still in the package list: $L"; exit 1;; esac
echo "OK: timing_check retired ($([ "$N" = 1 ] && echo now || echo already)); package list now: $L"
