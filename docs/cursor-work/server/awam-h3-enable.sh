#!/usr/bin/env bash
# P6 Road B (11 Dec 2026): turns the awam HTTP/3 front ON and tells browsers about it. ONE command, backups, automatic rollback.
# WHY UDP 444 AND NOT A HIGH PORT (found 11 Dec 16:2x by my live Chrome look + the Chromium team's own answer): Chrome ignores an Alt-Svc that points to an unprivileged port (1024 or more) when the site itself is on a
# privileged port (443). The first try on UDP 4460 worked on the server and the network (a QUIC handshake answered in 0.4 s) but Chrome stayed on HTTP/2 for that reason. So the front now listens on a port BELOW 1024.
# A program that is not root may bind below 1024 only with the capability CAP_NET_BIND_SERVICE: this script adds it through a small systemd drop-in for this one service (nothing else is touched), reversible.
# What it does, each step with a way back: (1) refuses unless the installed edge contains the front and the UDP port is free in a FRESH ss list and absent from the red-line file; (2) env line AWAM_EDGE_H3_ADDR (backup),
# the drop-in, one ufw rule for that UDP port (the old test rule for 4460 is removed); (3) restarts only anexomail-awam-edge once and checks the journal says "HTTP/3 front ON" and the UDP socket exists, else everything goes back;
# (4) one Alt-Svc line in the anexomail.com block of /etc/caddy/Caddyfile (backup, caddy validate first, graceful reload, the answer checked, else the backup is put back). Prints no key, token or password. Idempotent.
set -u
PORT="${AWAM_H3_PORT:-444}"; OLD=4460; REPO="${REPO:-/opt/anexomail-web}"; SVC=anexomail-awam-edge; ENVF=/etc/anexomail/awam-edge.env; BIN=/opt/anexomail-awam-edge/anexomail-awam-edge; CF=/etc/caddy/Caddyfile
DROP=/etc/systemd/system/$SVC.service.d/h3-port.conf; TS="$(date +%s)"; say() { echo "$*"; }
[ "$(id -u)" = 0 ] || { say "FAIL: root chahiye"; exit 2; }
say "== 1/5 checks"
grep -aq "AWAM_EDGE_H3_ADDR" "$BIN" 2>/dev/null || { say "FAIL: the installed awam edge does not contain the HTTP/3 front yet. Run the WEB line first (pull.sh); nothing changed."; exit 3; }
systemctl is-active $SVC >/dev/null 2>&1 || { say "FAIL: $SVC is not active; nothing changed"; exit 3; }
HAVE_ENV=0; grep -q "^AWAM_EDGE_H3_ADDR=.*:$PORT\$" "$ENVF" 2>/dev/null && HAVE_ENV=1
if [ "$HAVE_ENV" = 0 ]; then
  ss -ulnH 2>/dev/null | awk '{print $4}' | sed 's/.*://' | grep -qx "$PORT" && { say "FAIL: UDP $PORT is already listening on this server; nothing changed (tell Claude)"; exit 3; }
  git -C "$REPO" show origin/main:docs/claude/SERVER-PORTS-RED-LINE-08NOV.md 2>/dev/null | grep -E "(^|[^0-9])$PORT([^0-9]|\$)" | grep -qiE "udp" && { say "FAIL: UDP $PORT appears in the red-line file; nothing changed (tell Claude)"; exit 3; }
fi
say "   ok: UDP $PORT is free (fresh ss list) and the edge contains the front"
say "== 2/5 env line, capability for a port below 1024, firewall rule"
T0="$(date '+%Y-%m-%d %H:%M:%S')"
ENV_NEW=0; DROP_NEW=0; UFW_NEW=0
if [ "$HAVE_ENV" = 0 ]; then
  cp -p "$ENVF" "$ENVF.bak.h3.$TS" && ENV_NEW=1
  sed -i '/^AWAM_EDGE_H3_ADDR=/d;/^AWAM_EDGE_H3_ALTSVC_PORT=/d' "$ENVF"; printf '%s\n' "AWAM_EDGE_H3_ADDR=[::]:$PORT" >>"$ENVF"; say "   env: AWAM_EDGE_H3_ADDR=[::]:$PORT (backup $ENVF.bak.h3.$TS)"
else say "   env: already set"; fi
if [ "$PORT" -lt 1024 ]; then
  if [ -f "$DROP" ] && grep -q "CAP_NET_BIND_SERVICE" "$DROP"; then say "   capability: drop-in already there"
  else mkdir -p "$(dirname "$DROP")"; printf '%s\n' "[Service]" "# lets this one program open a UDP port below 1024 (Chrome only follows Alt-Svc to a privileged port)" "AmbientCapabilities=CAP_NET_BIND_SERVICE" "CapabilityBoundingSet=CAP_NET_BIND_SERVICE" >"$DROP" && DROP_NEW=1 && systemctl daemon-reload && say "   capability: wrote $DROP (CAP_NET_BIND_SERVICE for $SVC only)"; fi
fi
if ufw status 2>/dev/null | grep -qE "^$PORT/udp .*ALLOW"; then say "   ufw: rule already there"; else ufw allow "$PORT/udp" comment "anexomail-awam-h3" >/dev/null 2>&1 && UFW_NEW=1 && say "   ufw: allowed $PORT/udp (v4 and v6)"; fi
rollback_edge() { [ "$ENV_NEW" = 1 ] && cp -p "$ENVF.bak.h3.$TS" "$ENVF"; [ "$DROP_NEW" = 1 ] && { rm -f "$DROP"; systemctl daemon-reload; }; [ "$UFW_NEW" = 1 ] && ufw delete allow "$PORT/udp" >/dev/null 2>&1; systemctl restart $SVC; sleep 2; say "   rolled back: env, capability and firewall are as before, the edge was restarted without the new setting"; }
say "== 3/5 restart the awam edge ONCE and prove the front is on"
if [ "$ENV_NEW" = 1 ] || [ "$DROP_NEW" = 1 ]; then systemctl restart $SVC; sleep 3; fi
J="$(journalctl -u $SVC --since "$T0" --no-pager 2>/dev/null | grep -E "HTTP/3 front" | tail -1 | sed 's/^.*awam-edge: //' | cut -c1-200)"
[ -n "$J" ] || J="$(journalctl -u $SVC --since '-1day' --no-pager 2>/dev/null | grep -E "HTTP/3 front" | tail -1 | sed 's/^.*awam-edge: //' | cut -c1-200)"
echo "   journal: ${J:-none}"
if echo "$J" | grep -q "HTTP/3 front ON udp .*:$PORT " && ss -ulnH 2>/dev/null | awk '{print $4}' | sed 's/.*://' | grep -qx "$PORT"; then say "   PROOF edge: HTTP/3 front is ON and UDP $PORT is listening"
else say "FAIL: the front did not start on UDP $PORT"; rollback_edge; exit 4; fi
systemctl is-active $SVC >/dev/null 2>&1 || { say "FAIL: service not active after restart"; rollback_edge; exit 4; }
D="$(openssl s_client -connect 127.0.0.1:443 -servername anexomail.com -tls1_3 </dev/null 2>&1)"; echo "$D" | grep -qE "Cipher is TLS_AES_256_GCM_SHA384|Cipher +: TLS_AES_256_GCM_SHA384" && say "   PROOF tcp road: the normal HTTPS road still answers (AES-256)" || { say "FAIL: the normal HTTPS road does not answer"; rollback_edge; exit 4; }
if [ "$UFW_NEW" = 1 ] || ufw status 2>/dev/null | grep -qE "^$OLD/udp .*ALLOW"; then ufw delete allow "$OLD/udp" >/dev/null 2>&1 && say "   ufw: the old test rule for $OLD/udp was removed (nothing listens there any more)"; fi
say "== 4/5 tell browsers: the Alt-Svc line in the anexomail.com block of the Caddyfile"
[ -r "$CF" ] || { say "FAIL: cannot read $CF"; exit 5; }
L="$(grep -nE '^anexomail\.com[ ,].*\{[[:space:]]*$' "$CF" | head -1 | cut -d: -f1)"
E="$(awk -v s="${L:-0}" 'NR>s && /^}/ {print NR; exit}' "$CF")"
[ -n "$L" ] && [ -n "$E" ] || { say "FAIL: the anexomail.com block was not found in $CF (the edge is ON and works, only the Alt-Svc line is missing; tell Claude)"; exit 5; }
if sed -n "${L},${E}p" "$CF" | grep -q "Alt-Svc.*h3=\":$PORT\""; then say "   Caddy: the Alt-Svc line already names $PORT"
else
  cp -p "$CF" "$CF.bak.h3.$TS"
  if sed -n "${L},${E}p" "$CF" | grep -q "Alt-Svc"; then sed -i "${L},${E}s/\(Alt-Svc.*h3=\":\)[0-9]*\"/\1$PORT\"/" "$CF"; else sed -i "${L}a\\	header Alt-Svc \`h3=\":$PORT\"; ma=86400\`" "$CF"; fi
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
say "Way back (only if ever needed): cp $ENVF.bak.h3.$TS $ENVF ; rm -f $DROP ; systemctl daemon-reload ; ufw delete allow $PORT/udp ; cp $CF.bak.h3.$TS $CF ; systemctl reload caddy ; systemctl restart $SVC"
say "Note: if your Hetzner cloud firewall (outside this server) filters UDP, UDP $PORT must be allowed there too (UDP $OLD was reachable, so the network path is open)."
