#!/bin/bash
# wimse-look.sh  READ ONLY. Counts the WIMSE lines of the Polar engine log so the
# move from observe to enforce is decided on facts (his 22 Dec 2026 check 1).
# Prints counts and reason codes only; never a token, key or id. Changes nothing.
set -u
echo "== WIMSE look (read only)"
MODE=$(grep -hs '^ANEXO_WIMSE=' /opt/polar-rust-payment/.env 2>/dev/null | tail -1 | cut -d= -f2)
echo "mode in env      : ${MODE:-observe (default, no line set)}"
LOGS=$(ls /root/.pm2/logs/polar-rust-payment-*.log /home/*/.pm2/logs/polar-rust-payment-*.log 2>/dev/null)
[ -z "$LOGS" ] && { echo "no pm2 log file of polar-rust-payment found"; exit 0; }
OKN=$(cat $LOGS 2>/dev/null | grep -c 'wimse: checkout call proven')
BADN=$(cat $LOGS 2>/dev/null | grep -c 'wimse: observe:\|wimse: enforce:')
echo "proven calls     : $OKN"
echo "failed proofs    : $BADN"
if [ "$BADN" -gt 0 ]; then echo "reasons (count)  :"; cat $LOGS | grep -o 'wimse: \(observe\|enforce\): [a-z_]*' | awk '{print $3}' | sort | uniq -c | sed 's/^/   /'; fi
echo "server clock     : $(date -u +%Y-%m-%dT%H:%M:%SZ) (both programs run on this one server, so they share it)"
if [ "$OKN" -ge 20 ] && [ "$BADN" -eq 0 ]; then echo "VERDICT: ready for enforce (20 or more proven, 0 failed). Enforce is switched on only on the Chairman's word."
else echo "VERDICT: stay on observe (rule: at least 20 proven calls and 0 failed before enforce)."; fi
