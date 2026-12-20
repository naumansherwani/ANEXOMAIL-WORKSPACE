#!/usr/bin/env bash
# Restarts ONLY the Anexomail payment engine (polar-rust-payment) and empties ONLY its own pm2 log.
# Touches nothing else on the server. Deletes nothing.
set -u
echo "== disk"; df -h / | tail -1
pm2 flush polar-rust-payment >/dev/null 2>&1 && echo "polar log: emptied"
pm2 restart polar-rust-payment --update-env >/dev/null 2>&1 && pm2 save >/dev/null 2>&1
sleep 6
P=$(grep -E '^PORT=' /opt/polar-rust-payment/.env 2>/dev/null | head -1 | cut -d= -f2); P=${P:-3400}
for r in ready ready/wal ready/activation; do echo "== /$r"; curl -s -m 5 "http://127.0.0.1:$P/$r"; echo; done
if curl -s -m 5 "http://127.0.0.1:$P/ready/wal" | grep -q '"wal_writable":true'; then echo "VERDICT: payment journal WRITABLE"; else echo "!!! VERDICT: still NOT writable: the disk is full, a restart alone cannot fix it. Next: free real space (his word)."; fi
echo DONE
