#!/bin/bash
# ITEM A READ-ONLY CHECK 3 (5 Dec 2026): Chrome ignores Alt-Svc to port 4400 (unprivileged port). Which door does the public 443 of the Hub host really use? Changes NOTHING, restarts NOTHING, prints no secret.
# usage: git -C /opt/anexomail-web fetch -q origin main && bash <(git -C /opt/anexomail-web show origin/main:docs/cursor-work/server/desk-h3-443-check.sh) 2>&1 | tail -45
H=commandcenteros.anexomail.com; F=$(grep -h -o -E '[a-z0-9.-]+\.anexomail\.com' /etc/caddy/Caddyfile 2>/dev/null | grep -v '^commandcenteros' | head -1)
echo "== 1/7 DNS: where the Hub host points (A and AAAA)"
for t in A AAAA; do printf '   %s %s -> ' "$H" "$t"; dig +short $t $H 2>/dev/null | tr '\n' ' '; echo; done
echo "== 2/7 addresses on this server"
ip -br addr 2>/dev/null | awk '{print "   " $1, $3, $4}' | head -6
echo "== 3/7 listeners on 80, 443, 18443, 4400 (tcp and udp, with program)"
ss -H -ltunp 2>/dev/null | awk '$5 ~ /:(80|443|18443|4400)$/ {print "   " $1, $5, $7}' | cut -c1-110
echo "== 4/7 any redirect of 443 to another port (nat rules)"
( iptables -t nat -S 2>/dev/null; nft list ruleset 2>/dev/null ) | grep -i -E "redirect|dnat|18443|dport 443" | head -6 | sed 's/^/   /'
echo "== 5/7 Caddy: listen addresses and the Hub site block"
curl -s -m 3 http://127.0.0.1:2019/config/apps/http/servers 2>/dev/null | grep -o -E '"listen":\[[^]]*\]' | sort -u | head -4 | sed 's/^/   /'
grep -n -A12 -E '^commandcenteros' /etc/caddy/Caddyfile 2>/dev/null | head -16 | sed 's/^/   /'
echo "== 6/7 what the public page says now (protocol, alt-svc)"
curl -sI -m 8 --http2 "https://$H/" 2>/dev/null | grep -i -E "^HTTP/|^alt-svc|^server" | tr -d '\r' | sed 's/^/   /'
echo "== 7/7 Hub certificate names (the one used on the real 443)"
echo | openssl s_client -connect "$H:443" -servername "$H" 2>/dev/null | openssl x509 -noout -subject -enddate 2>/dev/null | sed 's/^/   /'
echo; echo "READ-ONLY: nothing was changed. Send this output to Claude."
