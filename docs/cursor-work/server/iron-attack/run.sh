#!/usr/bin/env bash
# AW-IRON-DOORS ATTACK RUN, SANDBOX ONLY, never his server. Usage: run.sh <scratch database with E300>. The real SQL E301 and E302 on a throw-away copy.
set -u
BASE="$1"; cd "$(git rev-parse --show-toplevel)" || exit 2; D="$(mktemp -d /var/tmp/iron.XXXX)"; DB=ironatk_$$; P="runuser -u postgres --"; chmod 755 "$D"
cp docs/cursor-work/sql/E301_test_account_way.sql docs/cursor-work/sql/E302_iron_doors.sql "$D"; chmod 644 "$D"/*.sql
$P createdb -T "$BASE" $DB || exit 2; trap '$P dropdb --if-exists --force $DB 2>/dev/null; $P psql -Xqc "drop role if exists iron_probe" 2>/dev/null; rm -rf "$D"' EXIT
Q(){ $P psql -XAtq -v ON_ERROR_STOP=1 -d $DB "$@" 2>&1; }
n=0; bad=0; say(){ n=$((n+1)); if [ "$1" = 1 ]; then echo "ok   | $2"; else bad=$((bad+1)); echo "FAIL | $2 | $(echo "$3" | head -c 300)"; fi; }
no(){ local r; r="$(Q -c "set role $1" -c "$2")"; case "$r" in *"permission denied"*|*"refused"*) say 1 "$3";; *) say 0 "$3" "$r";; esac; }
seen(){ local r; r="$(Q -c "begin" -c "$1" -c "select 'SEEN' from public.iron_look302() w where w like '$2' limit 1" -c rollback)"; case "$r" in *SEEN*) say 1 "the watch sees: $3";; *) say 0 "the watch sees: $3" "$r";; esac; }
# before E302 the soft places are really there, so the tests below can fail
r="$(Q -c "set role service_role" -c "create temporary table org_members (x int)" -c "select 'MADE'")"; case "$r" in *MADE*) say 1 "before: the engine could make a false table";; *) say 0 "before: the engine could make a false table" "$r";; esac
[ "$(Q -c "select has_schema_privilege('authenticated','public','usage')")" = t ] && say 1 "before: a browser could enter the schema" || say 0 "before: a browser could enter the schema"
[ "$(Q -c "select count(*)>0 from pg_class where relnamespace='public'::regnamespace and relkind='r' and has_table_privilege('service_role',oid,'truncate')")" = t ] && say 1 "before: the engine could empty a table" || say 0 "before: the engine could empty a table"
Q -f "$D/E301_test_account_way.sql" >/dev/null; r="$(Q -f "$D/E302_iron_doors.sql")"; case "$r" in *"E302 installed"*) say 1 "E302 installs";; *) say 0 "E302 installs" "$r";; esac
[ "$(Q -c "select count(*) from public.iron_look302()")" = 0 ] && say 1 "nothing is soft" || say 0 "nothing is soft" "$(Q -c "select * from public.iron_look302()")"
for w in anon authenticated; do
  no $w "select 1 from public.org_members limit 1" "$w reads a table"; no $w "select public.account_purge('00000000-0000-4000-8000-000000000001', false, false, false)" "$w purges an account"
  no $w "create temporary table t (x int)" "$w makes a false table"; no $w "select public.iron_watch302()" "$w asks the watch"
done
Q -c "grant select on public.org_members to authenticated" >/dev/null; no authenticated "select 1 from public.org_members limit 1" "one wrong grant opens nothing: the floor is closed"
no service_role "create temporary table org_members (x int)" "the engine shows a false table to a function of the owner"
T="$(Q -c "select relname from pg_class where relnamespace='public'::regnamespace and relkind='r' order by 1 limit 1")"; no service_role "truncate public.$T" "the engine empties a table"
for t in org_events mig_chain plan_interop_log org_system_ledger225 iron_seals302; do no service_role "update public.$t set $(Q -c "select attname from pg_attribute where attrelid='public.$t'::regclass and attnum>0 and not attisdropped and attidentity='' order by attnum desc limit 1") = null" "the key of the engine rewrites $t"; no service_role "delete from public.$t" "the key of the engine deletes from $t"; done
no postgres "delete from public.iron_seals302" "even the owner does not delete a seal by hand"; no postgres "truncate public.iron_seals302" "nor empty the seals"
seen "create function public.iron_probe() returns int language sql security definer set search_path=pg_catalog as 'select 1'" "a door changed%iron_probe%(new)" "a new door that no SQL file wrote"
seen "drop function public.test_way_drift301()" "a door changed%test_way_drift301%(gone)" "a door that is gone"
seen "alter function public.test_way_look301() security invoker" "a door changed%test_way_look301%" "a door that lost the rights of its owner"
seen "create role iron_probe login bypassrls" "a login that did not stand%iron_probe%" "a new login with power"
seen "alter event trigger zz_browser_ddl300 disable" "a guard sleeps%" "a guard that was put to sleep"
seen "grant usage on schema public to anon" "a browser may enter%" "the floor opened again"
seen "grant truncate on public.$T to service_role" "the engine may empty%" "a right the engine does not need"
# an SQL file with its line: sealed by itself, no false alarm; the same change without a line: told and not sealed
Q -c "create function public.iron_probe() returns int language sql security definer set search_path=pg_catalog as 'select 1'" -c "revoke all on function public.iron_probe() from public, anon, authenticated, service_role" >/dev/null
r="$(Q -c "set role service_role" -c "select public.iron_watch302()")"; case "$r" in *'"ok": false'*iron_probe*) say 1 "a change without a line is told";; *) say 0 "a change without a line is told" "$r";; esac
r="$(Q -c "set role service_role" -c "select public.iron_watch302()")"; case "$r" in *'"ok": false'*iron_probe*) say 1 "and told again, never sealed by asking";; *) say 0 "and told again" "$r";; esac
Q -c "select public.org_ledger_append225('probe.install','probe','{}')" >/dev/null; r="$(Q -c "set role service_role" -c "select public.iron_watch302()")"; case "$r" in *'"ok": true'*) say 1 "after the line of its file it is sealed";; *) say 0 "after the line of its file it is sealed" "$r";; esac
[ "$(Q -c "select public.iron_verify302()")" = t ] && say 1 "the chain of seals verifies" || say 0 "the chain of seals verifies"
Q -c "alter table public.iron_seals302 disable trigger iron_wall302" -c "update public.iron_seals302 set doors = doors + 1 where seq = 1" -c "alter table public.iron_seals302 enable always trigger iron_wall302" >/dev/null
[ "$(Q -c "select public.iron_verify302()")" = f ] && say 1 "a changed seal is found" || say 0 "a changed seal is found"
echo "ATTACKS run=$n fail=$bad"; { echo "run_utc $(date -u +%FT%TZ)"; echo "ATTACKS run=$n fail=$bad"; sha256sum docs/cursor-work/sql/E302_iron_doors.sql docs/cursor-work/server/iron-attack/run.sh; } > docs/claude/state/IRON-ATTACK-RECEIPT.txt
[ $bad = 0 ]
