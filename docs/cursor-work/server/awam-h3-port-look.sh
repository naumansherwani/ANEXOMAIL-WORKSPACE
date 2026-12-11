#!/usr/bin/env bash
# P6 Road B (11 Dec 2026, his word: "UDP PORT JO HTTPS 3 KE LIYE COMMAND DO"): ONE READ-ONLY look that changes nothing and prints no key, token or password.
# Port red line: a UDP port is used only if it is absent from a FRESH full list of this server AND from docs/claude/SERVER-PORTS-RED-LINE-08NOV.md. This look makes that list (full, never cut by head),
# proposes ONE free candidate, and prints the Caddyfile lines the next step needs (the Alt-Svc line is how a browser learns the new port). Nothing is opened, no ufw rule, no Caddy change, no restart.
REPO="${REPO:-/opt/anexomail-web}"
say() { echo; echo "$*"; }
say "== 1 every UDP listener on this server (full list)"
ss -ulnpH 2>/dev/null | awk '{printf "%s  %s  %s\n", $4, $1, $NF}' | cut -c1-110
say "== 2 firewall UDP rules"
(ufw status 2>/dev/null | grep -iE "udp" | cut -c1-100) || true
say "== 3 the awam edge today (is the HTTP/3 front on?)"
systemctl is-active anexomail-awam-edge 2>/dev/null | sed 's/^/service: /'
journalctl -u anexomail-awam-edge --since '-1 day' --no-pager 2>/dev/null | grep -E "HTTP/3 front" | tail -1 | sed 's/^.*awam-edge: /journal: /' | cut -c1-170
grep -E '^AWAM_EDGE_(H3_[A-Z_]*|ADDR)=' /etc/anexomail/awam-edge.env 2>/dev/null | sed 's/^/env: /'
say "== 4 candidate UDP port (free in the list above, and absent from the red-line file)"
RL="$(git -C "$REPO" show origin/main:docs/claude/SERVER-PORTS-RED-LINE-08NOV.md 2>/dev/null; git -C "$REPO" show origin/main:docs/claude/state/PORTS-LIVE.md 2>/dev/null)"
USED="$(ss -ulnH 2>/dev/null | awk '{print $4}' | sed 's/.*://')"
PICK=""
for P in 4460 4461 4462 4463 4464 4465; do
  echo "$USED" | grep -qx "$P" && continue
  echo "$RL" | grep -qE "(^|[^0-9])$P([^0-9]|$)" && continue
  PICK="$P"; break
done
if [ -n "$PICK" ]; then echo "CANDIDATE: udp $PICK is free here and in the red-line file (nothing is opened by this look)"; else echo "CANDIDATE: none of 4460-4465 is free; send this paste, Claude picks another"; fi
say "== 5 Caddyfile lines the Alt-Svc step needs (names only, no keys)"
CF=/etc/caddy/Caddyfile
if [ -r "$CF" ]; then
  grep -nE "alt-svc|Alt-Svc|https_port|servers|protocols" "$CF" | cut -c1-140 | head -12
  L="$(grep -nE '^(www\.)?anexomail\.com[ ,{]|^anexomail\.com' "$CF" | head -1 | cut -d: -f1)"
  [ -n "$L" ] && { echo "anexomail.com block starts at line $L:"; sed -n "${L},$((L+14))p" "$CF" | sed -E 's/(token|key|secret|password)[^ ]*/<hidden>/Ig' | cut -c1-140; }
else echo "(cannot read $CF here)"; fi
echo
echo "DONE: read only, nothing was changed"
