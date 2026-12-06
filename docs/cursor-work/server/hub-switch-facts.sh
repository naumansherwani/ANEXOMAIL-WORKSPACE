#!/bin/bash
# READ ONLY (MIG-2 step 1, SERVER FIRST law). Changes nothing, restarts nothing,
# prints no secret, no visitor address and no account id.
echo "== HUB SWITCH FACTS (read only) =="
for u in anexomail-desk anexomail-founder quic-steer caddy; do
  echo "unit $u: $(systemctl is-active "$u" 2>/dev/null)"
done
echo "-- Hub unit host settings (names only)"
systemctl show anexomail-desk -p Environment 2>/dev/null | tr ' ' '\n' | grep -E 'DESK_(HOST|LEGACY_HOST)' | sed -E 's/=(.*)/=\1/' || true
echo "-- founder bridge host line"
grep -rh 'FBRIDGE_HOST' /etc/systemd/system/anexomail-founder.service.d/ 2>/dev/null || echo "FBRIDGE_HOST: not found in drop-in"
echo "-- public answers (status codes only)"
for h in admindesk.anexomail.com commandcenteros.anexomail.com; do
  echo "$h: $(curl -s -o /dev/null -m 10 -w '%{http_code}' "https://$h/healthz" 2>/dev/null)"
done
echo "-- certificates in the TLS edge folder (names only)"
ls /etc/anexomail/tls/awam 2>/dev/null | grep -E 'admindesk|commandcenteros' || echo "none listed"
echo "-- Caddy site blocks for the two names (names only)"
grep -nE '^(admindesk|commandcenteros)\.anexomail\.com' /etc/caddy/Caddyfile 2>/dev/null || echo "no block listed"
echo "-- quic-steer host list (names only)"
grep -rhoE '(admindesk|commandcenteros)\.anexomail\.com' /etc/quic-steer 2>/dev/null | sort | uniq -c || true
echo "DONE read only (MIG-2 step 1)"
