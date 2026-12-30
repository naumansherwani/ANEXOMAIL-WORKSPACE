#!/usr/bin/env bash
# SQL STUCK LOOK AND END (30 Dec 2026, after E290 stopped with "lock timeout ... pg_type_typname_nsp_index"
# and the next run said "an earlier SQL run is still going").
# Cause: a run of an E-file that a web screen gave up on can stay open in the database (active or
# "idle in transaction"). It holds the new table names it has not committed, so every later run waits on it.
#   MODE=look (default): READ ONLY. Lists the sessions that run an E-file, wait on a lock, or sit idle in a transaction.
#   MODE=end: ends ONLY sessions older than 2 minutes that run an E-file install (header "-- E2nn ") or sit idle in a
#             transaction while holding the exclusive lock of a table they were making (a lost editor tab), or that
#             hold such a lock for more than 10 minutes under the same login (no install takes that long).
#             Ending such a session rolls its whole run back (one statement, nothing half done). Nothing else is touched.
# Usage (his form): git -C /opt/anexomail-web fetch -q origin main && bash <(git -C /opt/anexomail-web show origin/main:docs/cursor-work/server/sql-stuck.sh)
#                   git -C /opt/anexomail-web fetch -q origin main && MODE=end bash <(git -C /opt/anexomail-web show origin/main:docs/cursor-work/server/sql-stuck.sh)
set -uo pipefail
ENV_FILE="${ENV_FILE:-/etc/anexomail/sync.env}"
MODE="${MODE:-look}"
if [ -z "${WORKING_URL:-}" ]; then
  [ -r "$ENV_FILE" ] || { echo "FAIL: $ENV_FILE nahi mila"; exit 2; }
  . "$ENV_FILE" 2>/dev/null
fi
[ -n "${WORKING_URL:-}" ] || { echo "FAIL: WORKING_URL khali hai"; exit 2; }
command -v psql >/dev/null || { echo "FAIL: psql nahi mila"; exit 2; }
P(){ psql "$WORKING_URL" -X -At -F ' | ' -v ON_ERROR_STOP=1 -c "$1" 2>&1; }
SEL="from pg_stat_activity a where a.datname = current_database() and a.pid <> pg_backend_pid()"
ISE="a.query like '%-- E' || '2__ %'"
# a session that holds the exclusive lock of a table it is making (its text may not show the E-file)
AXL="exists (select 1 from pg_locks l where l.pid = a.pid and l.granted and l.locktype = 'relation' and l.mode = 'AccessExclusiveLock')"
look(){
  echo "== sessions (pid | user | app | state | waits on | seconds | blocked by | what)"
  P "select a.pid, coalesce(a.usename,''), left(coalesce(a.application_name,''),30), a.state, coalesce(a.wait_event_type,'')||':'||coalesce(a.wait_event,''), extract(epoch from now()-coalesce(a.xact_start,a.query_start))::int, coalesce(array_to_string(pg_blocking_pids(a.pid),','),''), case when ($ISE) then 'E-file install: '||coalesce(substring(a.query from '-- (E2[0-9][0-9]) INSTALL RUN'), substring(a.query from '-- (E2[0-9][0-9])'),'?') when ($AXL) then 'holds a table lock (unfinished change)' else '(other)' end $SEL and (($ISE) or ($AXL) or now()-coalesce(a.xact_start,a.query_start) > interval '60 seconds' and a.state <> 'idle' or a.state like 'idle in transaction%' or a.wait_event_type = 'Lock' or cardinality(pg_blocking_pids(a.pid)) > 0) order by 6 desc" | sed 's/^/   /'
  n="$(P "select count(*) $SEL and ($ISE)")"
  echo "== E-file install sessions open now: ${n:-?}"
}
look
if [ "$MODE" = end ]; then
  echo "== MODE=end: only E-file install sessions older than 2 minutes are ended"
  P "select a.pid, pg_terminate_backend(a.pid) $SEL and ((($ISE) and a.state <> 'idle' or ($AXL) and a.state like 'idle in transaction%') and now()-coalesce(a.xact_start,a.query_start) > interval '2 minutes'
       or ($AXL) and a.usename = current_user and now()-coalesce(a.xact_start,a.query_start) > interval '10 minutes')" | sed 's/^/   ended: /'
  sleep 2
  look
  echo "== Ab SQL line dobara chalayen."
else
  echo "== READ ONLY. Kuch nahi badla."
fi
