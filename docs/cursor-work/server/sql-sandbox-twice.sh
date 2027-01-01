#!/usr/bin/env bash
# SQL SANDBOX TWICE (his 28 Dec 2026 12:11 word, after E289 stopped on his Supabase editor at the selftest:
#   "SQL FAILED HAI KABHI SUNA HAI TUMHAY YEH QANOON FOLLOW NAHI KIYA HAI GATES KO DO YEH QANOON KAM SE KAM TUM 2BAR SQL RUN KERO GAY SANDBOX MAIN SAMJHAY")
# Runs ONE E-file in Claude's sandbox the three ways his database can meet it, on every template database given:
#   1) the server way (psql, as sql-run.sh), twice: the second run proves the file is idempotent
#   2) the Supabase editor way: one transaction that started 11 seconds earlier, so now() is old (the 28 Dec fault: a ten second brake
#      compared clock_timestamp() with a line stamped now(), and the editor run failed while psql passed)
#   3) the CHECK file: every row must be OK (INFO rows are allowed)
# Only when every run on every template passes, one receipt line is written with the SHA-256 of the file as it is now:
#   docs/claude/state/E-SQL-SANDBOX-RECEIPT.txt   E289 <sha256> server=2x editor=1x check=OK templates=<list> at=<utc>
# The gate (rules-gate.py SQL SANDBOX TWICE) refuses a changed E-file (E289 and later) without a receipt for its exact bytes.
# Usage: bash docs/cursor-work/server/sql-sandbox-twice.sh E289 [template ...]   (default templates: e288base e287lov)
set -u
N="${1:?E-file name, e.g. E289}"; shift || true
TPLS="${*:-e288base e287lov}"
REPO="$(cd "$(dirname "$0")/../../.." && pwd)"
F="$(ls "$REPO"/docs/cursor-work/sql/"$N"_*.sql 2>/dev/null | head -1)"
C="$REPO/docs/cursor-work/sql/CHECK_$N.sql"
[ -f "$F" ] || { echo "FAIL: $N not found"; exit 2; }
W=/var/tmp/sqlsbx; mkdir -p "$W"; chmod 755 "$W"; cp "$F" "$W/f.sql"; [ -f "$C" ] && cp "$C" "$W/c.sql"; cp "$REPO/docs/cursor-work/server/sql-sandbox-load.sql" "$W/l.sql"
# his 31 Dec 2026 19:45 screen: the database editor itself adds "alter table X enable row level security" at the END of a file for every table that shows none in plain sight; the same lines are added here
python3 "$REPO/docs/cursor-work/server/sql-editor-adds.py" "$F" > "$W/added.sql"; sed 's/$/\r/' "$F" > "$W/w.sql"; chmod 644 "$W"/*
SHA="$(sha256sum "$F" | cut -d' ' -f1)"
pg(){ su postgres -c "psql -X -q -v ON_ERROR_STOP=1 -d $1 $2" 2>&1; }
ok=1
for T in $TPLS; do
  su postgres -c "psql -X -At -c \"select 1 from pg_database where datname='$T'\"" | grep -q 1 || { echo "FAIL: template $T missing"; ok=0; continue; }
  D="sbx_${N,,}_$T"
  su postgres -c "dropdb --if-exists $D >/dev/null 2>&1; createdb -T $T $D" || { ok=0; continue; }
  # his server ends a statement that runs too long (29 Dec 2026, E290: "canceling statement due to statement timeout"); the sandbox has the same kind of limit
  su postgres -c "psql -X -q -d $D -c \"alter database $D set statement_timeout='20s'\" -c \"alter database $D set anexo.sql_force='on'\"" >/dev/null
  pg "$D" "-f $W/l.sql" >/dev/null || { echo "FAIL: $T live-sized data"; ok=0; }   # his 31 Dec 09:22 timeout: a guard whose work grows with the data is only seen on full tables
  # 1 Jan 2027 06:14 (his word "GATES KE SAATH DHOKHA NAHI KERO IS KA HARDEST HAAL NIKALO"): his database gives every new function to the browser roles by itself. The sandbox does the same now,
  # and after the runs the database is ASKED which new door is open to a browser. What is written in the file does not count here, only what the database really does.
  su postgres -c "psql -X -q -d $D -c 'alter default privileges in schema public grant execute on functions to anon, authenticated, service_role' -c 'alter default privileges in schema public grant all on tables to anon, authenticated, service_role' -c 'create schema sbx; create table sbx.was as select oid from pg_proc; create table sbx.wast as select oid from pg_class'" >/dev/null 2>&1 || { echo "FAIL: $T the rights of his database could not be copied"; ok=0; }
  for run in 1 2; do
    out="$(pg "$D" "-f $W/f.sql")"; rc=$?
    if [ $rc -ne 0 ] || echo "$out" | grep -q 'ERROR:'; then echo "FAIL: $T server run $run"; echo "$out" | grep -E 'ERROR|at RAISE' | head -3; ok=0; else echo "OK  : $T server run $run"; fi
  done
  # 1 Jan 2027 05:39: E297 was on his server and the database editor then refused it; the editor in his browser keeps other line ends. From now on that run is made here too.
  out="$(pg "$D" "-f $W/w.sql")"; rc=$?
  if [ $rc -ne 0 ] || echo "$out" | grep -q 'ERROR:'; then echo "FAIL: $T editor line ends over the installed file"; echo "$out" | grep -E 'ERROR|at RAISE' | head -3; ok=0; else echo "OK  : $T editor line ends over the installed file"; fi
  op="$(su postgres -c "psql -X -At -d $D" 2>&1 <<'SQL'
select p.oid::regprocedure::text from pg_proc p join pg_namespace n on n.oid = p.pronamespace and n.nspname = 'public' where p.oid not in (select oid from sbx.was) and (has_function_privilege('anon', p.oid, 'execute') or has_function_privilege('authenticated', p.oid, 'execute'))
union all select 'table ' || c.relname from pg_class c join pg_namespace n on n.oid = c.relnamespace and n.nspname = 'public' where c.relkind in ('r', 'v', 'm', 'p') and c.oid not in (select oid from sbx.wast) and (has_table_privilege('anon', c.oid, 'select, insert, update, delete') or has_table_privilege('authenticated', c.oid, 'select, insert, update, delete'));
SQL
)"
  if [ -n "$op" ] && [ "${BROWSER_MAY:-}" != "yes" ]; then echo "FAIL: $T a browser may use what this file made: $(echo "$op" | head -4 | tr '\n' ' ')"; ok=0; else echo "OK  : $T the database was asked: no new door or table is open to a browser"; fi
  E="sbx_${N,,}_${T}_ed"
  su postgres -c "dropdb --if-exists $E >/dev/null 2>&1; createdb -T $T $E"
  su postgres -c "psql -X -q -d $E -c \"alter database $E set statement_timeout='20s'\" -c \"alter database $E set anexo.sql_force='on'\"" >/dev/null
  pg "$E" "-f $W/l.sql" >/dev/null || { echo "FAIL: $T live-sized data"; ok=0; }   # his 31 Dec 09:22 timeout: a guard whose work grows with the data is only seen on full tables
  out="$(su postgres -c "psql -X -q -v ON_ERROR_STOP=1 -d $E" 2>&1 <<SQL
begin; select pg_sleep(11);
\i $W/f.sql
\i $W/added.sql
commit;
SQL
)"; rc=$?
  if [ $rc -ne 0 ] || echo "$out" | grep -q 'ERROR:'; then echo "FAIL: $T editor way"; echo "$out" | grep -E 'ERROR|at RAISE' | head -3; ok=0; else echo "OK  : $T editor way (one transaction, 11 s old)"; fi
  if [ -f "$W/c.sql" ]; then
    ck="$(su postgres -c "psql -X -At -d $D -f $W/c.sql" 2>&1)"
    if echo "$ck" | grep -Eq 'ERROR|\| ?(f|FAIL|\*\*FAIL\*\*)$'; then echo "FAIL: $T CHECK"; echo "$ck" | grep -E 'ERROR|\| ?(f|FAIL)$' | head -3; ok=0
    else echo "OK  : $T CHECK $(echo "$ck" | grep -Ec '\| ?(t|OK)$') rows OK"; fi
  fi
  su postgres -c "dropdb --if-exists $D; dropdb --if-exists $E" >/dev/null 2>&1
done
if [ $ok = 1 ]; then
  R="$REPO/docs/claude/state/E-SQL-SANDBOX-RECEIPT.txt"
  grep -v "^$N " "$R" 2>/dev/null > "$R.tmp" || true
  echo "$N $SHA server=2x editor=1x check=OK templates=$(echo $TPLS | tr ' ' ',') at=$(date -u +%FT%TZ)" >> "$R.tmp"; mv "$R.tmp" "$R"
  echo "RECEIPT: $N $SHA"
else
  echo "NO RECEIPT: fix the file and run again"; exit 1
fi
