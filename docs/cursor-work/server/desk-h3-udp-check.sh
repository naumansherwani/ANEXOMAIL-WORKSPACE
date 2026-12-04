#!/bin/bash
# ITEM A STEP 2 READ-ONLY (5 Dec 2026): is udp 4400 reachable from outside? Changes NOTHING, prints no secret.
# Run it, then within 20 seconds hard-reload the Hub page in Chrome (Ctrl+Shift+R) TWICE.
# usage: git -C /opt/anexomail-web fetch -q origin main && bash <(git -C /opt/anexomail-web show origin/main:docs/cursor-work/server/desk-h3-udp-check.sh) 2>&1 | tail -30
echo "== 1/4 Hub unit name and its h3 start lines"
U="$(systemctl list-units --type=service --no-legend 2>/dev/null | awk '/desk/ {print $1}' | head -2 | tr '\n' ' ')"; echo "   units: ${U:-<none>}"
for u in $U; do journalctl -u "$u" -n 300 --no-pager 2>/dev/null | grep -i -E "http/3|h3|quic|udp" | tail -3 | cut -c1-180 | sed 's/^/   /'; done
echo "== 2/4 firewall rules that mention 4400 (ufw, nft, iptables)"
(ufw status 2>/dev/null | grep -E '4400|Status'; nft list ruleset 2>/dev/null | grep -E '4400|policy' | head -4; iptables -S 2>/dev/null | grep -E '4400|^-P INPUT' | head -4) | sed 's/^/   /'
echo "== 3/4 counting udp 4400 packets from outside for 20 seconds: RELOAD THE HUB PAGE IN CHROME NOW (twice)"
I="$(ip route get 1.1.1.1 2>/dev/null | grep -o 'dev [^ ]*' | head -1 | cut -d' ' -f2)"
if command -v tcpdump >/dev/null; then timeout 20 tcpdump -n -i "${I:-any}" -c 40 "udp dst port 4400" 2>&1 | grep -E "packets|IP" | head -6 | sed 's/^/   /'; else echo "   tcpdump not installed"; fi
echo "== 4/4 certificate names the Hub h3 listener can present (names only)"
for f in /etc/anexomail-desk/*.pem /etc/anexomail-desk/*.crt /opt/anexomail-desk/*.pem; do [ -f "$f" ] && { echo "   $f"; openssl x509 -in "$f" -noout -subject -enddate 2>/dev/null | sed 's/^/     /'; }; done 2>/dev/null | head -8
echo; echo "READ-ONLY: nothing was changed. Send this output to Claude."
