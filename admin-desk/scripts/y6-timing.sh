#!/usr/bin/env bash
# ANEXOMAIL ADMIN DESK PLAN-RELEASE TIMING CHECK (his 1 Dec 2026 18:29 word: "yeh test account pe kero"). Publishes ONE release of a clearly labelled TEST package
# through the Desk's own SQL function desk.fadm_pkg_publish (right-checked, hash-chained, audited), not touching any real plan or any customer. Prints the server clock in
# milliseconds just before the commit so Claude can measure, in a live Chrome tab, how long the open screen takes to show it (target: under 1 second).
# Counts down 25 seconds first so Claude can start watching. The release is append-only (it stays in the ledger by design); it is a TEST package, not a plan customers hold.
# Uses the Desk's own /etc/anexomail-desk/db.env (root-only). Only schema desk.
set -uo pipefail
ENVF="${ENVF:-/etc/anexomail-desk/db.env}"
[ -r "$ENVF" ] || { echo "FAIL: $ENVF is missing"; exit 2; }
. "$ENVF"; [ -n "${DESK_DB_URL:-}" ] || { echo "FAIL: DESK_DB_URL is empty"; exit 2; }
command -v psql >/dev/null || { echo "FAIL: psql not found"; exit 2; }
Q() { env -u PGHOST -u PGPORT -u PGUSER -u PGDATABASE -u PGSERVICE psql "$DESK_DB_URL" -X -q -t -A -P pager=off -v ON_ERROR_STOP=1 "$@"; }
ACTOR="$(Q -c "select id from desk.fadm_owner where role='owner' and active order by created_at limit 1" 2>&1)"
case "$ACTOR" in ????????-????-????-????-????????????) ;; *) echo "FAIL: no active Desk owner found: $ACTOR"; exit 1;; esac
echo "READY: tell Claude now. Publishing a TEST release in ${WAIT:-25} seconds."
sleep "${WAIT:-25}"
T0="$(date +%s%3N)"
V="$(Q -c "select desk.fadm_pkg_publish('$ACTOR'::uuid, 'timing_check', 'Timing check (test, not a plan)', current_date, '[]'::jsonb, '{}'::jsonb, 0, 0, 'none')" 2>&1)"
T1="$(date +%s%3N)"
case "$V" in ''|*[!0-9]*) echo "FAIL: publish refused: $V"; exit 1;; esac
echo "OK: TEST package timing_check version $V published. Server clock before commit $T0 ms, after $T1 ms (commit took $((T1-T0)) ms). Tell Claude: published."
