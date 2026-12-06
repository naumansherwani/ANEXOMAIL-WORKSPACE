#!/bin/bash
# READ ONLY (final removal of the old name, SERVER FIRST law). Changes nothing,
# restarts nothing, prints no secret, no visitor address and no account id.
OLD=admindesk.anexomail.com
NEW=commandcenteros.anexomail.com
echo "== OLD NAME FACTS (read only) =="
for u in anexomail-desk anexomail-founder quic-steer caddy; do
  echo "unit $u: $(systemctl is-active "$u" 2>/dev/null)"
done
echo "-- Hub host settings (names only)"
systemctl show anexomail-desk -p Environment 2>/dev/null | tr ' ' '\n' | grep -E 'DESK_(HOST|LEGACY_HOST)' || echo "none"
echo "-- public answers (status codes only)"
for h in $OLD $NEW; do
  echo "$h: $(curl -s -o /dev/null -m 10 -w '%{http_code}' "https://$h/healthz" 2>/dev/null)"
done
echo "-- old name redirect target (header name only)"
curl -sI -m 10 "https://$OLD/dashboard" 2>/dev/null | grep -iE '^(HTTP|location)' | sed -E 's#(location: https://)[^/]+#\1<host>#I'
echo "-- DNS of the old name from his own DNS and a public resolver (record kinds only)"
for r in 62.238.98.98 1.1.1.1; do
  echo "$OLD via $r: A=$(dig +short +time=3 +tries=1 @"$r" A $OLD 2>/dev/null | wc -l) HTTPS=$(dig +short +time=3 +tries=1 @"$r" HTTPS $OLD 2>/dev/null | wc -l)"
done
echo "-- Caddy lines naming the old name (line numbers only)"
grep -nE "$OLD" /etc/caddy/Caddyfile 2>/dev/null | cut -d: -f1 | tr '\n' ' '; echo
echo "-- TLS edge folder: files naming the old name"
ls /etc/anexomail/tls/awam 2>/dev/null | grep -E "admindesk" || echo "none listed"
echo "-- certificate sync scripts that name the old name (file names only)"
grep -lE "$OLD" /usr/local/sbin/anexomail-awam-certs-sync /etc/systemd/system/anexomail-*.service* 2>/dev/null || echo "none"
echo "-- Caddy certificate folder: old name (names only)"
find /var/lib/caddy /root/.local/share/caddy -maxdepth 6 -type d -name "$OLD" 2>/dev/null | sed 's#.*/##' | sort -u
echo "-- quic-steer list (names and marks only)"
grep -rhE "$OLD|$NEW" /etc/quic-steer 2>/dev/null | sed -E 's/[[:space:]]+/ /g' | head -6
echo "-- Hub certificate folder (file names only)"
ls /etc/anexomail-desk /var/lib/anexomail-desk 2>/dev/null | grep -iE 'admindesk|commandcenteros|crt|pem' | head -8
echo "-- Hub proof, requests in the last 24 h that came with the old name (count only)"
journalctl -u anexomail-desk --since "24 hours ago" 2>/dev/null | grep -c "$OLD" || true
echo "DONE read only (old name facts)"
