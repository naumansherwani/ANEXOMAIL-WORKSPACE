#!/usr/bin/env bash
# READ ONLY. MIG-6 (h3 on the new Hub name): why does Chrome use h2 for the first requests of the new name
# while the founder name gets h3 from the first request. Changes nothing, prints no secret, no visitor address.
set -u
NEW=commandcenteros.anexomail.com
FND=founderworkspace.anexomail.com
echo "== 1 DNS HTTPS record of both names, from his own DNS and from a public resolver"
for n in "$FND" "$NEW"; do
  echo "-- $n"
  echo -n "own  : "; dig +short +time=4 +tries=1 @"$(hostname -I | awk '{print $1}')" HTTPS "$n" 2>&1 | head -3 | tr '\n' ' '; echo
  echo -n "1.1.1.1: "; dig +short +time=4 +tries=1 @1.1.1.1 HTTPS "$n" 2>&1 | head -3 | tr '\n' ' '; echo
done
echo "== 2 Alt-Svc header and protocol of both names (first request, TCP side)"
for n in "$FND" "$NEW"; do
  echo "-- $n"
  curl -sI --max-time 8 "https://$n/" 2>&1 | grep -i -E '^(HTTP|alt-svc|via|server)' | head -6
done
echo "== 3 does this curl speak HTTP/3 (then both names are tried over h3)"
if curl --version | grep -qi http3; then
  for n in "$FND" "$NEW"; do echo -n "$n h3: "; curl -sI --http3-only --max-time 8 -o /dev/null -w '%{http_version} %{time_connect}s connect %{time_appconnect}s tls\n' "https://$n/" 2>&1 | tail -1; done
else echo "this curl has no HTTP/3, skipped"; fi
echo "== 4 quic-steer: last counter lines (seen, steered, passed, hold timeouts)"
journalctl -u quic-steer --no-pager -n 12 2>/dev/null | sed -E 's/[0-9]{1,3}(\.[0-9]{1,3}){3}/x.x.x.x/g' | tail -12
echo "== 5 listeners on udp 443 and 4400 (process names only)"
ss -ulpn 2>/dev/null | grep -E ':(443|4400)\b' | awk '{print $1, $4, $NF}'
echo "== 6 Hub QUIC lines in the last 10 minutes (count only)"
echo -n "h3 lines: "; journalctl -u anexomail-desk --since "10 min ago" --no-pager 2>/dev/null | grep -ci 'h3\|quic' || true
echo "DONE read only"
