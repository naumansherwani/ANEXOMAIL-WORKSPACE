#!/usr/bin/env bash
# usage: bash docs/claude/anexomail-command-center/admin-desk/tests/sim-twice.sh AD40 [AD41 ...]
# His 29 Nov 2026 18:50 order (in anger: no fake tests, no cheating): a Desk SQL file is committed ONLY with a RECEIPT that this script wrote from a REAL run:
# fresh scratch PG16, the whole AD line twice (pass 1 every named file "run and CHECK OK", pass 2 "already run, skipped"), then the file run once more with its selftest NOTICE "ALL RULES PASSED".
# The receipt line holds the SHA-256 of the file as it is NOW; any later edit of the SQL makes the receipt stale and the gate refuses the commit (rules-gate "SQL RECEIPT").
set -u
cd "$(dirname "$0")/../../../../.." || exit 2
D=docs/claude/anexomail-command-center/admin-desk
[ $# -ge 1 ] || { echo "usage: sim-twice.sh AD40 [...]"; exit 2; }
pg_ctlcluster 16 main start >/dev/null 2>&1; sleep 2
su postgres -c "psql -X -q -c 'DROP DATABASE IF EXISTS ad35t WITH (FORCE)' -c 'CREATE DATABASE ad35t'" >/dev/null 2>&1 || { echo "FAIL: scratch PG16 is not available"; exit 2; }
P1=$(bash $D/tests/sim-auto.sh 2>&1); P2=$(bash $D/tests/sim-auto.sh 2>&1)
R=$D/tests/SIM-RECEIPT.txt; touch $R; bad=0
for n in "$@"; do
  f=$D/sql/$n.sql; [ -f "$f" ] || { echo "FAIL: $f missing"; bad=1; continue; }
  if head -5 "$f" | grep -q 'TARGET-DB: AWAM'; then   # awam-database file: real install order AD25 then this file, twice, on a scratch awam-like database (tests/sim-awam.sh)
    AW=$(bash $D/tests/sim-awam.sh "$n" 2>&1); echo "$AW" | grep -q "^$n: awam pass1 OK" && echo "$AW" | grep -q "^$n: awam pass2 OK" || { echo "FAIL $n (awam harness): $(echo "$AW" | grep FAIL | head -2)"; bad=1; continue; }
    sha=$(sha256sum "$f" | cut -d' ' -f1); grep -v "^$n " $R > $R.tmp; mv $R.tmp $R
    echo "$n $sha pass1=run+check pass2=skipped selftest=passed awam-harness(AD25 first, twice) $(date -u +%Y-%m-%dT%H:%MZ)" >> $R
    echo "RECEIPT $n: awam harness pass 1 and pass 2 OK, selftest ALL RULES PASSED, sha ${sha:0:12}"; continue
  fi
  echo "$P1" | grep -q "^$n: run and CHECK OK" || { echo "FAIL $n pass 1: $(echo "$P1" | grep "^$n:" | head -1)"; bad=1; continue; }
  echo "$P2" | grep -q "^$n: already run, skipped" || { echo "FAIL $n pass 2: $(echo "$P2" | grep "^$n:" | head -1)"; bad=1; continue; }
  S=$(su postgres -c "psql -X -q -d ad35t -v ON_ERROR_STOP=1 -f $PWD/$f" 2>&1 | grep -c "ALL RULES PASSED")
  [ "$S" -ge 1 ] || { echo "FAIL $n: selftest did not print ALL RULES PASSED"; bad=1; continue; }
  sha=$(sha256sum "$f" | cut -d' ' -f1); grep -v "^$n " $R > $R.tmp; mv $R.tmp $R
  echo "$n $sha pass1=run+check pass2=skipped selftest=passed $(date -u +%Y-%m-%dT%H:%MZ)" >> $R
  echo "RECEIPT $n: pass 1 run and CHECK OK, pass 2 skipped, selftest ALL RULES PASSED, sha ${sha:0:12}"
done
exit $bad
