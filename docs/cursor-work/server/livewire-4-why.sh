#!/usr/bin/env bash
# LIVE WIRE STEP 4 DIAGNOSIS (READ ONLY, his word 4 Dec 2026): shows WHY the TEST- money matter was refused. It changes nothing and prints no secret, address or account id.
# Founder side: the last events of the escalation outbox (kind + closed word). Hub side: the last refusals written in the Hub ledger and the last escalation cases.
set -u
PSQL="env -u PGHOST -u PGPORT -u PGUSER -u PGDATABASE -u PGSERVICE psql"
WU="$( ( set +u; . /etc/anexomail/sync.env >/dev/null 2>&1; printf '%s' "${WORKING_URL:-}" ) )"
DU="$( ( set +u; . /etc/anexomail-desk/db.env >/dev/null 2>&1; printf '%s' "${DESK_DB_URL:-}" ) )"
echo "== founder: last outbox events"
[ -n "$WU" ] && $PSQL "$WU" -X -q -c "select e.id, o.company, o.reason, e.kind, e.word, e.attempt_no, e.at from public.fbridge_esc_event e join public.fbridge_esc_outbox o on o.id = e.outbox_id order by e.id desc limit 6" 2>&1 | head -14
echo "== hub: last refusals in the ledger"
[ -n "$DU" ] && $PSQL "$DU" -X -q -c "select seq, ts, kind, detail from desk.fadm_ledger where kind like 'bridge.%' and kind <> 'bridge.glance' order by seq desc limit 8" 2>&1 | cut -c1-200 | head -16
echo "== hub: last bridge escalation cases"
[ -n "$DU" ] && $PSQL "$DU" -X -q -c "select id, request_id, case_no, priority from desk.fadm_bridge_intake order by id desc limit 3" 2>&1 | cut -c1-200 | head -8
