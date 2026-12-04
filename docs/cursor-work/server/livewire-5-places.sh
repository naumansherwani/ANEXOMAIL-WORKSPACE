#!/usr/bin/env bash
# LIVE WIRE, SAVED IN 2 OF 2 PLACES (READ ONLY, his word 4 Dec 2026): shows why the page says 0 of 2. It changes nothing and prints no secret, address or account id.
# Shows: how many bridge heads exist, how many are signed, copied to place 1 and witnessed in place 2 (counts only), the last founder log lines about heads and the witness, and the NAMES, sizes and owners of the two Storage Box folders (never their content).
set -u
PSQL="env -u PGHOST -u PGPORT -u PGUSER -u PGDATABASE -u PGSERVICE psql"
WU="$( ( set +u; . /etc/anexomail/sync.env >/dev/null 2>&1; printf '%s' "${WORKING_URL:-}" ) )"
FSVC=$(systemctl list-units --type=service --no-legend 2>/dev/null | awk '{print $1}' | grep -E '^anexomail-founder' | head -1)
echo "== heads: total, signed, copied to place 1, witnessed in place 2"
[ -n "$WU" ] && $PSQL "$WU" -X -q -c "select (select count(*) from public.fbridge_head) heads, (select count(*) from public.fbridge_head_attest) signed, (select count(*) from public.fbridge_head_copy) place1, (select count(*) from public.fbridge_witness) place2, (select count(*) from public.fbridge_crossing) crossings" 2>&1 | cut -c1-200 | head -6
echo "== founder log: heads and witness (last 12 lines)"
[ -n "$FSVC" ] && journalctl -u "$FSVC" --since "-3h" --no-pager 2>/dev/null | grep -iE 'bridge head|bridge heads|bridge witness' | tail -12 | cut -c1-220
echo "== Storage Box folders (names, sizes, owner only)"
ls -la /mnt/anexomail-box/founder-bridge-heads /mnt/anexomail-box/founder-bridge-witness 2>&1 | cut -c1-160 | head -14
echo "== service can write there"
[ -n "$FSVC" ] && systemctl show "$FSVC" -p ReadWritePaths 2>/dev/null | cut -c1-240
