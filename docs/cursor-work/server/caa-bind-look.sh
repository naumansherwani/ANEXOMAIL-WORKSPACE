#!/usr/bin/env bash
# caa-bind-look.sh  READ ONLY. K2-22 (CAA accounturi + validationmethods, RFC 8657).
# SIDE: AWAM, every package. Phase P7 K11.2.
# His 27 Dec 03:15 word: a read-only look first, then the change from its facts.
# Why: a CAA bound to one Let's Encrypt account refuses every other account. If Caddy
# would make a NEW account (other storage folder, other email), every certificate
# renewal would stop. So before binding, this prints, without changing anything:
#   1. which user and storage folder the running Caddy really uses
#   2. every ACME account in every Caddy storage, with its account number and contact
#      (the user part of an address is hidden), and which one matches the global email
#   3. which challenge types Caddy used in its recent log (for validationmethods)
#   4. the live CAA records through three resolvers
# Nothing is written, moved, restarted or deleted.
set -u
# Anexomail's own role addresses are shown (his 04:22 word made security@ the ACME contact); every other address keeps its user part hidden.
hide() { sed -E 's/(admin|security)@anexomail\.com/ANX_\1_ANX/g; s/[A-Za-z0-9._%+-]+@/***@/g; s/ANX_(admin|security)_ANX/\1@anexomail.com/g'; }

echo "== 1. the running Caddy"
PID="$(pgrep -xo caddy 2>/dev/null || true)"
if [ -z "$PID" ]; then echo "   caddy is not running"; else
  U="$(ps -o user= -p "$PID" 2>/dev/null | tr -d ' ')"
  echo "   pid $PID user ${U:-?}"
  E="$(tr '\0' '\n' < /proc/$PID/environ 2>/dev/null | grep -E '^(HOME|XDG_DATA_HOME|XDG_CONFIG_HOME)=' | tr '\n' ' ')"
  echo "   environment: ${E:-not readable}"
  H="$(tr '\0' '\n' < /proc/$PID/environ 2>/dev/null | sed -n 's/^HOME=//p')"
  X="$(tr '\0' '\n' < /proc/$PID/environ 2>/dev/null | sed -n 's/^XDG_DATA_HOME=//p')"
  ACTIVE="${X:-${H:-/nonexistent}/.local/share}/caddy"
  echo "   storage Caddy uses: $ACTIVE $( [ -d "$ACTIVE" ] && echo '(exists)' || echo '(NOT FOUND)')"
fi
CF=/etc/caddy/Caddyfile
GE="$(grep -nE '^\s*email\s' "$CF" 2>/dev/null | head -3)"
echo "   email lines in the Caddyfile: $(printf '%s' "$GE" | hide | tr '\n' ' ')"
grep -nE '^\s*storage\b' "$CF" 2>/dev/null | sed 's/^/   storage line: /' || true

echo "== 2. ACME accounts in every Caddy storage"
for base in /var/lib/caddy/.local/share/caddy /root/.local/share/caddy /home/caddy/.local/share/caddy ${ACTIVE:-}; do
  [ -d "$base/acme" ] || continue
  mark=""; [ "$base" = "${ACTIVE:-x}" ] && mark=" (USED BY CADDY)"
  echo "   storage $base$mark"
  for d in "$base"/acme/*/users/*/; do
    [ -d "$d" ] || continue
    ca="$(echo "$d" | sed -E 's#.*/acme/([^/]+)/users/.*#\1#')"
    who="$(basename "$d" | hide)"
    j="$(ls "$d"*.json 2>/dev/null | head -1)"
    acct="$( [ -n "$j" ] && grep -oE '"location"\s*:\s*"[^"]+"' "$j" | sed -E 's/.*"(https[^"]+)"/\1/')"
    echo "     $ca | folder $who | ${acct:-no account url}"
  done
done
echo "   (the account whose folder is admin@anexomail.com in the storage USED BY CADDY is the one to bind)"

echo "== 3. challenge types in the recent Caddy log"
J="$(journalctl -u caddy --since '-60 days' --no-pager 2>/dev/null)"
if [ -n "$J" ]; then
  printf '%s\n' "$J" | grep -oE '"challenge_type":"[^"]+"' | sort | uniq -c | sed 's/^/   /'
  printf '%s\n' "$J" | grep -oE 'acct/[0-9]+' | sort | uniq -c | sed 's/^/   account seen in the log: /'
  printf '%s\n' "$J" | grep -ciE 'certificate obtained successfully' | sed 's/^/   certificates obtained in 60 days: /'
else echo "   no caddy journal readable"; fi

echo "== 4. live CAA of anexomail.com"
for r in 1.1.1.1 9.9.9.9 ""; do
  a="$(dig +short CAA anexomail.com ${r:+@$r} 2>/dev/null | tr '\n' ' ')"
  echo "   ${r:-server resolver}: ${a:-none}"
done
echo "== done (nothing changed on the server)"
