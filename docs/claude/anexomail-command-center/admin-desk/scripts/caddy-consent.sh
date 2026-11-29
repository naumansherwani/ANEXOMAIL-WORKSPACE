#!/usr/bin/env bash
# ANEXOMAIL Caddy route for the customer relay (B13 Z4c-4, 29 Nov 2026). ONE surgical insert inside the anexomail.com block, BEFORE `handle /api/chat/*` and `handle /api/*` (first match wins):
#   handle /api/consent/* { reverse_proxy 127.0.0.1:4420 }
# Backup -> insert -> caddy validate -> reload -> live test (a call without a session must be answered by the relay: 401 not_signed_in) -> any failure restores the backup. Nothing else in the Caddyfile is touched (Bun /api/*, /rpc, HTTP/3, every other host stay as they are).
# Built from his own Caddyfile paste of 29 Nov 2026 21:35 PKT (lines 18-66). TEST ONLY: CADDY_TEST=1 skips validate, reload and the live call.
set -uo pipefail
CF="${CADDYFILE:-/etc/caddy/Caddyfile}"; BK="${BACKUPS:-/root/caddy-backups}"
[ -f "$CF" ] || { echo "FAIL: $CF not found"; exit 2; }
T="$(mktemp)"; trap 'rm -f "$T"' EXIT
python3 -I - "$CF" "$T" <<'PY'
import re, sys
s = open(sys.argv[1]).read()
if re.search(r'^[ \t]*handle[ \t]+/api/consent/\*[ \t]*\{', s, re.M):
    open(sys.argv[2], "w").write(s); print("SAME"); sys.exit(0)
# the anexomail.com site block: from its header to the next top-level closing brace
h = re.search(r'^anexomail\.com[^\n{]*\{[ \t]*$', s, re.M)
if not h: print("STOP: the anexomail.com block was not found"); sys.exit(4)
end = re.search(r'^\}[ \t]*$', s[h.end():], re.M)
blk_end = h.end() + end.start()
m = re.search(r'^([ \t]*)handle[ \t]+/api/chat/\*[ \t]*\{', s[h.end():blk_end], re.M)
if not m: print("STOP: `handle /api/chat/*` anchor not found inside the anexomail.com block"); sys.exit(4)
at = h.end() + m.start(); ind = m.group(1)
ins = (f"{ind}# Z4c-4 customer consent relay (own process, loopback TCP 4420): repo-managed, docs/claude/anexomail-command-center/admin-desk/scripts/caddy-consent.sh\n"
       f"{ind}handle /api/consent/* {{\n{ind}\treverse_proxy 127.0.0.1:4420\n{ind}}}\n")
open(sys.argv[2], "w").write(s[:at] + ins + s[at:]); print("INSERT")
PY
rc=$?; [ $rc -eq 0 ] || exit 3
if cmp -s "$CF" "$T"; then echo "OK: the /api/consent/* route is already there, nothing changed"; exit 0; fi
echo "== plan (diff)"; diff "$CF" "$T" | sed 's/^/   /'
if [ "${CADDY_TEST:-0}" = 1 ]; then echo "TEST MODE: diff only"; exit 0; fi
mkdir -p "$BK"; B="$BK/Caddyfile.consent.$(date +%Y%m%d-%H%M%S)"; cp -a "$CF" "$B"; echo "   backup: $B"
TT="$(dirname "$CF")/.Caddyfile.consent-try.$$"; cp "$T" "$TT"
if ! caddy validate --config "$TT" --adapter caddyfile >/tmp/caddy-validate.$$ 2>&1; then rm -f "$TT"; echo "FAIL: caddy validate refused the new config, nothing changed:"; tail -5 /tmp/caddy-validate.$$ | sed 's/^/     /'; exit 5; fi
rm -f "$TT"; cp "$T" "$CF"
if ! systemctl reload caddy; then echo "FAIL: reload failed, restoring the backup"; cp -a "$B" "$CF"; systemctl reload caddy; exit 6; fi
sleep 2
CODE="$(curl -s --max-time 10 -o /tmp/consent-probe.$$ -w '%{http_code}' -X POST https://anexomail.com/api/consent/inbox -H 'content-type: application/json' -d '{}')"; BODY="$(cat /tmp/consent-probe.$$ 2>/dev/null)"; rm -f /tmp/consent-probe.$$
if [ "$CODE" = 401 ] && echo "$BODY" | grep -q not_signed_in; then echo "OK: https://anexomail.com/api/consent/* now reaches the relay (401 not_signed_in without a session); every other /api/* still goes to the old service"
else echo "FAIL: live test (got $CODE), restoring the backup"; cp -a "$B" "$CF"; systemctl reload caddy; exit 7; fi
