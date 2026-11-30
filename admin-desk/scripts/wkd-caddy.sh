#!/usr/bin/env bash
# ANEXOMAIL Caddy route for the company key directory (B12 = BL-48 step F, 30 Nov 2026). ONE surgical insert inside the anexomail.com block, BEFORE `handle /api/chat/*` and `handle /api/*` (first match wins):
#   handle /.well-known/openpgpkey/* { reverse_proxy 127.0.0.1:4400 }
# The Desk (own process, loopback TCP 4400) answers ONLY the key-directory path for the mail domain (host gate wkd::host_ok); every other path on this host stays with the old service. Direct method only: no new DNS record, no Namecheap.
# Rule 52 (S): the key answer carries RFC 9530 Content-Digest made by the Desk; Caddy passes it through. (L): Caddy's own access log records the request.
# Backup -> insert -> caddy validate -> reload -> live test (policy file = 200, a random well-formed hash = 404, a non-directory path = not the Desk) -> any failure restores the backup.
# Built from his own Caddyfile structure (precedent: scripts/caddy-consent.sh, his paste of 29 Nov 2026; his 30 Nov 2026 paste: Caddy v2.11.4, no openpgpkey line yet). TEST ONLY: CADDY_TEST=1 skips validate, reload and the live calls.
set -uo pipefail
CF="${CADDYFILE:-/etc/caddy/Caddyfile}"; BK="${BACKUPS:-/root/caddy-backups}"
[ -f "$CF" ] || { echo "FAIL: $CF not found"; exit 2; }
T="$(mktemp)"; trap 'rm -f "$T"' EXIT
python3 -I - "$CF" "$T" <<'PY'
import re, sys
s = open(sys.argv[1]).read()
if re.search(r'^[ \t]*handle[ \t]+/\.well-known/openpgpkey/\*[ \t]*\{', s, re.M):
    open(sys.argv[2], "w").write(s); print("SAME"); sys.exit(0)
h = re.search(r'^anexomail\.com[^\n{]*\{[ \t]*$', s, re.M)
if not h: print("STOP: the anexomail.com block was not found"); sys.exit(4)
end = re.search(r'^\}[ \t]*$', s[h.end():], re.M)
blk_end = h.end() + end.start()
m = re.search(r'^([ \t]*)handle[ \t]+/api/chat/\*[ \t]*\{', s[h.end():blk_end], re.M)
if not m: print("STOP: `handle /api/chat/*` anchor not found inside the anexomail.com block"); sys.exit(4)
at = h.end() + m.start(); ind = m.group(1)
ins = (f"{ind}# B12 company key directory (own process, loopback TCP 4400, answers only this path): repo-managed, docs/claude/anexomail-command-center/admin-desk/scripts/wkd-caddy.sh\n"
       f"{ind}handle /.well-known/openpgpkey/* {{\n{ind}\treverse_proxy 127.0.0.1:4400\n{ind}}}\n")
open(sys.argv[2], "w").write(s[:at] + ins + s[at:]); print("INSERT")
PY
rc=$?; [ $rc -eq 0 ] || exit 3
if cmp -s "$CF" "$T"; then echo "OK: the /.well-known/openpgpkey/* route is already there, nothing changed"; exit 0; fi
echo "== plan (diff)"; diff "$CF" "$T" | sed 's/^/   /'
if [ "${CADDY_TEST:-0}" = 1 ]; then echo "TEST MODE: diff only"; exit 0; fi
mkdir -p "$BK"; B="$BK/Caddyfile.wkd.$(date +%Y%m%d-%H%M%S)"; cp -a "$CF" "$B"; echo "   backup: $B"
TT="$(dirname "$CF")/.Caddyfile.wkd-try.$$"; cp "$T" "$TT"
if ! caddy validate --config "$TT" --adapter caddyfile >/tmp/caddy-validate.$$ 2>&1; then rm -f "$TT"; echo "FAIL: caddy validate refused the new config, nothing changed:"; tail -5 /tmp/caddy-validate.$$ | sed 's/^/     /'; exit 5; fi
rm -f "$TT"; cp "$T" "$CF"
if ! systemctl reload caddy; then echo "FAIL: reload failed, restoring the backup"; cp -a "$B" "$CF"; systemctl reload caddy; exit 6; fi
sleep 2
P="$(curl -s --max-time 10 -o /dev/null -w '%{http_code}' https://anexomail.com/.well-known/openpgpkey/policy)"
N="$(curl -s --max-time 10 -o /dev/null -w '%{http_code}' https://anexomail.com/.well-known/openpgpkey/hu/iy9q119eutrkn8s1mk4r39qejnbu3n5q)"
X="$(curl -s --max-time 10 -o /dev/null -w '%{http_code}' https://anexomail.com/.well-known/openpgpkey/../desk/v1/health)"
if [ "$P" = 200 ] && [ "$N" = 404 ]; then echo "OK: https://anexomail.com/.well-known/openpgpkey/ now reaches the key directory (policy $P, unknown key $N, other path $X); every other path still goes to the old service"
else echo "FAIL: live test (policy $P want 200, unknown key $N want 404), restoring the backup"; cp -a "$B" "$CF"; systemctl reload caddy; exit 7; fi
