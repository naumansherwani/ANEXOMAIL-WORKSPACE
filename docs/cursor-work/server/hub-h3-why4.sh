#!/usr/bin/env bash
# READ ONLY. MIG-6: where the SNI front and the TLS edge settings live (the drop-ins listed none). Prints only the FRONT and EDGE setting lines, no secret.
set -u
echo "== 1 founder unit: FRONT settings as the service really has them"
systemctl cat anexomail-founder.service 2>/dev/null | grep -E 'FOUNDER_FRONT_|EnvironmentFile' | sed -E 's/(PASS|TOKEN|SECRET|KEY)[^ ]*=.*/\1=hidden/' | head -12
echo "== 2 edge unit: EDGE settings as the service really has them"
systemctl cat anexomail-awam-edge.service 2>/dev/null | grep -E 'AWAM_EDGE_|EnvironmentFile|ExecStart' | head -12
echo "== 3 environment files named above: only FRONT and EDGE lines"
for f in $(systemctl cat anexomail-founder.service anexomail-awam-edge.service 2>/dev/null | sed -n 's/^EnvironmentFile=-\{0,1\}//p' | sort -u); do
  [ -r "$f" ] && { echo "-- $f"; grep -E '^(export )?(FOUNDER_FRONT_|AWAM_EDGE_)' "$f" | head -10; }
done
echo "DONE read only"
