#!/usr/bin/env bash
# READ ONLY. MIG-6: which program answers TCP 443 for the Hub new name and where the ALPN is chosen.
# Reads the settings of the SNI front (founder drop-ins) and of the TLS edge; changes nothing, prints no secret, no visitor address.
set -u
echo "== 1 who listens on tcp 443 and the edge port (process names only)"
ss -ltnp 2>/dev/null | grep -E ':(443|18081|18443) ' | sed -E 's/users:\(\("([^"]+)".*/users:\1/' | head -8
echo "== 2 SNI front settings (names of FOUNDER_FRONT_* and AWAM_EDGE_* with values; no secrets live there)"
for d in /etc/systemd/system/anexomail-founder.service.d /etc/systemd/system/anexomail-awam-edge.service.d /etc/systemd/system/awam-edge.service.d; do
  [ -d "$d" ] && for f in "$d"/*.conf; do [ -r "$f" ] && { echo "-- $f"; grep -E 'FOUNDER_FRONT_|AWAM_EDGE_' "$f" | head -12; }; done
done
echo "== 3 edge unit names present"
systemctl list-units --type=service --no-legend 2>/dev/null | grep -i -E 'edge|front' | awk '{print $1, $3}' | head -5
echo "== 4 certificate copies the edge serves (file names only)"
ls -1 /etc/anexomail/tls/awam 2>/dev/null | sed -E 's/\.(crt|key)$//' | sort -u | head -20
echo "DONE read only"
