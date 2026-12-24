#!/usr/bin/env bash
# ANEXOMAIL — mail trust (SQL E273, his 24 Dec 2026 07:39 + 07:45 words: MTA-STS for every package, DANE for Business Pro and above).
# NO new listener, NO port change. It adds ONE handle to the repo-managed catch-all site block that caddy-wkd-domains.sh made on 23 Dec (Caddy's own https
# port 18443, certificates on demand, the engine's tls-ask decides): requests for mta-sts.<domain>/.well-known/mta-sts.txt go to the engine (127.0.0.1:3200),
# which serves the policy only for a verified company domain whose package includes it (the engine's tls-ask also says yes for mta-sts.<domain> only then).
# RFC 8461 3.3: a sending server fetches the policy over HTTPS from mta-sts.<domain> and follows NO redirect, so the handle answers directly.
#   plan (default): MODE unset  ->  shows the change, changes nothing
#   MODE=apply                  ->  backup -> change -> caddy validate -> reload -> tests -> rollback on any failure
set -uo pipefail
MODE="${MODE:-plan}"; CF="${CADDYFILE:-/etc/caddy/Caddyfile}"
[ -f "$CF" ] || { echo "FAIL: $CF nahi mili"; exit 2; }
STAMP="$(date +%Y%m%d-%H%M%S)"; BAK="$CF.bak.mtasts-$STAMP"
T="$(mktemp)"; trap 'rm -f "$T"' EXIT
python3 -I - "$CF" "$T" <<'PY'
import sys
s = open(sys.argv[1]).read()
MARK = "# WKD company domains (AW-PQC N5)"
HANDLE_MARK = "@mtasts"
OLD_HOST = "\t\thost mta-sts.*\n"
if MARK not in s:
    print("STOP: the repo-managed catch-all block (caddy-wkd-domains.sh, 23 Dec) is not in the Caddyfile; run that line first"); sys.exit(4)
if HANDLE_MARK in s:
    # 24 Dec 2026 09:30 (his paste: Caddy loopback 404): Caddy's host wildcard stands for ONE label, so "mta-sts.*" never matched mta-sts.anexomail.com.
    # The path alone is enough here: the engine itself serves the policy only for a Host mta-sts.<allowed domain> (policy_host_domain + the database rule).
    if OLD_HOST in s:
        s = s.replace(OLD_HOST, "", 1); open(sys.argv[2], "w").write(s); print("FIX host matcher"); sys.exit(0)
    print("SAME"); open(sys.argv[2], "w").write(s); sys.exit(0)
i = s.index(MARK)
anchor = "\t@wkd path /.well-known/openpgpkey/*\n"
j = s.find(anchor, i)
if j < 0:
    print("STOP: the @wkd line of the catch-all block was not found"); sys.exit(4)
add = ("\t# mail trust (SQL E273): the MTA-STS policy of a verified company domain; the engine decides, no redirect (RFC 8461 3.3)\n"
       "\t@mtasts {\n\t\tpath /.well-known/mta-sts.txt\n\t}\n"
       "\thandle @mtasts {\n\t\tlog_skip\n\t\treverse_proxy 127.0.0.1:3200\n\t}\n")
s = s[:j] + add + s[j:]
open(sys.argv[2], "w").write(s)
print("INSERT")
PY
rc=$?; [ $rc -eq 0 ] || exit 3
if cmp -s "$CF" "$T"; then echo "SAME"; echo "Pehle se laga hai. Kuch nahi badla."; exit 0; fi
echo "==> PLAN (Caddyfile farq):"; diff <(cat "$CF") "$T" | sed 's/^/    /'
TT="$(dirname "$CF")/.Caddyfile.mtasts-try.$$"; cp "$T" "$TT"
if caddy validate --config "$TT" --adapter caddyfile >/tmp/caddy-validate.$$ 2>&1; then rm -f "$TT" /tmp/caddy-validate.$$; echo "==> naya config validate OK (copy par)"
else rm -f "$TT"; echo "!! naya config validate FAIL — kuch nahi badla:"; grep -v '^$' /tmp/caddy-validate.$$ | tail -8 | cut -c1-220; rm -f /tmp/caddy-validate.$$; exit 1; fi
[ "$MODE" = "apply" ] || { echo; echo "Yeh sirf PLAN tha. Kuch nahi badla. Lagane ke liye: MODE=apply ..."; exit 0; }
cp -p "$CF" "$BAK"
rollback() { echo "!!! ROLLBACK: $1"; cp -p "$BAK" "$CF"; caddy validate --config "$CF" >/dev/null 2>&1 && systemctl reload caddy; echo "    purani Caddyfile wapas. Backup: $BAK"; exit 1; }
cp "$T" "$CF"
caddy validate --config "$CF" >/dev/null 2>&1 || rollback "caddy validate fail"
systemctl reload caddy || rollback "caddy reload fail"
sleep 3
FAIL=0
M="$(curl -s -m 10 -o /dev/null -w '%{http_code}' https://anexomail.com/)"; [ "$M" = "200" ] && echo "    OK   anexomail.com => 200" || { echo "    FAIL anexomail.com => $M"; FAIL=1; }
L="$(curl -s -m 10 -o /dev/null -w '%{http_code}' -H 'Host: mta-sts.anexomail.com' http://127.0.0.1:3200/.well-known/mta-sts.txt)"; echo "    engine policy for anexomail.com => $L (200 chahiye; 404 = SQL E273 ya WEB line baqi)"
A="$(curl -s -m 10 -o /dev/null -w '%{http_code}' 'https://anexomail.com/wkd/tls-ask?domain=mta-sts.example.com')"; echo "    tls-ask from outside => $A (kabhi 200 nahi)"; [ "$A" = "200" ] && FAIL=1
[ "$FAIL" = "0" ] || rollback "post-check fail"
echo; echo "==> MTA-STS RAASTA TAYYAR. Backup: $BAK"
echo "    Rollback haath se: cp -p $BAK $CF && systemctl reload caddy"
