#!/usr/bin/env bash
# LIVE WIRE, SECOND SEND PROOF (READ ONLY, his word 4 Dec 2026): shows that after the Hub window closed the second money matter did NOT become a case.
# It changes nothing and prints no secret, address or account id. Founder side: the escalation outbox events (word per attempt). Hub side: how many intake rows exist (must stay 1) and the last bridge lines of the ledger.
set -u
PSQL="env -u PGHOST -u PGPORT -u PGUSER -u PGDATABASE -u PGSERVICE psql"
WU="$( ( set +u; . /etc/anexomail/sync.env >/dev/null 2>&1; printf '%s' "${WORKING_URL:-}" ) )"
DU="$( ( set +u; . /etc/anexomail-desk/db.env >/dev/null 2>&1; printf '%s' "${DESK_DB_URL:-}" ) )"
echo "== founder: matters and their last word"
[ -n "$WU" ] && $PSQL "$WU" -X -q -c "select o.id, o.company, o.reason, (select e.kind||' '||coalesce(e.word,'') from public.fbridge_esc_event e where e.outbox_id=o.id order by e.id desc limit 1) as last_state from public.fbridge_esc_outbox o order by o.id desc limit 5" 2>&1 | cut -c1-160 | head -12
echo "== hub: number of intake rows (a refused second send must NOT add one)"
[ -n "$DU" ] && $PSQL "$DU" -X -q -c "select count(*) as intake_rows from desk.fadm_bridge_intake" 2>&1 | head -5
echo "== hub: last bridge lines in the ledger"
[ -n "$DU" ] && $PSQL "$DU" -X -q -c "select seq, ts, kind from desk.fadm_ledger where kind like 'bridge.%' and kind <> 'bridge.glance' and kind <> 'bridge.screen' order by seq desc limit 8" 2>&1 | cut -c1-120 | head -14
