#!/usr/bin/env bash
# LIVE WIRE, STEP 0 (his word 4 Dec 2026: live wire first; SERVER FIRST law): READ-ONLY facts of his server before any bridge setup.
# It changes NOTHING: no file is written, no service restarted, no key made, no window opened. It prints names, states and PUBLIC values only; no seed, no token, no database URL is ever printed.
set -u
say(){ echo "== $*"; }
say "1 services"
for s in anexomail-founder anexomail-desk; do echo "   $s: $(systemctl is-active "$s" 2>/dev/null || echo unknown) | start: $(systemctl show -p ExecStart --value "$s" 2>/dev/null | sed -n 's/.*path=\([^ ;]*\).*/\1/p' | head -1)"; done
say "2 listeners (process names; nothing is opened or closed)"
ss -H -tulpn 2>/dev/null | grep -Ei 'anexomail|caddy' | awk '{print "   " $1 " " $5 " " $NF}' | sed 's/users:(("//; s/",pid.*//' | sort -u | head -30
say "3 bridge settings that exist (names only, values hidden except the network pin)"
for d in /etc/systemd/system/anexomail-founder.service.d /etc/systemd/system/anexomail-desk.service.d; do
  [ -d "$d" ] || { echo "   $d: none"; continue; }
  for f in "$d"/*.conf; do [ -f "$f" ] || continue; echo "   $f: $(sed -n 's/^Environment=\([A-Z0-9_]*\)=.*/\1/p' "$f" | tr '\n' ' ')"; done
done
[ -f /etc/systemd/system/anexomail-desk.service.d/bridge-pin.conf ] && echo "   network pin: $(sed -n 's/^Environment=DESK_BRIDGE_PIN=//p' /etc/systemd/system/anexomail-desk.service.d/bridge-pin.conf)" || echo "   network pin: not set"
say "4 seed files (exists or not; never the content)"
for f in bridge-ed.seed bridge-pq.seed witness-ed.seed witness-pq.seed; do [ -s "/etc/anexomail-founder/$f" ] && echo "   $f: exists" || echo "   $f: missing"; done
say "5 Hub side (read-only selects)"
if [ -r /etc/anexomail-desk/db.env ]; then
  . /etc/anexomail-desk/db.env
  env -u PGHOST -u PGPORT -u PGUSER -u PGDATABASE -u PGSERVICE psql "${DESK_DB_URL:-}" -X -q -t -A -P pager=off 2>&1 <<'SQL' | sed 's/^/   /' | cut -c1-160
SELECT 'window open now: ' || desk.fadm_bridge_on();
SELECT 'live bridge keys: ' || count(*) FROM desk.fadm_bridge_key WHERE retired_at IS NULL;
SELECT 'crossings ever: ' || count(*) FROM desk.fadm_bridge_crossing;
SELECT 'administrators with a passkey rule: ' || count(*) FROM desk.fadm_owner WHERE role = 'owner' AND active;
SELECT 'reason words: ' || count(*) FROM desk.fadm_escalation_reason;
SQL
else echo "   /etc/anexomail-desk/db.env not readable"; fi
say "6 Hub public key door (public values)"
curl -s -m 5 -H 'Host: commandcenteros.anexomail.com' http://127.0.0.1:4400/desk/v1/key 2>/dev/null | cut -c1-300 | sed 's/^/   /'; echo
say "7 founder bridge identity (public keys and fingerprint only; fails cleanly when the seeds are not made yet)"
FB="$(systemctl show -p ExecStart --value anexomail-founder 2>/dev/null | sed -n 's/.*path=\([^ ;]*\).*/\1/p' | head -1)"
if [ -n "$FB" ] && [ -x "$FB" ] && [ -s /etc/anexomail-founder/bridge-ed.seed ]; then
  FBRIDGE_ED_SEED_FILE=/etc/anexomail-founder/bridge-ed.seed FBRIDGE_PQ_SEED_FILE=/etc/anexomail-founder/bridge-pq.seed "$FB" bridge-keys 2>&1 | cut -c1-200 | head -6 | sed 's/^/   /'
else echo "   seeds not made yet (expected before the setup)"; fi
say "8 Storage Box mount"
findmnt -rn -o TARGET,SOURCE 2>/dev/null | grep -Ei 'box|storage' | cut -c1-120 | sed 's/^/   /' || true
ls -d /mnt/anexomail-box/* 2>/dev/null | head -8 | sed 's/^/   /'
say "9 addresses of this server (for the network pin)"
ip -o -4 addr show scope global 2>/dev/null | awk '{print "   " $2 " " $4}' | head -4
echo "== DONE: read-only, nothing changed."
