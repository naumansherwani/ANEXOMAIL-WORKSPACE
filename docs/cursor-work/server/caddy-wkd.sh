#!/usr/bin/env bash
# ANEXOMAIL — AW-PQC N5 (his 23 Dec 2026 08:35 word): Business Max public key directory. Caddy mein EK chhota handle: /.well-known/openpgpkey/* -> Rust :3200 (wkd module).
# Sirf anexomail.com block ke andar (direct WKD form for name@anexomail.com). Company domains ka advanced form (openpgpkey.<domain>, on-demand certificate, ask = /wkd/tls-ask)
# global Caddy options aur 443 ke front ko chhoota hai, is liye yeh script use NAHI lagati: woh alag qadam hai, fresh ss paste aur aap ke lafz ke baad.
#   plan (default): sirf dikhata hai, kuch nahi badalta
#     git -C /opt/anexomail-web fetch -q origin main && bash <(git -C /opt/anexomail-web show origin/main:docs/cursor-work/server/caddy-wkd.sh)
#   MODE=apply: backup -> insert -> caddy validate -> reload -> test -> fail par rollback
#     MODE=apply bash <(git -C /opt/anexomail-web show origin/main:docs/cursor-work/server/caddy-wkd.sh)
# PEHLE E266 SQL + Rust (wkd module, ONE WEB line) chalayen; warna /.well-known/openpgpkey/ ka jawab 404 hi rahega (koi nuqsan nahi).
# `log_skip`: WKD ke URL mein ?l=<local part> hota hai (address ka hissa) — Caddy ke access log mein kabhi na likha jaye.
# HTTP/3 aur baqi handles ko haath nahi: sirf `handle /rpc/*` se PEHLE ek surgical insert (anexomail.com block ke andar).
set -uo pipefail
MODE="${MODE:-plan}"; CF="${CADDYFILE:-/etc/caddy/Caddyfile}"
[ -f "$CF" ] || { echo "FAIL: $CF nahi mili"; exit 2; }
STAMP="$(date +%Y%m%d-%H%M%S)"; BAK="$CF.bak.wkd-$STAMP"
T="$(mktemp)"; trap 'rm -f "$T" /tmp/caddy-validate.$$' EXIT
python3 -I - "$CF" "$T" <<'PY'
import re, sys
s = open(sys.argv[1]).read()
if "@wkd path /.well-known/openpgpkey/*" in s:
    print("SAME"); open(sys.argv[2], "w").write(s); sys.exit(0)
m = re.search(r'^([ \t]*)handle[ \t]+/rpc/\*[ \t]*\{', s, re.M)
if not m:
    print("STOP: `handle /rpc/*` anchor nahi mila — haath se dekhna padega"); sys.exit(4)
head = s[:m.start()]
hs = list(re.finditer(r'^([^\s#{][^\n{]*)\{[ \t]*$', head, re.M))
if not hs or "anexomail.com" not in hs[-1].group(1):
    print("STOP: `handle /rpc/*` anexomail.com block mein nahi lagta"); sys.exit(4)
ind = m.group(1)
ins = (f"{ind}# WKD (AW-PQC N5) — repo-managed: docs/cursor-work/server/caddy-wkd.sh\n"
       f"{ind}@wkd path /.well-known/openpgpkey/*\n"
       f"{ind}handle @wkd {{\n{ind}\tlog_skip\n{ind}\treverse_proxy 127.0.0.1:3200\n{ind}}}\n\n")
open(sys.argv[2], "w").write(s[:m.start()] + ins + s[m.start():])
print("INSERT")
PY
rc=$?; [ $rc -eq 0 ] || exit 3
if cmp -s "$CF" "$T"; then echo "Pehle se laga hai (WKD handle Caddyfile mein maujood). Kuch nahi badla."; exit 0; fi
echo "==> PLAN (farq):"; diff <(cat "$CF") "$T" | sed 's/^/    /'
# pehle ASLI Caddyfile ka validate (baseline): wo khud fail ho to qasoor meri insert ka nahi
if caddy validate --config "$CF" >/tmp/caddy-validate-base.$$ 2>&1; then BASE=ok; else BASE=fail; fi
echo "==> asli Caddyfile validate: $BASE"
# naya config ASLI folder mein (relative import/path same rahein), phir turant hata dete hain
TT="$(dirname "$CF")/.Caddyfile.wkd-try.$$"; cp "$T" "$TT"
if caddy validate --config "$TT" --adapter caddyfile >/tmp/caddy-validate.$$ 2>&1; then rm -f "$TT"; echo "==> naya config validate OK (copy par)"
else rm -f "$TT"; echo "!! naya config validate FAIL — kuch nahi badla. Caddy ki asli error:"; grep -v '^$' /tmp/caddy-validate.$$ | tail -8 | cut -c1-220
  [ "$BASE" = "fail" ] && { echo "-- asli Caddyfile ki apni error:"; tail -4 /tmp/caddy-validate-base.$$ | cut -c1-220; }
  rm -f /tmp/caddy-validate-base.$$; exit 1; fi
rm -f /tmp/caddy-validate-base.$$
[ "$MODE" = "apply" ] || { echo; echo "Yeh sirf PLAN tha. Kuch nahi badla. Lagane ke liye: MODE=apply ..."; exit 0; }
cp -p "$CF" "$BAK"; cp "$T" "$CF"
rollback() { echo "!!! ROLLBACK: $1"; cp -p "$BAK" "$CF"; caddy validate --config "$CF" >/dev/null 2>&1 && systemctl reload caddy; echo "    purani Caddyfile wapas. Backup: $BAK"; exit 1; }
caddy validate --config "$CF" >/tmp/caddy-validate.$$ 2>&1 || { tail -3 /tmp/caddy-validate.$$; rollback "caddy validate fail"; }
systemctl reload caddy || rollback "caddy reload fail"
sleep 3
FAIL=0
M="$(curl -s -m 10 -o /dev/null -w '%{http_code}' https://anexomail.com/)"; [ "$M" = "200" ] && echo "    OK   anexomail.com => 200" || { echo "    FAIL anexomail.com => $M"; FAIL=1; }
P="$(curl -s -m 10 -o /dev/null -w '%{http_code}' https://anexomail.com/.well-known/openpgpkey/policy)"; echo "    policy => $P (200 jab koi Max directory ho, warna 404; dono theek)"
case "$P" in 200|404) ;; *) FAIL=1;; esac
K="$(curl -s -m 10 -o /dev/null -w '%{http_code}' https://anexomail.com/.well-known/openpgpkey/hu/iy9q119eutrkn8s1mk4r39qejnbu3n5q)"; echo "    unknown key => $K (404 chahiye)"
[ "$K" = "404" ] || FAIL=1
A="$(curl -s -m 10 -o /dev/null -w '%{http_code}' https://anexomail.com/wkd/tls-ask?domain=openpgpkey.example.com)"; echo "    tls-ask from outside => $A (404 ya site ka page chahiye, kabhi 200 nahi)"
[ "$A" = "200" ] && FAIL=1
H3="$(curl -s -m 10 -o /dev/null --http3 -w '%{http_code}' https://anexomail.com/ 2>/dev/null || echo n/a)"; echo "    HTTP/3 => $H3 (n/a = curl mein h3 nahi, theek)"
[ "$FAIL" = "0" ] || rollback "post-check fail"
echo; echo "==> WKD CADDY TAYYAR. Backup: $BAK"
echo "    Rollback haath se: cp -p $BAK $CF && systemctl reload caddy"
