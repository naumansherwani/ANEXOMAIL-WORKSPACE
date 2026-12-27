#!/usr/bin/env bash
# ssh-guard.sh - ROOT-12: the kernel firewall drops sign-in guessers before they reach the sign-in door.
# MODE=plan (default, changes nothing) | apply | rollback.  Own nftables table inet anexo_guard, port 22 only.
# Nothing else of the firewall is touched; no port is opened or closed; no secret is read or printed.
#  1. known attackers: every address with FLOOR or more failed tries in DAYS days and no good sign-in = dropped 30 days
#  2. new attackers: more than RATE new connections a minute from one address = dropped 24 hours, by the kernel itself
#  3. his own addresses (this session and every good root sign-in of DAYS days) are never dropped
set -u
MODE="${MODE:-plan}"; DAYS="${DAYS:-30}"; FLOOR="${FLOOR:-20}"; RATE="${RATE:-6}"
F="${GUARD_FILE:-/etc/anexomail/ssh-guard.nft}"; UNIT="${GUARD_UNIT:-/etc/systemd/system/anexomail-ssh-guard.service}"
NFT="${NFT:-nft}"; T="inet anexo_guard"
sshlog() { local o; o="$(journalctl -t sshd -t sshd-session -t sshd-auth --since "-${DAYS}d" -q -o cat 2>/dev/null)"; if [ -n "$o" ]; then printf '%s\n' "$o"; else cat /var/log/auth.log.1 /var/log/auth.log 2>/dev/null; fi; }
[ -n "${SSHLOG_FILE:-}" ] && sshlog() { cat "$SSHLOG_FILE"; }
is4() { printf '%s' "$1" | grep -qE '^([0-9]{1,3}\.){3}[0-9]{1,3}$'; }
is6() { printf '%s' "$1" | grep -qE '^[0-9a-fA-F:]+$' && printf '%s' "$1" | grep -q ':'; }
if [ "$MODE" = rollback ]; then
  $NFT delete table $T 2>/dev/null && echo "   guard table removed" || echo "   no guard table"
  if [ -e "$UNIT" ]; then systemctl disable -q "$(basename "$UNIT")" 2>/dev/null; rm -f "$UNIT"; systemctl daemon-reload 2>/dev/null; fi
  rm -f "$F"; echo "DONE: rollback."; exit 0
fi
command -v "$NFT" >/dev/null 2>&1 || { echo "STOP: no nft on this server; nothing changed"; exit 2; }
LOG="$(sshlog)"
me="$(printf '%s' "${SSH_CONNECTION:-}" | awk '{print $1}')"
good="$( { printf '%s\n' "$LOG" | grep -oE 'Accepted [a-z/-]+ for [^ ]+ from [0-9a-fA-F.:]+' | awk '{print $NF}'; printf '%s\n' "$me"; } | grep . | sort -u)"
bad="$(printf '%s\n' "$LOG" | grep -E 'Failed password|Invalid user|Connection closed by (authenticating|invalid) user' | grep -oE 'from [0-9a-fA-F.:]+ port' | awk '{print $2}' | sort | uniq -c | awk -v f="$FLOOR" '$1>=f{print $2}')"
ok4=""; ok6=""; for a in $good; do if is4 "$a"; then ok4="$ok4${ok4:+, }$a"; elif is6 "$a"; then ok6="$ok6${ok6:+, }$a"; fi; done
b4=""; b6=""; nb=0
for a in $bad; do printf '%s\n' "$good" | grep -qxF "$a" && continue
  if is4 "$a"; then b4="$b4${b4:+, }$a timeout 30d"; nb=$((nb+1)); elif is6 "$a"; then b6="$b6${b6:+, }$a timeout 30d"; nb=$((nb+1)); fi; done
echo "== ROOT-12 sign-in guard (kernel firewall, port 22 only)"
echo "   his own addresses, never dropped: $(printf '%s\n' "$good" | grep -c .)   (this session: ${me:-not an ssh session})"
echo "   known attackers ($FLOOR or more failed tries in $DAYS days, no good sign-in): $nb, dropped 30 days"
echo "   new attackers: more than $RATE new connections a minute from one address = dropped 24 hours"
TMP="$(mktemp)"; trap 'rm -f "$TMP"' EXIT
{ echo "table $T {"
  echo "  set ok4 { type ipv4_addr; ${ok4:+elements = { $ok4 \}} }"
  echo "  set ok6 { type ipv6_addr; ${ok6:+elements = { $ok6 \}} }"
  echo "  set ban4 { type ipv4_addr; flags timeout; size 65535; ${b4:+elements = { $b4 \}} }"
  echo "  set ban6 { type ipv6_addr; flags timeout; size 65535; ${b6:+elements = { $b6 \}} }"
  echo "  set try4 { type ipv4_addr; flags dynamic,timeout; size 65535; timeout 10m; }"
  echo "  set try6 { type ipv6_addr; flags dynamic,timeout; size 65535; timeout 10m; }"
  echo "  chain guard {"
  echo "    type filter hook input priority -150; policy accept;"
  echo "    tcp dport 22 ip saddr @ok4 accept"
  echo "    tcp dport 22 ip6 saddr @ok6 accept"
  echo "    tcp dport 22 ip saddr @ban4 counter drop"
  echo "    tcp dport 22 ip6 saddr @ban6 counter drop"
  echo "    tcp dport 22 ct state new add @try4 { ip saddr limit rate over $RATE/minute burst $RATE packets } add @ban4 { ip saddr timeout 24h } counter drop"
  echo "    tcp dport 22 ct state new add @try6 { ip6 saddr limit rate over $RATE/minute burst $RATE packets } add @ban6 { ip6 saddr timeout 24h } counter drop"
  echo "  }"
  echo "}"; } > "$TMP"
if ! $NFT -c -f "$TMP" 2>/tmp/.guard.err; then echo "STOP: the kernel refused the rules in a dry check; nothing changed: $(head -2 /tmp/.guard.err | tr '\n' ' ')"; rm -f /tmp/.guard.err; exit 3; fi
rm -f /tmp/.guard.err; echo "   dry check of the rules by the kernel tool: OK"
if [ "$MODE" != apply ]; then echo "PLAN only: nothing changed. MODE=apply puts it on."; exit 0; fi
if [ -z "$me" ]; then echo "STOP: this is not an ssh session, so his own address is not known; nothing changed"; exit 4; fi
mkdir -p "$(dirname "$F")"; { echo "#!/usr/sbin/nft -f"; echo "add table $T"; echo "delete table $T"; cat "$TMP"; } > "$F.new"; chmod 600 "$F.new"
if ! $NFT -f "$F.new"; then rm -f "$F.new"; echo "STOP: the rules did not load; nothing changed"; exit 5; fi
mv "$F.new" "$F"
if $NFT list set $T ok4 2>/dev/null | grep -qF "$me" || $NFT list set $T ok6 2>/dev/null | grep -qF "$me"; then echo "   PROOF guard: his own address is on the never-dropped list"; else $NFT delete table $T; rm -f "$F"; echo "!! his own address was not on the list; guard removed again"; exit 6; fi
if command -v systemctl >/dev/null 2>&1; then printf '[Unit]\nDescription=Anexomail sign-in guard (nftables, port 22)\nAfter=network-pre.target\n[Service]\nType=oneshot\nRemainAfterExit=yes\nExecStart=%s -f %s\n[Install]\nWantedBy=multi-user.target\n' "$(command -v "$NFT")" "$F" > "$UNIT"; systemctl daemon-reload 2>/dev/null; systemctl enable -q "$(basename "$UNIT")" 2>/dev/null && echo "   kept after a reboot (own start file)"; fi
echo "   PROOF guard: known attackers on the drop list now: $($NFT list set $T ban4 2>/dev/null | grep -oE '([0-9]{1,3}\.){3}[0-9]{1,3}' | wc -l)"
for u in 127.0.0.1:3200/rpc/health 127.0.0.1:3000/health 127.0.0.1:3100/health; do printf '   %s = %s\n' "$u" "$(curl -s -o /dev/null -m 5 -w '%{http_code}' "http://$u" 2>/dev/null)"; done
echo "   to look later: nft list table $T      to take it off: MODE=rollback"
echo "DONE: applied."
