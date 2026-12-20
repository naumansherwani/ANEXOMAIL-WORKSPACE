#!/usr/bin/env bash
# P8 AW-BILL (20 Dec 2026): free disk space SAFELY so the payment journal can write again.
# Deletes ONLY two things that rebuild themselves: the apt package cache and the old system journal
# (kept at 200 MB). NOTHING else: no anexvox file or log (his 20 Dec 05:53 word: never touch anexvox),
# no npm cache, no pm2 log, NO site file, NO database, NO env file, NO build folder, NO backup folder, NO key. Then restarts ONLY the Polar engine (its seal keys
# are made at start, so it must start once more after space exists) and prints its health.
set -u
export LC_ALL=C
echo "== before"; df -h / | tail -1
free_kb() { df -Pk / | awk 'NR==2 {print $4}'; }
B0="$(free_kb)"
echo "== apt cache";        apt-get clean 2>&1 | tail -1
echo "== system journal";   journalctl --vacuum-size=200M 2>&1 | tail -1
echo "== after"; df -h / | tail -1
B1="$(free_kb)"; echo "freed: $(( (B1 - B0) / 1024 )) MB"
if [ "$B1" -lt 524288 ]; then
  echo "!!! still under 512 MB free. NOT restarting the engine. Send this output; the next step is the list of old install backups (read only)."
  exit 1
fi
echo "== restart ONLY the Polar engine (it makes its seal keys at start)"
pm2 restart polar-rust-payment --update-env >/dev/null 2>&1 && pm2 save >/dev/null 2>&1
sleep 6
PORT="$(grep -E '^PORT=' /opt/polar-rust-payment/.env 2>/dev/null | cut -d= -f2 | tr -d '[:space:]')"; PORT="${PORT:-3400}"
echo -n "  ready     : "; curl -s "http://127.0.0.1:$PORT/ready" || echo DOWN; echo
echo -n "  wal       : "; curl -s "http://127.0.0.1:$PORT/ready/wal" || echo DOWN; echo
echo -n "  activation: "; curl -s "http://127.0.0.1:$PORT/ready/activation" || echo DOWN; echo
W="$(curl -s "http://127.0.0.1:$PORT/ready/wal")"
case "$W" in *'"wal_writable":true'*) echo "VERDICT: payment journal WRITABLE";; *) echo "!!! VERDICT: still NOT writable";; esac
echo "DONE"
