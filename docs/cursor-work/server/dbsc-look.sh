#!/usr/bin/env bash
# ANEXOMAIL AWAM, P7-AUTH AW-SIGNIN sub-phase T7 (14 Dec 2026): READ ONLY look at device bound sessions. Numbers only: never an account, an address, a key or a session id.
#   git -C /opt/anexomail-web fetch -q origin main && bash <(git -C /opt/anexomail-web show origin/main:docs/cursor-work/server/dbsc-look.sh) 2>&1 | tail -25
set -uo pipefail
ENVF="${SYNC_ENV:-/etc/anexomail/sync.env}"
[ -r "$ENVF" ] || { echo "FAIL: $ENVF nahi"; exit 2; }
. "$ENVF"
P(){ psql "$WORKING_URL" -X -Atq "$@" 2>&1 | cut -c1-220; }
echo "== engine mode: AWAM_DBSC=$(grep -E '^AWAM_DBSC=' /opt/anexomail-rust/.env 2>/dev/null | cut -d= -f2 || true) (empty = off)"
echo "== E239 installed: $(P -c "select to_regprocedure('public.dbsc_register239(uuid,text,text,text,text)') is not null")"
[ "$(P -c "select to_regprocedure('public.dbsc_counts239()') is not null")" = "t" ] || { echo "E239 is not installed yet: run the SQL line first"; exit 0; }
echo "== census (numbers only):"; P -c "select jsonb_pretty(public.dbsc_counts239())"
echo "== ledger verifies (SHA-256 AND SHA-512): $(P -c "select public.dbsc_events_verify239()")"
echo "== wall census (must be empty): $(P -c "select coalesce(string_agg(item, '; '), 'EMPTY') from public.dbsc_wall_drift239()")"
echo "== install line on the E225 ledger: $(P -c "select public.dbsc_install_ok239()")"
echo "== refusals by reason, last 24 h:"; P -c "select kind || ' ' || coalesce(detail ->> 'why', '-') || ': ' || count(*) from public.dbsc_events239 where kind like '%refused' and at > now() - interval '24 hours' group by 1 order by 1"
echo "DONE: read only, nothing was changed"
