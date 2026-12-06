#!/bin/bash
# ITEM A READ-ONLY CHECK (his 5 Dec 2026 01:18 order): why does the Hub page load over h2 in Chrome? Changes NOTHING, restarts NOTHING, prints no secret.
# usage: git -C /opt/anexomail-web fetch -q origin main && bash <(git -C /opt/anexomail-web show origin/main:docs/cursor-work/server/desk-h3-page-check.sh) 2>&1 | tail -40
H=commandcenteros.anexomail.com
echo "== 1/6 who owns udp 4400 and udp 443 (binary names)"
ss -H -lunp 2>/dev/null | awk '$4 ~ /:(4400|443)$/ {print "   " $4, $6}' | head -6
echo "== 2/6 Hub journal: HTTP/3 lines"
journalctl -u anexomail-desk -n 400 --no-pager 2>/dev/null | grep -i -E "http/3|h3|quic" | tail -3 | cut -c1-160
echo "== 3/6 what the public page answers (headers only: protocol, alt-svc)"
curl -sI -m 8 --http2 "https://$H/" 2>/dev/null | grep -i -E "^HTTP/|^alt-svc" | tr -d '\r' | sed 's/^/   /'
echo "== 4/6 does curl reach the page over h3 on udp 443 and on udp 4400 (needs curl with h3)"
curl --version 2>/dev/null | grep -q HTTP3 && { for t in "$H:443" "$H:4400"; do printf '   %s -> ' "$t"; curl -s -m 6 -o /dev/null -w '%{http_version} %{http_code}\n' --http3-only --connect-to "$H:443:$t" "https://$H/" 2>&1 | tail -1; done; } || echo "   this curl has no HTTP/3 (skip)"
echo "== 5/6 DNS HTTPS record (RFC 9460) for the Hub host"
R="$( (dig +short HTTPS $H 2>/dev/null || host -t type65 $H 2>/dev/null) | head -3)"; echo "   ${R:-<none>}"
echo "== 6/6 Caddy: does the Hub host send an Alt-Svc / listen on udp"
curl -s -m 3 http://127.0.0.1:2019/config/ 2>/dev/null | grep -o -i -E '"alt-svc":\[[^]]*\]|"protocols":\[[^]]*\]' | sort -u | head -6 | sed 's/^/   /'
echo; echo "READ-ONLY: nothing was changed. Send this output to Claude."
