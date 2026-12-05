#!/usr/bin/env bash
# BL-R3A0-MIGRATE MIG-13 (his 5 Dec 2026 locked order, step 2): Caddy block + certificate for the NEW Hub name commandcenteros.anexomail.com.
#   git -C /opt/anexomail-web fetch -q origin main && bash <(git -C /opt/anexomail-web show origin/main:docs/cursor-work/server/hub-caddy-newname.sh) 2>&1 | tail -30
# What it does: 1) checks the new name resolves to THIS server (step 1 DNS) 2) backup of the Caddyfile 3) adds ONE new block = an exact copy of the admindesk block under the new name
#   4) caddy validate + reload 5) waits for Caddy to get the certificate (HTTP-01 on port 80, the only way that works behind the TLS edge) 6) runs the EXISTING certificate sync so the TLS edge has it 7) proof.
# What it does NOT touch: the admindesk block (the old Hub keeps working), the founder block, any port, the firewall, the Hub program (it still serves the old name until the switch step), founder, awam.
# Any failure before the certificate exists = the Caddyfile backup comes back by itself. Rollback by hand: the same line with --back.
set -u
CF="${CF:-/etc/caddy/Caddyfile}"; BK="${BK:-/root/caddy-backups}"; OLD=admindesk.anexomail.com; NEW=commandcenteros.anexomail.com
CERTS="${CERTS:-/var/lib/caddy/.local/share/caddy/certificates}"; SYNC="${SYNC:-/usr/local/sbin/anexomail-awam-certs-sync}"; AWD="${AWD:-/etc/anexomail/tls/awam}"; WAIT="${WAIT:-180}"; EDGEWAIT="${EDGEWAIT:-660}"
say(){ echo "hub-caddy: $*"; }
has_block(){ awk -v h="$1" 'BEGIN{gsub(/\./,"\\.",h)} $0 ~ "^"h"[[:space:]]*\\{"{f=1} END{exit !f}' "$CF"; }
rb(){ cp -a "$1" "$CF" && systemctl reload caddy; say "ROLLED BACK to $1 (the old Hub is as it was)"; exit 1; }
[ "$(id -u)" -eq 0 ] || { say "STOP: root needed"; exit 1; }
[ -f "$CF" ] || { say "STOP: $CF not found"; exit 1; }
if [ "${1:-}" = "--back" ]; then
  L="$(ls -1t "$BK"/Caddyfile.newname.* 2>/dev/null | head -1)"; [ -n "$L" ] || { say "no backup found"; exit 1; }
  cp -a "$L" "$CF" && caddy validate --config "$CF" --adapter caddyfile >/dev/null 2>&1 && systemctl reload caddy && say "restored $L" && exit 0; say "restore failed"; exit 1
fi
has_block "$OLD" || { say "STOP: no $OLD block in the Caddyfile, nothing changed"; exit 1; }
V4="$(ip -o -4 addr show scope global 2>/dev/null | awk '{print $4}' | cut -d/ -f1 | head -1)"; V4="${V4_TEST:-$V4}"
A="$(dig +short +time=4 +tries=2 A "$NEW" 2>/dev/null | tail -1)"
say "0/6 the new name resolves to: ${A:-nothing} (this server: $V4)"
[ -n "$A" ] && [ "$A" = "$V4" ] || { say "STOP: the world does not yet see $NEW at this server (DNS step 1 or the two NS records); nothing changed. Try again in a few minutes."; exit 1; }
if has_block "$NEW"; then say "1/6 the $NEW block is already in the Caddyfile, nothing added"; B=""
else
  mkdir -p "$BK"; B="$BK/Caddyfile.newname.$(date +%Y%m%d-%H%M%S)"; cp -a "$CF" "$B"; say "1/6 backup: $B"
  { cat "$B"; echo; awk -v o="$OLD" -v n="$NEW" 'BEGIN{p=o; gsub(/\./,"\\.",p)} $0 ~ "^"p"[[:space:]]*\\{"{i=1; sub(p,n)} i{print} i&&/^\}/{i=0}' "$B"; } >"$CF.new" && cp "$CF.new" "$CF" && rm -f "$CF.new"
  has_block "$NEW" || { say "FAIL: the new block was not written"; rb "$B"; }
  caddy validate --config "$CF" --adapter caddyfile >/dev/null 2>&1 || { say "FAIL: caddy validate"; rb "$B"; }
  say "2/6 caddy validate OK (new block = a copy of the $OLD block)"
  systemctl reload caddy || { say "FAIL: reload"; rb "$B"; }
fi
say "3/6 waiting for the certificate (at most $WAIT s)"
CRT=""; T=0
while [ "$T" -le "$WAIT" ]; do CRT="$(find "$CERTS" /root/.local/share/caddy/certificates -name "$NEW.crt" 2>/dev/null | head -1)"; [ -n "$CRT" ] && break; sleep 5; T=$((T+5)); done
if [ -z "$CRT" ]; then
  say "FAIL: no certificate after $WAIT s. Last Caddy lines about the name:"; journalctl -u caddy -n 200 --no-pager 2>/dev/null | grep -i "$NEW" | tail -5 | cut -c1-220 | sed 's/^/   /'
  [ -n "$B" ] && rb "$B"; exit 1
fi
say "   certificate: $(openssl x509 -in "$CRT" -noout -subject -issuer -enddate 2>/dev/null | tr '\n' ' ')"
openssl x509 -in "$CRT" -noout -ext subjectAltName 2>/dev/null | grep -q "DNS:$NEW" || { say "FAIL: the certificate does not carry the new name"; [ -n "$B" ] && rb "$B"; exit 1; }
say "4/6 certificate sync for the TLS edge"
if [ -x "$SYNC" ]; then "$SYNC" 2>&1 | tail -2 | sed 's/^/   /'; ls "$AWD/$NEW.crt" >/dev/null 2>&1 && say "   the edge folder has the new certificate" || say "   WARN: the edge folder does not show $NEW.crt yet"; else say "   WARN: $SYNC not found, the edge takes it at its next daily sync"; fi
say "5/6 waiting for the edge to serve the new name (it re-reads its folder every 10 minutes; at most $EDGEWAIT s)"
C=000; T=0
while [ "$T" -le "$EDGEWAIT" ]; do C="$(curl -s -o /dev/null -w '%{http_code}' --max-time 6 "https://$NEW/desk/v1/health" 2>/dev/null)"; [ "$C" != 000 ] && break; sleep 20; T=$((T+20)); done
say "   https://$NEW answers: $C after $T s (421 is RIGHT here: the Hub program serves the new name only after the switch step)"
say "6/6 proof"
echo | openssl s_client -connect "$NEW:443" -servername "$NEW" 2>/dev/null | openssl x509 -noout -subject -enddate 2>/dev/null | sed 's/^/   edge certificate: /'
say "   old Hub still answers: $(curl -s -o /dev/null -w '%{http_code}' --max-time 8 "https://$OLD/desk/v1/health" 2>/dev/null)"
for u in caddy anexomail-desk anexomail-founder; do say "   $u: $(systemctl is-active $u 2>/dev/null)"; done
OC="$(curl -s -o /dev/null -w '%{http_code}' --max-time 8 "https://$OLD/desk/v1/health" 2>/dev/null)"
if [ "$OC" != 200 ]; then say "FAIL: the old Hub does not answer 200"; [ -n "$B" ] && rb "$B"; exit 1; fi
if [ "$C" = 000 ]; then say "DONE WITH ONE WAIT: Caddy has the certificate; the TLS edge has not shown it yet. Run the same line again in 10 minutes; nothing else is needed."; else say "DONE 6/6: Caddy serves $NEW with its own certificate; the old Hub is untouched. Rollback: the same line with --back. Send this output to Claude."; fi
