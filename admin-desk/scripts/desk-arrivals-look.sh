#!/usr/bin/env bash
# ANEXOMAIL RESOLUTION HUB: READ-ONLY look at the Executive Command arrivals (his 9 Dec 2026 16:27 word: find out from the ROOT who sent the 2 refused lines; no fake or mock data is accepted).
# Changes NOTHING (every statement runs with default_transaction_read_only=on), prints no secret, no nonce, no hash. Question: what exactly is in the arrival ledger, which keys are registered, was the link open when the lines came?
set +e
ENVF="${ENVF:-/etc/anexomail-desk/db.env}"
[ -r "$ENVF" ] || { echo "FAIL: $ENVF missing"; exit 2; }
. "$ENVF"; [ -n "${DESK_DB_URL:-}" ] || { echo "FAIL: DESK_DB_URL empty"; exit 2; }
export PGOPTIONS="-c default_transaction_read_only=on"
Q(){ env -u PGHOST -u PGPORT -u PGUSER -u PGDATABASE -u PGSERVICE psql "$DESK_DB_URL" -X -At -F ' | ' -c "$1" 2>&1 | head -${2:-40}; }
echo "== 1. every arrival line (id | arrived at | purpose | key | outcome | why | signed at | lag s | company | request | classic ok | quantum-safe ok | counted as test)"
Q "select id, at::timestamp(0), purpose, key_id, outcome, why, sent_at::timestamp(0), round(extract(epoch from at - sent_at)::numeric, 1), coalesce(company,'-'), coalesce(left(request_id,8),'-'), coalesce(ed_ok::text,'unchecked'), coalesce(pq_ok::text,'unchecked'), is_test from desk.fadm_bridge_arrival order by id" 60
echo "== 2. totals by key and outcome (key | outcome | why | lines | first | last)"
Q "select key_id, outcome, why, count(*), min(at)::timestamp(0), max(at)::timestamp(0) from desk.fadm_bridge_arrival group by 1,2,3 order by 1,2,3" 30
echo "== 3. accepted crossings ever (old crossing ledger): count and newest"
Q "select count(*)||' crossings, newest '||coalesce(max(at)::text,'none') from desk.fadm_bridge_crossing"
echo "== 4. registered bridge keys (key | registered | retired or live) - the fingerprint is NOT printed"
Q "select key_id, at::timestamp(0), coalesce(retired_at::text,'live') from desk.fadm_bridge_key order by at" 20
echo "== 5. link switch history (id | enabled | at | lease until)"
Q "select id, enabled, at::timestamp(0), coalesce(lease_until::text,'none') from desk.fadm_bridge_policy order by id" 30
echo "== 6. is the link open right now"
Q "select desk.fadm_bridge_on()"
echo "DONE: read only, nothing was changed"
