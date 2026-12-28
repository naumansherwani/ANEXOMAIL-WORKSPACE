#!/usr/bin/env bash
# ANEXOMAIL K11.3.E (29 Dec 2026): close the last old public road, https://anexomail.com/api/consent/*.
# The consent page asks the engine now (/rpc/consent.*: WebTransport primary, HTTP/3 fallback, signed Ed25519 AND ML-DSA-65). My live look of 29 Dec 03:1x found that
# Caddy still carried the older direct route to the customer relay, so those four calls could go around the engine. This takes out exactly that ONE repo-made block.
# The address then falls to /api/* where the old server answers 410. The relay itself stays: the engine reaches it on 127.0.0.1:4420. No port, no listener, no other line changes.
#   plan (default): shows the change, changes nothing        MODE=apply: backup -> change -> caddy validate -> reload -> tests -> rollback on any failure
set -uo pipefail
MODE="${MODE:-plan}"; CF="${CADDYFILE:-/etc/caddy/Caddyfile}"
[ -f "$CF" ] || { echo "FAIL: $CF nahi mili"; exit 2; }
BAK="$CF.bak.consent-close-$(date +%Y%m%d-%H%M%S)"; T="$(mktemp)"; V="$(mktemp)"; trap 'rm -f "$T" "$V"' EXIT
python3 -I - "$CF" "$T" <<'PY'
import re, sys
s = open(sys.argv[1]).read()
if "/api/consent" not in s:
    open(sys.argv[2], "w").write(s); print("SAME"); sys.exit(0)
rx = re.compile(r"^(?:[ \t]*# Z4c-4 customer consent relay[^\n]*\n)?[ \t]*handle[ \t]+/api/consent/\*[ \t]*\{[ \t]*\n[ \t]*reverse_proxy[ \t]+127\.0\.0\.1:4420[ \t]*\n[ \t]*\}[ \t]*\n", re.M)
if len(rx.findall(s)) != 1:
    print("STOP: the /api/consent block is not the one this repo wrote; nothing changed (shown to Claude)"); sys.exit(4)
if not re.search(r"^[ \t]*handle[ \t]+/api/\*[ \t]*\{", s, re.M):
    print("STOP: no `handle /api/*` below it, so the address would not reach the closed old server; nothing changed"); sys.exit(4)
out = rx.sub("", s)
if "/api/consent" in out:
    print("STOP: another line still names /api/consent; nothing changed"); sys.exit(4)
open(sys.argv[2], "w").write(out); print("REMOVE")
PY
rc=$?; [ $rc -eq 0 ] || exit 3
if cmp -s "$CF" "$T"; then echo "Pehle se band hai. Kuch nahi badla."; exit 0; fi
echo "==> PLAN (Caddyfile farq):"; diff "$CF" "$T" | sed 's/^/    /'
TT="$(dirname "$CF")/.Caddyfile.consent-close.$$"; cp "$T" "$TT"
if caddy validate --config "$TT" --adapter caddyfile >"$V" 2>&1; then rm -f "$TT"; echo "==> naya config validate OK (copy par)"
else rm -f "$TT"; echo "!! naya config validate FAIL, kuch nahi badla:"; grep -v '^$' "$V" | tail -6 | cut -c1-220; exit 1; fi
[ "$MODE" = apply ] || { echo; echo "Yeh sirf PLAN tha. Kuch nahi badla."; exit 0; }
code() { curl -s -m 10 -o /dev/null -w '%{http_code}' "$@"; }
# the engine must carry the consent doors first, else the page would lose its only road
E0="$(code -X POST -H 'content-type: application/json' -d '{}' https://anexomail.com/rpc/consent.inbox)"
[ "$E0" = 401 ] || { echo "STOP: the engine's consent door answers $E0 (401 chahiye): pehle WEB line. Kuch nahi badla."; exit 1; }
cp -p "$CF" "$BAK" || exit 1
rollback() { echo "!!! ROLLBACK: $1"; cp -p "$BAK" "$CF"; systemctl reload caddy; echo "    purani Caddyfile wapas. Backup: $BAK"; exit 1; }
cp "$T" "$CF"
caddy validate --config "$CF" --adapter caddyfile >/dev/null 2>&1 || rollback "caddy validate fail"
systemctl reload caddy || rollback "caddy reload fail"
sleep 3
O="$(code -X POST -H 'content-type: application/json' -d '{}' https://anexomail.com/api/consent/inbox)"; G="$(code -X POST -H 'content-type: application/json' -d '{}' https://anexomail.com/rpc/consent.inbox)"; M="$(code https://anexomail.com/)"
[ "$O" = 410 ] && [ "$G" = 401 ] && [ "$M" = 200 ] || rollback "old address $O (410 chahiye), engine door $G (401), site $M (200)"
echo "    PROOF consent road: old address 410 (closed), engine door 401 without a sign-in, site 200. Backup: $BAK"
