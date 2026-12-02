#!/usr/bin/env bash
# BL-29CC1-D4 (SIDE: ADMIN DESK) D4-14 LIVE PROOF, READ-ONLY: prints the facts of the live wire in the order the proof needs them: window state, TEST- cases, the newest escalate crossing, the newest bridge intake case, ledger words.
# It only SELECTs; it never opens a window, never registers a key (that is the owner with a touch). Run it after each step of the proof: 1 window opened, 2 ONE TEST- escalation sent, 3 case with SLA in the Desk Cases, 4 window closed, 5 second call refused with the word off.
set -uo pipefail
ENVF="${ENVF:-/etc/anexomail-desk/db.env}"
[ -r "$ENVF" ] || { echo "FAIL: $ENVF missing"; exit 2; }
. "$ENVF"; [ -n "${DESK_DB_URL:-}" ] || { echo "FAIL: DESK_DB_URL empty"; exit 2; }
env -u PGHOST -u PGPORT -u PGUSER -u PGDATABASE -u PGSERVICE psql "$DESK_DB_URL" -X -q -t -A -P pager=off <<'SQL' 2>&1 | cut -c1-200
SELECT 'window open now: ' || desk.fadm_bridge_on();
SELECT 'newest policy row: enabled=' || enabled || ' lease_until=' || coalesce(lease_until::text, 'none') FROM desk.fadm_bridge_policy ORDER BY id DESC LIMIT 1;
SELECT 'live keys: ' || count(*) FROM desk.fadm_bridge_key WHERE retired_at IS NULL;
SELECT 'crossings last hour: ' || count(*) FROM desk.fadm_bridge_crossing WHERE at > clock_timestamp() - interval '1 hour';
SELECT 'newest bridge case: ' || i.case_no || ' priority=' || i.priority || ' duplicate=' || i.duplicate || ' test=' || (t.case_no IS NOT NULL) FROM desk.fadm_bridge_intake i LEFT JOIN desk.fadm_bridge_test_case t ON t.case_no = i.case_no ORDER BY i.id DESC LIMIT 1;
SELECT 'ledger words last hour: ' || kind || ' x' || count(*) FROM desk.fadm_ledger WHERE kind LIKE 'bridge.%' AND ts > clock_timestamp() - interval '1 hour' GROUP BY kind ORDER BY kind;
SELECT 'chain intact: ' || desk.fadm_bridge_verify();
SQL
