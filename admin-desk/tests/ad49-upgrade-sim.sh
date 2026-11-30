#!/usr/bin/env bash
# AD49 UPGRADE SIM: a server that already ran the FIRST AD49 (commit c6c326b1) must upgrade to the current AD49 without error. Fresh scratch DB: old AD49, then current AD49.
set -e
cd "$(git rev-parse --show-toplevel)"; D=docs/claude/anexomail-command-center/admin-desk
cp $D/sql/AD49.sql /tmp/AD49-new.$$; cp $D/sql/checks/AD49-check.sql /tmp/AD49-chk.$$
trap 'cp /tmp/AD49-new.$$ $D/sql/AD49.sql; cp /tmp/AD49-chk.$$ $D/sql/checks/AD49-check.sql; rm -f /tmp/AD49-new.$$ /tmp/AD49-chk.$$' EXIT
git show c6c326b1:$D/sql/AD49.sql > $D/sql/AD49.sql; git show c6c326b1:$D/sql/checks/AD49-check.sql > $D/sql/checks/AD49-check.sql
su postgres -c "psql -X -q -c 'DROP DATABASE IF EXISTS ad35t WITH (FORCE)' -c 'CREATE DATABASE ad35t'"
bash $D/tests/sim-auto.sh 2>&1 | grep -q "AD49: run and CHECK OK" || { echo "AD49 UPGRADE SIM: old version did not install"; exit 1; }
cp /tmp/AD49-new.$$ $D/sql/AD49.sql; cp /tmp/AD49-chk.$$ $D/sql/checks/AD49-check.sql
bash $D/tests/sim-auto.sh 2>&1 | grep -q "AD49: run and CHECK OK" || { echo "AD49 UPGRADE SIM: FAILED"; exit 1; }
echo "AD49 UPGRADE SIM: ALL OK (old version, then current version, CHECK OK)"
