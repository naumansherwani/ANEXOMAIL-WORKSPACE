#!/usr/bin/env bash
# ANEXOMAIL — AW-PQC N5 company domain path (his 23 Dec 2026 21:14 word: "SS PASTE FRESH HO CHUKA HAI, MUJHE EK LINE DO JO ADVANCE LEVEL HOGI").
# Fresh ss (his 21:14 paste): caddy *:80 + *:18443 + admin 127.0.0.1:2019, founder front *:443, awam edge 127.0.0.1:18081 + udp 444, engine 0.0.0.0:3200.
# NO new listener, NO port change. What this does (one run, backup, validate, reload, test, rollback on any fault):
#   1. Caddy global options: on_demand_tls { ask http://127.0.0.1:3200/wkd/tls-ask }  (the engine says yes ONLY for a verified Business Max domain)
#   2. ONE catch-all site block on Caddy's own https port (18443, only the awam edge talks to it): a certificate on demand for openpgpkey.<company domain>,
#      HTTP-01 on port 80 (Caddy already owns 80; the TLS-ALPN check is off because 443 belongs to the founder front), /.well-known/openpgpkey/* to the
#      engine with log_skip, everything else 404.
#   3. The awam edge certificate copy runs every 10 minutes instead of once a day, so a new company name is served by the AES-256 edge within minutes.
# The engine itself (wkd module) asks Caddy for the certificate once a company points openpgpkey.<domain> at us, then checks the public answer end to end.
#   plan (default): MODE unset  ->  shows the change, changes nothing
#   MODE=apply                  ->  backup -> change -> caddy validate -> reload -> tests -> rollback on any failure
set -uo pipefail
MODE="${MODE:-plan}"; CF="${CADDYFILE:-/etc/caddy/Caddyfile}"; CRON=/etc/cron.d/anexomail-awam-tls
[ -f "$CF" ] || { echo "FAIL: $CF nahi mili"; exit 2; }
STAMP="$(date +%Y%m%d-%H%M%S)"; BAK="$CF.bak.wkd-domains-$STAMP"
T="$(mktemp)"; trap 'rm -f "$T"' EXIT
python3 -I - "$CF" "$T" <<'PY'
import re, sys
s = open(sys.argv[1]).read()
MARK = "# WKD company domains (AW-PQC N5)"
if MARK in s and "ask http://127.0.0.1:3200/wkd/tls-ask" in s:
    print("SAME"); open(sys.argv[2], "w").write(s); sys.exit(0)
# a catch-all of somebody else is never overwritten
for m in re.finditer(r'(?m)^(https://|:18443|:443|\*)\s*\{', s):
    if MARK not in s[max(0, m.start() - 80):m.start()]:
        print("STOP: Caddyfile mein pehle se ek catch-all site block hai (" + m.group(1) + ") — haath se dekhna padega"); sys.exit(4)
# 1. global options block = the first top-level '{' at column 0 before any site
g = re.search(r'(?m)^\{[ \t]*$', s)
if not g:
    print("STOP: global options block nahi mila"); sys.exit(4)
depth, i = 0, g.start()
while i < len(s):
    if s[i] == "{": depth += 1
    elif s[i] == "}":
        depth -= 1
        if depth == 0: break
    i += 1
if depth != 0:
    print("STOP: global block band nahi hua"); sys.exit(4)
glob = s[g.start():i]
if "on_demand_tls" in glob and "/wkd/tls-ask" not in glob:
    print("STOP: on_demand_tls pehle se kisi aur ask ke saath hai"); sys.exit(4)
ins_g = "" if "/wkd/tls-ask" in glob else "\t# key directory of company domains: the engine says yes only for a verified Business Max domain\n\ton_demand_tls {\n\t\task http://127.0.0.1:3200/wkd/tls-ask\n\t}\n"
s = s[:i] + ins_g + s[i:]
site = ("\n" + MARK + " — repo-managed: docs/cursor-work/server/caddy-wkd-domains.sh\n"
        "https:// {\n"
        "\ttls {\n\t\ton_demand\n\t\tissuer acme {\n\t\t\tdisable_tlsalpn_challenge\n\t\t}\n\t}\n"
        "\t@wkd path /.well-known/openpgpkey/*\n"
        "\thandle @wkd {\n\t\tlog_skip\n\t\treverse_proxy 127.0.0.1:3200\n\t}\n"
        "\thandle {\n\t\trespond 404\n\t}\n"
        "}\n")
if MARK not in s:
    s = s.rstrip("\n") + "\n" + site
open(sys.argv[2], "w").write(s)
print("INSERT")
PY
rc=$?; [ $rc -eq 0 ] || exit 3
CRON_NOW="$(grep -v '^#' "$CRON" 2>/dev/null | head -1)"
CRON_WANT='*/10 * * * * root /usr/local/sbin/anexomail-awam-certs-sync'
if cmp -s "$CF" "$T" && [ "$CRON_NOW" = "$CRON_WANT" ]; then echo "SAME"; echo "Pehle se laga hai (company domain raasta + 10 minute copy). Kuch nahi badla."; exit 0; fi
echo "==> PLAN (Caddyfile farq):"; diff <(cat "$CF") "$T" | sed 's/^/    /'
echo "==> PLAN (edge certificate copy): \"$CRON_NOW\"  ->  \"$CRON_WANT\""
if caddy validate --config "$CF" >/dev/null 2>&1; then BASE=ok; else BASE=fail; fi
echo "==> asli Caddyfile validate: $BASE"
TT="$(dirname "$CF")/.Caddyfile.wkd-domains-try.$$"; cp "$T" "$TT"
if caddy validate --config "$TT" --adapter caddyfile >/tmp/caddy-validate.$$ 2>&1; then rm -f "$TT" /tmp/caddy-validate.$$; echo "==> naya config validate OK (copy par)"
else rm -f "$TT"; echo "!! naya config validate FAIL — kuch nahi badla:"; grep -v '^$' /tmp/caddy-validate.$$ | tail -8 | cut -c1-220; rm -f /tmp/caddy-validate.$$; exit 1; fi
[ "$MODE" = "apply" ] || { echo; echo "Yeh sirf PLAN tha. Kuch nahi badla. Lagane ke liye: MODE=apply ..."; exit 0; }
cp -p "$CF" "$BAK"; [ -f "$CRON" ] && cp -p "$CRON" "$CRON.bak.$STAMP"
rollback() { echo "!!! ROLLBACK: $1"; cp -p "$BAK" "$CF"; [ -f "$CRON.bak.$STAMP" ] && cp -p "$CRON.bak.$STAMP" "$CRON"; caddy validate --config "$CF" >/dev/null 2>&1 && systemctl reload caddy; echo "    purani Caddyfile wapas. Backup: $BAK"; exit 1; }
cp "$T" "$CF"
caddy validate --config "$CF" >/dev/null 2>&1 || rollback "caddy validate fail"
systemctl reload caddy || rollback "caddy reload fail"
printf '%s\n' '# copy of the awam certificates for the awam edge every 10 minutes (company openpgpkey names arrive on demand; the edge re-reads every 10 minutes)' "$CRON_WANT" >"$CRON"
sleep 3
FAIL=0
M="$(curl -s -m 10 -o /dev/null -w '%{http_code}' https://anexomail.com/)"; [ "$M" = "200" ] && echo "    OK   anexomail.com => 200" || { echo "    FAIL anexomail.com => $M"; FAIL=1; }
P="$(curl -s -m 10 -o /dev/null -w '%{http_code}' https://anexomail.com/.well-known/openpgpkey/policy)"; echo "    policy => $P"; case "$P" in 200|404) ;; *) FAIL=1;; esac
R="$(curl -sk -m 15 -o /dev/null -w '%{http_code}' --resolve openpgpkey.random-not-ours.example:18443:127.0.0.1 https://openpgpkey.random-not-ours.example:18443/ 2>/dev/null)"
echo "    a name that is not ours => ${R:-000} (000 chahiye: Caddy koi certificate nahi banata)"; [ "${R:-000}" = "000" ] || FAIL=1
A="$(curl -s -m 10 -o /dev/null -w '%{http_code}' 'https://anexomail.com/wkd/tls-ask?domain=openpgpkey.example.com')"; echo "    tls-ask from outside => $A (kabhi 200 nahi)"; [ "$A" = "200" ] && FAIL=1
[ "$FAIL" = "0" ] || rollback "post-check fail"
/usr/local/sbin/anexomail-awam-certs-sync >/dev/null 2>&1 || true
echo; echo "==> COMPANY DOMAIN RAASTA TAYYAR. Backup: $BAK"
echo "    Jis Max company ka openpgpkey.<domain> hamari taraf hoga, engine 10 minute ke andar certificate mangwa kar Key directory screen par Ready dikhaye ga."
echo "    Rollback haath se: cp -p $BAK $CF && systemctl reload caddy"
