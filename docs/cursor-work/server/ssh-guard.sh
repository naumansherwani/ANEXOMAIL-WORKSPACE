#!/usr/bin/env bash
# ssh-guard.sh - ROOT-12: the kernel firewall drops sign-in guessers before they reach the sign-in door.
# MODE=plan (default, changes nothing) | apply | rollback.  Own nftables table inet anexo_guard, port 22 only.
# Nothing else of the firewall is touched; no port is opened or closed; no secret is read or printed.
#  1. known attackers: every address with FLOOR or more failed tries in DAYS days and no good sign-in = dropped 30 days
#  2. new attackers: more than RATE new connections a minute from one address = dropped 24 hours, by the kernel itself
#  3. his own addresses are never dropped: this session, and good sign-ins of DAYS days that lie in his own ranges (TRUSTED) and had fewer than 5 failed
#     tries (a guessed password never whitelists itself). Lines are read from their fixed places, so a crafted user name can change nothing.
#  5. the sign-in log is never cut short under a flood (the journal's rate limit is off for the sign-in service)
#  6. a small timer mails security@anexomail.com if the engine's sign-in watch stops (independent of the engine and the database)
#  4. netban4 / netban6: whole networks (/24, /64) the database decided (SQL E287, layer 3); the engine fills them, each with its own timeout
set -u
MODE="${MODE:-plan}"; DAYS="${DAYS:-30}"; FLOOR="${FLOOR:-20}"; RATE="${RATE:-6}"
TRUSTED="${TRUSTED:-182.178. 182.185. 39.37. 119.155.}"
F="${GUARD_FILE:-/etc/anexomail/ssh-guard.nft}"; UNIT="${GUARD_UNIT:-/etc/systemd/system/anexomail-ssh-guard.service}"
NFT="${NFT:-nft}"; T="inet anexo_guard"
UNITS="${UNITS_DIR:-/etc/systemd/system}"; LOGDIRS="$UNITS/ssh.service.d $UNITS/sshd.service.d"
ALIVE_SH="${ALIVE_SH:-/usr/local/sbin/anexomail-sshwatch-alive.sh}"
# sshlog DAYS: the sign-in lines, each ONCE, only from the real sshd program (journald's trusted program path; any local user can write a line NAMED
# "sshd" with logger). Fallbacks: the program name, then the log files with their prefix removed.
sshlog() { local o d="${1:-30}"; o="$(journalctl _EXE=/usr/sbin/sshd _EXE=/usr/lib/openssh/sshd-session _EXE=/usr/lib/openssh/sshd-auth --since "-${d}d" -q -o cat 2>/dev/null)"
  [ -n "$o" ] || o="$(journalctl _COMM=sshd _COMM=sshd-session _COMM=sshd-auth --since "-${d}d" -q -o cat 2>/dev/null)"
  if [ -n "$o" ]; then printf '%s\n' "$o"; else cat /var/log/auth.log.1 /var/log/auth.log 2>/dev/null | sed -nE 's/^[^]]*sshd(-session|-auth)?\[[0-9]+\]: //p'; fi; }
[ -n "${SSHLOG_FILE:-}" ] && sshlog() { cat "$SSHLOG_FILE"; }
is4() { printf '%s' "$1" | grep -qE '^([0-9]{1,3}\.){3}[0-9]{1,3}$'; }
is6() { printf '%s' "$1" | grep -qE '^[0-9a-fA-F:]+$' && printf '%s' "$1" | grep -q ':'; }
if [ "$MODE" = rollback ]; then
  $NFT delete table $T 2>/dev/null && echo "   guard table removed" || echo "   no guard table"
  if [ -e "$UNIT" ]; then systemctl disable -q "$(basename "$UNIT")" 2>/dev/null; rm -f "$UNIT"; systemctl daemon-reload 2>/dev/null; fi
  for x in $LOGDIRS; do rm -f "$x/anexomail-log.conf"; done
  systemctl disable -q --now anexomail-sshwatch-alive.timer 2>/dev/null; rm -f "$UNITS/anexomail-sshwatch-alive.timer" "$UNITS/anexomail-sshwatch-alive.service" "$ALIVE_SH"
  systemctl daemon-reload 2>/dev/null
  rm -f "$F"; echo "DONE: rollback."; exit 0
fi
command -v "$NFT" >/dev/null 2>&1 || { echo "STOP: no nft on this server; nothing changed"; exit 2; }
LOG="$(sshlog "$DAYS")"
me="$(printf '%s' "${SSH_CONNECTION:-}" | awk '{print $1}')"
# failed tries per address: the address is taken from the END of the line, never from the first "from" (a user name can hold any words)
tries="$(printf '%s\n' "$LOG" | grep -E '^(Failed (password|none|keyboard-interactive/pam) for |Invalid user )' \
  | sed -nE 's/.* from ([0-9a-fA-F.:]+) port [0-9]+( ssh2)?( \[preauth\])?$/\1/p' | sort | uniq -c)"
# a good sign-in: the address is at its fixed place from the FRONT ("Accepted METHOD for USER from ADDRESS port N")
accepted="$(printf '%s\n' "$LOG" | sed -nE 's/^Accepted [a-z/-]+ for [^ ]+ from ([0-9a-fA-F.:]+) port [0-9]+( .*)?$/\1/p' | sort -u)"
mine() { local p; for p in $TRUSTED; do case "$1" in "$p"*) return 0 ;; esac; done; return 1; }
good="$( { for a in $accepted; do mine "$a" || continue
             n="$(printf '%s\n' "$tries" | awk -v a="$a" '$2==a{print $1}')"; [ "${n:-0}" -lt 5 ] && printf '%s\n' "$a"; done; printf '%s\n' "$me"; } | grep . | sort -u)"
bad="$(printf '%s\n' "$tries" | awk -v f="$FLOOR" '$1>=f{print $2}')"
ok4=""; ok6=""; for a in $good; do if is4 "$a"; then ok4="$ok4${ok4:+, }$a"; elif is6 "$a"; then ok6="$ok6${ok6:+, }$a"; fi; done
b4=""; b6=""; nb=0
for a in $bad; do printf '%s\n' "$good" | grep -qxF "$a" && continue
  if is4 "$a"; then b4="$b4${b4:+, }$a timeout 30d"; nb=$((nb+1)); elif is6 "$a"; then b6="$b6${b6:+, }$a timeout 30d"; nb=$((nb+1)); fi; done
echo "== ROOT-12 sign-in guard (kernel firewall, port 22 only)"
echo "   his own addresses, never dropped: $(printf '%s\n' "$good" | grep -c .)   (this session: ${me:-not an ssh session})"
echo "   known attackers ($FLOOR or more failed tries in $DAYS days, not one of his own): $nb, dropped 30 days"
echo "   new attackers: more than $RATE new connections a minute from one address = dropped 24 hours"
TMP="$(mktemp)"; trap 'rm -f "$TMP"' EXIT
{ echo "table $T {"
  echo "  set ok4 { type ipv4_addr; ${ok4:+elements = { $ok4 \}} }"
  echo "  set ok6 { type ipv6_addr; ${ok6:+elements = { $ok6 \}} }"
  echo "  set ban4 { type ipv4_addr; flags timeout; size 65535; ${b4:+elements = { $b4 \}} }"
  echo "  set ban6 { type ipv6_addr; flags timeout; size 65535; ${b6:+elements = { $b6 \}} }"
  echo "  set netban4 { type ipv4_addr; flags interval,timeout; size 65535; }"
  echo "  set netban6 { type ipv6_addr; flags interval,timeout; size 65535; }"
  echo "  set try4 { type ipv4_addr; flags dynamic,timeout; size 65535; timeout 10m; }"
  echo "  set try6 { type ipv6_addr; flags dynamic,timeout; size 65535; timeout 10m; }"
  echo "  chain guard {"
  echo "    type filter hook input priority -150; policy accept;"
  echo "    tcp dport 22 ip saddr @ok4 accept"
  echo "    tcp dport 22 ip6 saddr @ok6 accept"
  echo "    tcp dport 22 ip saddr @netban4 counter drop"
  echo "    tcp dport 22 ip6 saddr @netban6 counter drop"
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
# 5. under a flood journald drops lines of a busy service, and the one good sign-in could be among them: the limit is off for the sign-in service
made=0
for s in ssh sshd; do
  systemctl cat "$s.service" >/dev/null 2>&1 || continue
  mkdir -p "$UNITS/$s.service.d" && printf '[Service]\nLogRateLimitIntervalSec=0\n' > "$UNITS/$s.service.d/anexomail-log.conf" && made=1
  systemctl daemon-reload 2>/dev/null
  if sshd -t 2>/dev/null; then systemctl try-restart "$s.service" 2>/dev/null; echo "   PROOF log: $s $(systemctl show "$s.service" -p LogRateLimitIntervalUSec 2>/dev/null) (signed-in sessions stay open)"; else echo "   !! sshd -t refused; $s not restarted, the log setting starts with its next restart"; fi
  break
done
[ "$made" = 1 ] || echo "   no sign-in service unit found; the log limit is unchanged"
# 6. the dead man: if the engine's sign-in watch stops touching its file for 15 minutes, security@ is told (once), without engine or database
mkdir -p "$(dirname "$ALIVE_SH")"
cat > "$ALIVE_SH" <<'ALIVE'
#!/bin/sh
# tells security@anexomail.com when the engine's sign-in watch stopped (K11.2 ROOT-25)
f="${ALIVE_FILE:-/var/lib/anexomail/sshwatch.alive}"; flag="$f.told"; send="${SENDMAIL:-/usr/sbin/sendmail}"
[ -e "$f" ] || exit 0
age=$(( $(date +%s) - $(stat -c %Y "$f") ))
if [ "$age" -le 900 ]; then rm -f "$flag"; exit 0; fi
[ -e "$flag" ] && exit 0
printf 'From: security@anexomail.com\nTo: security@anexomail.com\nSubject: Anexomail CRITICAL: the sign-in watch of the server stopped\nAuto-Submitted: auto-generated\n\nThe sign-in watch has not finished a round for %s minutes. The kernel guard may still be on.\nLook on the server: pm2 logs anexomail-rust --lines 50 --nostream\n' "$((age / 60))" | "$send" -t && touch "$flag"
ALIVE
chmod 700 "$ALIVE_SH"
printf '[Unit]\nDescription=Anexomail sign-in watch dead man\n[Service]\nType=oneshot\nExecStart=%s\n' "$ALIVE_SH" > "$UNITS/anexomail-sshwatch-alive.service"
printf '[Unit]\nDescription=Anexomail sign-in watch dead man, every 5 minutes\n[Timer]\nOnBootSec=15min\nOnUnitActiveSec=5min\n[Install]\nWantedBy=timers.target\n' > "$UNITS/anexomail-sshwatch-alive.timer"
systemctl daemon-reload 2>/dev/null; systemctl enable -q --now anexomail-sshwatch-alive.timer 2>/dev/null && echo "   PROOF dead man: timer on (a stopped watch is mailed to security@)"
echo "   to look later: nft list table $T      to take it off: MODE=rollback"
echo "DONE: applied."
