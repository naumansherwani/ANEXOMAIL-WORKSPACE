#!/usr/bin/env bash
# ANEXOMAIL awam P5 AW-R52-B: PROOF webtransport (READ ONLY, prints no secret, changes nothing).
# Runs at the end of the ONE web install (pull.sh). Answers one question: why does the live feed fall back to HTTP poll?
# The browser connects to https://anexochat.anexomail.com:3443 (src/lib/wt-url.ts). That needs: (1) the Rust engine listening on UDP 3443,
# (2) the firewall letting UDP 3443 in, (3) a certificate that names anexochat.anexomail.com and has not expired, (4) the name pointing at this server.
HOST="${WT_HOST:-anexochat.anexomail.com}"; PORT="${WT_PORT:-3443}"
# The certificate path is read the repo way (kernel-check.sh): env, else /opt/anexomail-rust/.env. Only the PATH is read, never the key.
CERT="${ANEXOCHAT_WT_CERT:-$(grep -hs '^ANEXOCHAT_WT_CERT=' /opt/anexomail-rust/.env | head -1 | cut -d= -f2- | tr -d "\"'")}"
H="$(curl -s --max-time 5 "${RUST:-http://127.0.0.1:3200}/rpc/health" 2>/dev/null </dev/null)"
case "$H" in *'"webtransport":"live"'*) eng="LIVE";; *'"status":"up"'*) eng="engine up, WebTransport NOT live";; *) eng="engine gave no answer";; esac
udp="NO"; ss -ulnp 2>/dev/null | grep -q ":${PORT} " && udp="yes"
fw="unknown"
if command -v ufw >/dev/null 2>&1; then
  if ufw status 2>/dev/null | grep -Eq "(^|[^0-9])${PORT}(/udp)?[[:space:]]+ALLOW"; then fw="allowed"; else fw="no rule seen"; fi
fi
cert="missing"; names="none"; left="n/a"
[ -z "$CERT" ] && cert="no path set (ANEXOCHAT_WT_CERT)"
if [ -n "$CERT" ] && [ -s "$CERT" ] && command -v openssl >/dev/null 2>&1; then
  end="$(openssl x509 -in "$CERT" -noout -enddate 2>/dev/null | sed 's/^notAfter=//')"
  if openssl x509 -in "$CERT" -noout -checkend 0 >/dev/null 2>&1; then cert="valid"; else cert="EXPIRED"; fi
  if openssl x509 -in "$CERT" -noout -ext subjectAltName 2>/dev/null | grep -q "DNS:${HOST}"; then names="covers ${HOST}"; else names="does NOT name ${HOST}"; fi
  if [ -n "$end" ]; then
    es="$(date -d "$end" +%s 2>/dev/null || echo 0)"; now="$(date +%s)"
    [ "$es" -gt 0 ] && left="$(( (es - now) / 86400 )) days"
  fi
fi
dns="no answer"
ip="$(getent hosts "$HOST" 2>/dev/null | awk '{print $1; exit}')"
if [ -n "$ip" ]; then
  if ip -o addr 2>/dev/null | grep -qF "${ip}/"; then dns="${ip} = this server"; else dns="${ip} (not an address of this server)"; fi
fi
echo "   PROOF webtransport: engine says ${eng}; UDP ${PORT} listening: ${udp}; firewall: ${fw}; certificate: ${cert}, ${names}, left: ${left}; DNS ${HOST}: ${dns}"
if [ "$eng" = "LIVE" ] && [ "$udp" = "yes" ] && [ "$cert" = "valid" ] && [ "$names" != "${names#covers}" ] && [ "${dns#*= this server}" != "$dns" ]; then
  echo "   PROOF webtransport: server side looks ready, so a failing browser handshake is a network or firewall path outside this server"
else
  echo "   PROOF webtransport: NOT ready on the server side (see the line above); the live feed stays on HTTP poll until it is fixed. Send these lines to Claude."
fi
exit 0
