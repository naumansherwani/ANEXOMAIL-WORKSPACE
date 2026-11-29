#!/usr/bin/env bash
# usage: bash docs/claude/anexomail-command-center/admin-desk/tests/sim-awam.sh AD41 [...]
# Awam-database files (first lines say TARGET-DB: AWAM) cannot run in sim-auto (Desk database). This harness builds a SCRATCH awam-like database with the two public tables AD25 reads
# (orgs, org_members), then follows the REAL install order of admin-desk/scripts/awam-sql.sh: AD25 (+ its CHECK) then the named file (+ its CHECK), TWICE (AD25 is re-run on every install).
# Prints "ADnn: awam pass1 OK" and "ADnn: awam pass2 OK" only when: no SQL error, selftest prints ALL RULES PASSED, every CHECK row is true. Used by sim-twice.sh for the receipt.
set -u
cd "$(dirname "$0")/../../../../.." || exit 2
D=docs/claude/anexomail-command-center/admin-desk
pg_ctlcluster 16 main start >/dev/null 2>&1; sleep 2
DB=cpawamt
su postgres -c "psql -X -q -c 'DROP DATABASE IF EXISTS $DB WITH (FORCE)' -c 'CREATE DATABASE $DB'" >/dev/null 2>&1 || { echo "FAIL: scratch PG16 is not available"; exit 2; }
run() { su postgres -c "psql -X -q -d $DB -v ON_ERROR_STOP=1 -f $PWD/$1" 2>&1; }
su postgres -c "psql -X -q -d $DB -v ON_ERROR_STOP=1 -c \"CREATE EXTENSION IF NOT EXISTS pgcrypto; CREATE TABLE public.orgs (id uuid PRIMARY KEY DEFAULT gen_random_uuid(), name text NOT NULL); CREATE TABLE public.org_members (org_id uuid NOT NULL, user_id uuid NOT NULL, role text NOT NULL, status text NOT NULL DEFAULT 'active');\"" >/dev/null 2>&1 || { echo "FAIL: stub tables"; exit 2; }
bad=0
step() { # file label expect_selftest
  local out; out=$(run "$1"); echo "$out" | grep -qi "error" && { echo "FAIL $2: $(echo "$out" | grep -i error | head -2)"; return 1; }
  [ "$3" = 1 ] && ! echo "$out" | grep -q "ALL RULES PASSED" && { echo "FAIL $2: selftest did not print ALL RULES PASSED"; return 1; }; return 0; }
chk() { local out; out=$(su postgres -c "psql -X -At -d $DB -v ON_ERROR_STOP=1 -f $PWD/$1" 2>&1); { echo "$out" | grep -qi "error" || echo "$out" | grep -q '|f$'; } && { echo "FAIL check $1: $(echo "$out" | grep -E 'error|\|f$' | head -3)"; return 1; }; return 0; }
for pass in 1 2; do
  step $D/sql/AD25.sql "AD25 pass $pass" 1 && chk $D/sql/checks/AD25-check.sql || { bad=1; break; }
  for n in "$@"; do
    f=$D/sql/$n.sql; [ -f "$f" ] || { echo "FAIL: $f missing"; bad=1; continue; }
    head -5 "$f" | grep -q 'TARGET-DB: AWAM' || { echo "FAIL $n: not an awam-database file"; bad=1; continue; }
    if step "$f" "$n pass $pass" 1 && chk $D/sql/checks/$n-check.sql; then echo "$n: awam pass$pass OK"; else bad=1; fi
  done
done
exit $bad
