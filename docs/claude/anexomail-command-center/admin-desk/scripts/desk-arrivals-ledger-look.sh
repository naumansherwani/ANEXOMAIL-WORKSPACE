#!/usr/bin/env bash
# ANEXOMAIL RESOLUTION HUB: READ-ONLY look at the Desk ledger around the 2 refused arrivals (his 9 Dec 2026 16:27 word: find out from the ROOT who sent them).
# Changes NOTHING (every statement runs with default_transaction_read_only=on), prints no secret. Question: what else happened in the Hub in the same minutes (installs, selftests, a person's action), and does the ledger chain still verify?
set +e
ENVF="${ENVF:-/etc/anexomail-desk/db.env}"
[ -r "$ENVF" ] || { echo "FAIL: $ENVF missing"; exit 2; }
. "$ENVF"; [ -n "${DESK_DB_URL:-}" ] || { echo "FAIL: DESK_DB_URL empty"; exit 2; }
export PGOPTIONS="-c default_transaction_read_only=on"
Q(){ env -u PGHOST -u PGPORT -u PGUSER -u PGDATABASE -u PGSERVICE psql "$DESK_DB_URL" -X -At -F ' | ' -c "$1" 2>&1 | head -${2:-60}; }
echo "== 1. the minute of the first and the last arrival line (UTC and Pakistan time)"
Q "select min(at)::timestamp(0)||' UTC = '||(min(at) at time zone 'Asia/Karachi')::timestamp(0)||' PKT, last '||max(at)::timestamp(0)||' UTC' from desk.fadm_bridge_arrival"
echo "== 2. every ledger line within 10 minutes before and 10 minutes after the first arrival (seq | time UTC | kind | actor | closed detail)"
Q "select l.seq, l.ts::timestamp(0), l.kind, coalesce(left(l.actor::text,8),'-'), left(l.detail::text,90) from desk.fadm_ledger l, (select min(at) a from desk.fadm_bridge_arrival) f where f.a is not null and l.ts between f.a - interval '10 minutes' and f.a + interval '10 minutes' order by l.seq" 60
echo "== 3. all bridge ledger words ever (kind | lines | first | last)"
Q "select kind, count(*), min(ts)::timestamp(0), max(ts)::timestamp(0) from desk.fadm_ledger where kind like 'bridge.%' group by 1 order by 1" 30
echo "== 4. the ledger chain check run NOW (true = every line chains to the one before)"
Q "select desk.fadm_ledger_verify()"
echo "== 5. the arrival chain check run NOW"
Q "select desk.fadm_bridge_arrival_verify()" 5
echo "DONE: read only, nothing was changed"
