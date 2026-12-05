#!/usr/bin/env bash
# BL-R3A0-MIGRATE step 2, SERVER FIRST (his 13 Nov law): READ-ONLY facts before the new Hub name gets its web block and certificate. Changes NOTHING, restarts nothing, prints no secret and no key.
#   git -C /opt/anexomail-web fetch -q origin main && bash <(git -C /opt/anexomail-web show origin/main:docs/cursor-work/server/hub-newname-facts.sh) 2>&1 | tail -60
set -u
OLD=admindesk.anexomail.com; NEW=commandcenteros.anexomail.com; CF=/etc/caddy/Caddyfile
echo "== 1 web server version"; caddy version 2>/dev/null | cut -c1-60
echo "== 2 site names in the web config (names only)"; grep -nE '^[A-Za-z0-9*:.,_ -]+\{[[:space:]]*$' "$CF" 2>/dev/null | cut -c1-120
echo "== 3 the old Hub block (as it is)"; awk '/^admindesk\.anexomail\.com[[:space:]]*\{/{i=1} i{print "   " $0} i&&/^\}/{i=0}' "$CF" 2>/dev/null
echo "== 4 global options block (first block, if any)"; awk 'NR==1&&/^\{/{i=1} i{print "   " $0} i&&/^\}/{exit}' "$CF" 2>/dev/null | cut -c1-160
echo "== 5 does the world see the new name"; echo "   system resolver A: $(dig +short +time=4 +tries=2 A $NEW 2>/dev/null | tr '\n' ' ')"; echo "   system resolver HTTPS: $(dig +short +time=4 +tries=2 HTTPS $NEW 2>/dev/null | tr '\n' ' ')"; echo "   this server: $(ip -o -4 addr show scope global 2>/dev/null | awk '{print $4}' | cut -d/ -f1 | head -1)"
echo "== 6 listeners on 80, 443, 18443, 4400 (owner names)"; ss -H -lntup 2>/dev/null | awk '$5 ~ /:(80|443|18443|4400)$/ {print "   " $1, $5, $NF}' | sed -E 's/pid=[0-9]+,fd=[0-9]+//g' | sort -u
echo "== 7 where the web server keeps certificates (file names only)"; for d in /var/lib/caddy/.local/share/caddy/certificates /root/.local/share/caddy/certificates; do [ -d "$d" ] && { echo "   $d"; find "$d" -maxdepth 3 -name '*.crt' 2>/dev/null | sed 's#.*/##' | sort | sed 's/^/      /'; }; done
echo "== 8 old Hub certificate (subject, issuer, end)"; C="$(find /var/lib/caddy /root/.local/share/caddy -name "$OLD.crt" 2>/dev/null | head -1)"; if [ -n "$C" ]; then openssl x509 -in "$C" -noout -subject -issuer -enddate 2>/dev/null | sed 's/^/   /'; else echo "   not found"; fi
echo "== 9 the TLS edge certificate folder (file names only) and its sync"; ls /etc/anexomail/tls/awam 2>/dev/null | grep -E '\.crt$' | sed 's/^/   /'; if [ -x /usr/local/sbin/anexomail-awam-certs-sync ]; then echo "   sync: present"; else echo "   sync: NOT FOUND"; fi
echo "== 10 answers now"; echo "   old Hub health: $(curl -s -o /dev/null -w '%{http_code}' --max-time 8 https://$OLD/desk/v1/health 2>/dev/null)"; echo "   new name https: $(curl -s -o /dev/null -w '%{http_code}' --max-time 8 https://$NEW/ 2>/dev/null) (000 is expected today)"; echo "   new name http port 80: $(curl -s -o /dev/null -w '%{http_code}' --max-time 8 http://$NEW/ 2>/dev/null)"
echo "== 11 services"; for u in caddy anexomail-desk anexomail-founder founder-dns quic-steer; do echo "   $u: $(systemctl is-active $u 2>/dev/null)"; done
echo "DONE: read only, nothing changed. Send this output to Claude."
