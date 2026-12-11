#!/usr/bin/env bash
# P6 Road B (11 Dec 2026, his word: "UDP PORT JO HTTPS 3 KE LIYE COMMAND DO"): turns the awam HTTP/3 front ON, on ONE free UDP port, and tells browsers about it. ONE command, backups, automatic rollback.
# It does exactly four things, each with a way back: (1) refuses to start unless the installed awam edge really contains the HTTP/3 front (the WEB line must have installed it) and unless the port is free in a FRESH
# ss list and absent from the red-line file; (2) adds ONE line AWAM_EDGE_H3_ADDR to /etc/anexomail/awam-edge.env (backup) and ONE ufw rule for that UDP port; (3) restarts only anexomail-awam-edge and checks the
# journal says "HTTP/3 front ON" and the UDP socket exists, else everything goes back; (4) adds ONE Alt-Svc header line to the anexomail.com block of /etc/caddy/Caddyfile (backup, caddy validate first, graceful reload, check, else the
# backup is put back). Prints no key, token or password. Re-running it changes nothing when everything is already in place.
set -u
PORT="${AWAM_H3_PORT:-4460}"; REPO="${REPO:-/opt/anexomail-web}"; SVC=anexomail-awam-edge; ENVF=/etc/anexomail/awam-edge.env; BIN=/opt/anexomail-awam-edge/anexomail-awam-edge; CF=/etc/caddy/Caddyfile
TS="$(date +%s)"; say() { echo "$*"; }
[ "$(id -u)" = 0 ] || { say "FAIL: root chahiye"; exit 2; }
say "== 1/5 checks"
grep -aq "AWAM_EDGE_H3_ADDR" "$BIN" 2>/dev/null || { say "FAIL: the installed awam edge does not contain the HTTP/3 front yet. Run the WEB line first (pull.sh), it must end with PROOF awam edge ok; nothing changed."; exit 3; }
systemctl is-active $SVC >/dev/null 2>&1 || { say "FAIL: $SVC is not active; nothing changed"; exit 3; }
HAVE_ENV=0; grep -q "^AWAM_EDGE_H3_ADDR=.*:$PORT\$" "$ENVF" 2>/dev/null && HAVE_ENV=1
if [ "$HAVE_ENV" = 0 ]; then
  ss -ulnH 2>/dev/null | awk '{print $4}' | sed 's/.*://' | grep -qx "$PORT" && { say "FAIL: UDP $PORT is already listening on this server; nothing changed (tell Claude)"; exit 3; }
  git -C "$REPO" show origin/main:docs/claude/SERVER-PORTS-RED-LINE-08NOV.md 2>/dev/null | grep -E "(^|[^0-9])$PORT([^0-9]|\$)" | grep -qiE "udp|reserved|free" && { say "FAIL: $PORT appears in the red-line file; nothing changed (tell Claude)"; exit 3; }
fi
say "   ok: UDP $PORT is free (fresh ss list) and the edge contains the front"
say "== 2/5 env line + firewall rule for UDP $PORT only"
if [ "$HAVE_ENV" = 0 ]; then
  cp -p "$ENVF" "$ENVF.bak.h3.$TS" && printf '%s\n' "AWAM_EDGE_H3_ADDR=[::]:$PORT" >>"$ENVF" && say "   env: added AWAM_EDGE_H3_ADDR=[::]:$PORT (backup $ENVF.bak.h3.$TS)"
else say "   env: already set"; fi
UFW_NEW=0
if ufw status 2>/dev/null | grep -qE "^$PORT/udp .*ALLOW"; then say "   ufw: rule already there"; else ufw allow "$PORT/udp" comment "anexomail-awam-h3" >/dev/null 2>&1 && UFW_NEW=1 && say "   ufw: allowed $PORT/udp (v4 and v6)"; fi
rollback_edge() { [ -f "$ENVF.bak.h3.$TS" ] && cp -p "$ENVF.bak.h3.$TS" "$ENVF"; [ "$UFW_NEW" = 1 ] && ufw delete allow "$PORT/udp" >/dev/null 2>&1; systemctl restart $SVC; sleep 2; say "   rolled back: env and firewall are as before, the edge was restarted without the HTTP/3 front"; }
say "== 3/5 restart the awam edge ONCE and prove the front is on"
if [ "$HAVE_ENV" = 0 ]; then systemctl restart $SVC; sleep 3; fi
J="$(journalctl -u $SVC --since '-2min' --no-pager 2>/dev/null | grep -E "HTTP/3 front" | tail -1 | sed 's/^.*awam-edge: //' | cut -c1-200)"
echo "   journal: ${J:-none}"
if echo "$J" | grep -q "HTTP/3 front ON" && ss -ulnH 2>/dev/null | awk '{print $4}' | sed 's/.*://' | grep -qx "$PORT"; then say "   PROOF edge: HTTP/3 front is ON and UDP $PORT is listening"
else say "FAIL: the front did not start"; [ "$HAVE_ENV" = 0 ] && rollback_edge; exit 4; fi
systemctl is-active $SVC >/dev/null 2>&1 || { say "FAIL: service not active after restart"; rollback_edge; exit 4; }
D="$(openssl s_client -connect 127.0.0.1:443 -servername anexomail.com -tls1_3 </dev/null 2>&1)"; echo "$D" | grep -qE "Cipher is TLS_AES_256_GCM_SHA384|Cipher +: TLS_AES_256_GCM_SHA384" && say "   PROOF tcp road: the normal HTTPS road still answers (AES-256)" || { say "FAIL: the normal HTTPS road does not answer"; rollback_edge; exit 4; }
if curl --version 2>/dev/null | grep -qi http3; then
  H="$(curl -sk --http3-only --connect-timeout 8 --resolve anexomail.com:$PORT:127.0.0.1 -o /dev/null -w '%{http_version} %{http_code}' https://anexomail.com:$PORT/ 2>/dev/null)"
  say "   PROOF quic: curl over HTTP/3 to udp $PORT = ${H:-no answer}"
else say "   (this curl has no HTTP/3: the QUIC proof is Claude's live Chrome look)"; fi
say "== 4/5 tell browsers: one Alt-Svc line in the anexomail.com block of the Caddyfile"
[ -r "$CF" ] || { say "FAIL: cannot read $CF"; exit 5; }
L="$(grep -nE '^anexomail\.com[ ,].*\{[[:space:]]*$' "$CF" | head -1 | cut -d: -f1)"
[ -n "$L" ] || { say "FAIL: the anexomail.com block was not found in $CF (the edge is ON and works, only the Alt-Svc line is missing; tell Claude)"; exit 5; }
if sed -n "${L},$((L+40))p" "$CF" | grep -q "Alt-Svc.*:$PORT"; then say "   Caddy: the Alt-Svc line is already there"
else
  cp -p "$CF" "$CF.bak.h3.$TS" && sed -i "${L}a\\	header Alt-Svc \`h3=\":$PORT\"; ma=86400\`" "$CF"
  if caddy validate --config "$CF" --adapter caddyfile >/dev/null 2>&1; then
    systemctl reload caddy 2>/dev/null; sleep 2
    A="$(curl -sk --connect-timeout 8 --resolve anexomail.com:18443:127.0.0.1 -I https://anexomail.com:18443/ 2>/dev/null | grep -i '^alt-svc' | head -1 | tr -d '\r')"
    if echo "$A" | grep -q ":$PORT"; then say "   PROOF caddy: ${A}"
    else cp -p "$CF.bak.h3.$TS" "$CF"; systemctl reload caddy 2>/dev/null; say "   Caddy did not show the new Alt-Svc ($A); the Caddyfile was put back. The edge itself stays ON (harmless). Tell Claude."; fi
  else cp -p "$CF.bak.h3.$TS" "$CF"; say "FAIL: caddy validate refused the edit; the Caddyfile was put back, nothing reloaded. Tell Claude."; exit 5; fi
fi
say "== 5/5 what the public sees"
P="$(curl -sk --connect-timeout 8 -I https://anexomail.com/ 2>/dev/null | grep -i '^alt-svc' | head -1 | tr -d '\r')"
say "   public answer: ${P:-no alt-svc header seen}"
say "DONE. Browser: Ctrl+Shift+R, then open anexomail.com twice. Claude checks in live Chrome that the site arrives over h3."
say "Way back (only if ever needed): cp $ENVF.bak.h3.$TS $ENVF ; ufw delete allow $PORT/udp ; cp $CF.bak.h3.$TS $CF ; systemctl reload caddy ; systemctl restart $SVC"
say "Note: if your Hetzner cloud firewall (outside this server) filters UDP, UDP $PORT must be allowed there too, otherwise browsers quietly stay on HTTP/2."
