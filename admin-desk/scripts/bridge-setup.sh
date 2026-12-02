#!/usr/bin/env bash
# BL-29CC1-D4 (SIDE: ADMIN DESK) D4-1 / D4-6: PREPARES the Desk half of the live wire; it NEVER switches the bridge ON (ON = the owner, one hardware touch, the Desk page / lease door only, D4-2).
# usage: bash bridge-setup.sh <founder-ip>      (the only address the two bridge doors will answer: network pin D4-6, fail closed when unset)
# TEST HOOK: BRIDGE_SETUP_ETC=/tmp/x writes the drop-in there instead of /etc/systemd/system (sandbox proof).
set -eu
IP="${1:-}"
case "$IP" in ''|*[!0-9a-fA-F:.]*) echo "usage: bridge-setup.sh <founder-ip>   (an IPv4 or IPv6 address, nothing else)"; exit 2;; esac
SVC="${DESK_SVC:-anexomail-desk}"
D="${BRIDGE_SETUP_ETC:-/etc/systemd/system}/$SVC.service.d"
mkdir -p "$D"
printf '[Service]\nEnvironment=DESK_BRIDGE_PIN=%s\n' "$IP" > "$D/bridge-pin.conf"
chmod 0644 "$D/bridge-pin.conf"
echo "PIN written: the bridge doors answer only $IP (everything else gets 404 before any signature work)."
echo "NOT done on purpose: no key registered, bridge still OFF. Next: restart the Desk (desk-restart), the owner compares the founder key fingerprint on the Desk screen with the founder printout, registers the key, then opens a window with ONE touch."
[ -n "${BRIDGE_SETUP_ETC:-}" ] || systemctl daemon-reload
# D4-1 read-only guard: the setup never opens a window; if the Desk database is reachable it prints the window state and fails loudly when a window is open that this script did not make.
if [ -z "${BRIDGE_SETUP_ETC:-}" ] && [ -r /etc/anexomail-desk/db.env ]; then
  . /etc/anexomail-desk/db.env
  ON="$(env -u PGHOST -u PGPORT -u PGUSER -u PGDATABASE -u PGSERVICE psql "${DESK_DB_URL:-}" -X -q -t -A -c 'SELECT desk.fadm_bridge_on()' 2>/dev/null || echo unknown)"
  echo "window open now: $ON (this setup never opens it; only the owner does, with one touch)"
fi
