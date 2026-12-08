#!/usr/bin/env bash
# usage: bash docs/claude/anexomail-command-center/admin-desk/tests/ad03-live-sim.sh
# His 8 Dec 2026 server paste: AD03 selftest failed on a RUNNING Desk because the real clamav probe is live ("a service with no probe is unknown").
# A selftest must not depend on the live rows. This script makes the scratch database look LIVE (fresh probes on real services, an old probe,
# an open critical service alert) and re-runs AD03.sql: the selftest must still print ALL RULES PASSED and the CHECK must have no false row.
set -u
cd "$(dirname "$0")/../../../../.." || exit 2
D=docs/claude/anexomail-command-center/admin-desk
pg_ctlcluster 16 main start >/dev/null 2>&1; sleep 2
su postgres -c "psql -X -q -c 'DROP DATABASE IF EXISTS ad35t WITH (FORCE)' -c 'CREATE DATABASE ad35t'" >/dev/null 2>&1 || { echo "FAIL: scratch PG16 is not available"; exit 2; }
bash $D/tests/sim-auto.sh >/dev/null 2>&1
su postgres -c "psql -X -q -d ad35t" >/dev/null 2>&1 <<'Q'
SELECT desk.fadm_probe_record('clamav', true, 40);
SELECT desk.fadm_probe_record('db', true, 10);
SELECT desk.fadm_alert_raise('service','critical','service.outage',NULL,'{"service":"dns"}','svc:livedns');
Q
O=$(su postgres -c "psql -X -q -d ad35t -v ON_ERROR_STOP=1 -f $PWD/$D/sql/AD03.sql" 2>&1)
echo "$O" | grep -q "ALL RULES PASSED" || { echo "FAIL ad03-live-sim: selftest on live-like data: $(echo "$O" | grep ERROR | head -1)"; exit 1; }
C=$(su postgres -c "psql -X -q -d ad35t -f $PWD/$D/sql/checks/AD03-check.sql" 2>&1)
echo "$C" | grep -qE '\| f( |$)|ERROR' && { echo "FAIL ad03-live-sim: CHECK has a false row"; exit 1; }
echo "OK ad03-live-sim: AD03 selftest ALL RULES PASSED on live-like data (live probes, open alert), CHECK clean"
