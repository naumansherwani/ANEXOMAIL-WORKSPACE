#!/usr/bin/env bash
# SQL MATCH LOOK (his 1 Jan 2027 06:17 word: "PHIR BHI SHAK HAI TOH READ ONLY COMMAND SE CONFIRM KER LO")
# READS ONLY (one read only transaction). Takes every function, table and trigger of one E file out of the live database, makes a SHA-256 of each and compares it
# with the same list made from the file of the repo in the sandbox. It says SAME or names what differs. It prints no secret and no customer data.
#   on his server : bash sql-match-look.sh E298          in the sandbox: MAKE=<database> bash sql-match-look.sh E298
set -uo pipefail
N="${1:-E298}"; case "$N" in E[0-9]*) ;; *) echo "FAIL: give an E number"; exit 2;; esac; D="${N#E}"; case "$D" in *[!0-9]*) echo "FAIL: give an E number"; exit 2;; esac
REPO="${REPO:-/opt/anexomail-web}"; EXP="docs/claude/state/SQL-EXPECTED-$N.txt"
Q="begin transaction read only;
select 'function ' || p.proname || '(' || pg_get_function_identity_arguments(p.oid) || ') ' || encode(sha256(convert_to(replace(p.prosrc, chr(13), '') || '|' || p.prosecdef::text || '|' || p.provolatile::text || '|' || coalesce(array_to_string(p.proconfig, ','), ''), 'UTF8')), 'hex')
  || ' browser=' || (has_function_privilege('anon', p.oid, 'execute') or has_function_privilege('authenticated', p.oid, 'execute')) || ' engine=' || has_function_privilege('service_role', p.oid, 'execute')
  from pg_proc p join pg_namespace n on n.oid = p.pronamespace where n.nspname = 'public' and p.proname ~ '[a-z_]$D\$'
union all select 'table ' || c.relname || ' ' || encode(sha256(convert_to((select string_agg(a.attname || ':' || format_type(a.atttypid, a.atttypmod) || ':' || a.attnotnull, ',' order by a.attname) from pg_attribute a where a.attrelid = c.oid and a.attnum > 0 and not a.attisdropped), 'UTF8')), 'hex')
  || ' rows=' || c.relrowsecurity || ' forced=' || c.relforcerowsecurity || ' browser=' || (has_table_privilege('anon', c.oid, 'select, insert, update, delete') or has_table_privilege('authenticated', c.oid, 'select, insert, update, delete'))
  from pg_class c join pg_namespace n on n.oid = c.relnamespace where n.nspname = 'public' and c.relkind = 'r' and c.relname ~ '[a-z_]$D\$'
union all select 'wall ' || t.tgname || ' on ' || t.tgrelid::regclass || ' awake=' || t.tgenabled::text from pg_trigger t join pg_proc p on p.oid = t.tgfoid where not t.tgisinternal and p.proname ~ '[a-z_]$D\$'
union all select 'guard ' || e.evtname || ' awake=' || e.evtenabled::text from pg_event_trigger e join pg_proc p on p.oid = e.evtfoid where p.proname ~ '[a-z_]$D\$';
commit;"
if [ -n "${MAKE:-}" ]; then printf '%s\n' "$Q" > /var/tmp/match.sql; chmod 644 /var/tmp/match.sql; su postgres -c "psql -X -q -At -v ON_ERROR_STOP=1 -d $MAKE -f /var/tmp/match.sql" | LC_ALL=C sort; exit $?; fi
ENV_FILE="${ENV_FILE:-/etc/anexomail/sync.env}"; [ -r "$ENV_FILE" ] || { echo "FAIL: $ENV_FILE nahi mila"; exit 2; }
. "$ENV_FILE" 2>/dev/null; [ -n "${WORKING_URL:-}" ] || { echo "FAIL: database ka pata nahi mila"; exit 2; }
A="$(mktemp)"; B="$(mktemp)"; trap 'rm -f "$A" "$B"' EXIT
git -C "$REPO" show "origin/main:$EXP" | LC_ALL=C sort > "$A" 2>/dev/null; [ -s "$A" ] || { echo "FAIL: repo ki list nahi mili"; exit 2; }
psql "$WORKING_URL" -X -q -At -v ON_ERROR_STOP=1 -c "$Q" 2>/dev/null | grep -E '^(function|table|wall|guard) ' | LC_ALL=C sort > "$B"; [ -s "$B" ] || { echo "FAIL: database ne jawab nahi diya, ya $N lagi nahi hai"; exit 2; }
echo "== $N: sirf padha, kuch nahi badla"
echo "repo: $(wc -l < "$A") cheezein, aap ka database: $(wc -l < "$B")"
[ "$N" = E298 ] && echo "appeal files (90 din ke baad mitana): timer $(systemctl is-active anexomail-attach-gc.timer 2>/dev/null), aakhri chakkar: $(systemctl show anexomail-attach-gc.service -p Result --value 2>/dev/null)"
if cmp -s "$A" "$B"; then echo "PROOF $N: SAME. Har function, table aur deewar repo ki sahi file jaisi hai."; else echo "!! $N: FARQ hai. Yeh lines Claude ko bhejein (< repo, > aap ka database):"; diff "$A" "$B" | grep '^[<>]' | cut -c1-200 | head -40; exit 1; fi
