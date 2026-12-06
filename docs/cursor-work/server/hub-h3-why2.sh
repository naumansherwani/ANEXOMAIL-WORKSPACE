#!/usr/bin/env bash
# READ ONLY. MIG-6 second look: what answers on TCP 443 for the founder name (HTTP/3 only host) against the Hub new name,
# and the web server block of the new name. Changes nothing, prints no secret, no visitor address.
set -u
NEW=commandcenteros.anexomail.com
FND=founderworkspace.anexomail.com
echo "== 1 TCP 443 behaviour of both names (ALPN chosen, HTTP version, or the failure)"
for n in "$FND" "$NEW"; do
  echo "-- $n"
  curl -sv --max-time 8 -o /dev/null "https://$n/" 2>&1 | grep -E 'ALPN|SSL connection|< HTTP|HTTP/[0-9]|error|reset|empty|closed|Connected' | sed -E 's/[0-9]{1,3}(\.[0-9]{1,3}){3}/x.x.x.x/g' | head -8
done
echo "== 2 web server block of the new name (as it is now)"
f=/etc/caddy/Caddyfile
if [ -r "$f" ]; then awk -v n="$NEW" '$0 ~ n"[ ,{]" {p=1} p{print} p&&/^}/{exit}' "$f" | head -40; else echo "Caddyfile not readable"; fi
echo "== 3 web server global protocol setting"
grep -n -i -E 'protocols|servers *\{|h1|h2|h3' /etc/caddy/Caddyfile 2>/dev/null | head -12
echo "DONE read only"
