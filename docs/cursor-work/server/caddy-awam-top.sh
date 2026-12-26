#!/usr/bin/env bash
# ANEXOMAIL K11.2 K2-25, K2-19, K2-23 (his 27 Dec 2026 01:36 word "MERE NUMBER TOP PE LEKE JAO"; 01:24 word "SAB SE LATEST WALA CHAIYE HAI. HAAN HAI MERI").
# Written from HIS certificate look of 27 Dec 2026 (Caddy v2.11.4, no key_type line, one "issuer acme {" block, six headers MISSING on anexomail.com).
# NO port, NO listener, NO route changes. Three things only:
#   1. web security headers on the anexomail.com site, each one ONLY when the answer has none of its own ("?" = set if missing), so the founder pages
#      that travel under the same name keep their own stricter headers;
#   2. new certificate keys are ECDSA P-384 (key_type p384);
#   3. new certificates use the Let's Encrypt profile tlsserver (45 days). PROFILE=shortlived (160 hours) comes after the alert watch K2-24 is live:
#      with a six day certificate a silent renewal fault would close the site in two days, and HSTS lets nobody click past it.
# Certificates in use stay until Caddy renews them by itself; nothing is deleted and nothing is asked for early.
#   plan (default)  -> shows the change, changes nothing
#   MODE=apply      -> backup, change, caddy validate, reload, checks against the state before, rollback on any failure
set -uo pipefail
MODE="${MODE:-plan}"; CF="${CADDYFILE:-/etc/caddy/Caddyfile}"; PROFILE="${PROFILE:-tlsserver}"
case "$PROFILE" in classic|tlsserver|shortlived) ;; *) echo "FAIL: unknown profile"; exit 2;; esac
[ -r "$CF" ] || { echo "FAIL: $CF nahi mili"; exit 2; }
STAMP="$(date +%Y%m%d-%H%M%S)"; BAK="$CF.bak.awamtop-$STAMP"
T="$(mktemp)"; trap 'rm -f "$T"' EXIT
python3 -I - "$CF" "$T" "$PROFILE" <<'PY'
import re, sys
src = open(sys.argv[1]).read(); profile = sys.argv[3]
MARK = "# awam security headers (K2-25)"
lines = src.split("\n")

def mask(text):
    """Caddy's own token rules, line count kept: quoted text ("..." and backtick text, which may run over lines), heredoc bodies
    (<<MARKER ... MARKER, Caddy v2.7+) and comments become blanks, so only real block braces and directive words stay.
    A heredoc or backtick text that never closes is refused (Caddy itself refuses it)."""
    out, i, n, line_start = [], 0, len(text), True
    while i < n:
        ch = text[i]
        if ch == "\n":
            out.append(ch); i += 1; line_start = True; continue
        prev_ws = i == 0 or text[i - 1] in " \t\n"
        if ch == "#" and prev_ws:
            while i < n and text[i] != "\n": i += 1
            continue
        if ch == '"':
            j = i + 1
            while j < n and text[j] != '"':
                j += 2 if text[j] == "\\" else 1
            if j >= n: raise SystemExit("STOP: a quoted text never closes; nothing changed")
            out.append('""' + "\n" * text.count("\n", i, j)); i = j + 1; continue
        if ch == "`":
            j = text.find("`", i + 1)
            if j < 0: raise SystemExit("STOP: a backtick text never closes; nothing changed")
            out.append('""' + "\n" * text.count("\n", i, j)); i = j + 1; continue
        m = re.match(r"<<([A-Za-z0-9_]+)[ \t]*\n", text[i:]) if prev_ws else None
        if m:
            marker = m.group(1); body = i + m.end()
            close = re.compile(r"^[ \t]*" + re.escape(marker) + r"(?=[ \t]|$)", re.M).search(text, body)
            if not close: raise SystemExit("STOP: a heredoc <<%s never closes; nothing changed" % marker)
            out.append('""' + "\n" * text.count("\n", i, close.end())); i = close.end(); continue
        out.append(ch); i += 1
    return "".join(out)

masked = mask(src).split("\n")
if len(masked) != len(lines):
    print("STOP: the file could not be read line for line; nothing changed"); sys.exit(4)
def code(l):
    """A masked line with placeholders removed, so only real block braces are counted."""
    return re.sub(r"\{[A-Za-z0-9_.$%-][^\s{}]*\}", "", l)
lines_code = [code(m) for m in masked]

tops, depth, start = [], 0, None          # (first line, last line) of every top-level block
for i, l in enumerate(lines):
    c = lines_code[i]; o, cl = c.count("{"), c.count("}")
    if depth == 0 and o: start = i
    depth += o - cl
    if depth < 0: print("STOP: the braces do not match at line %d" % (i + 1)); sys.exit(4)
    if depth == 0 and start is not None: tops.append((start, i)); start = None
if depth: print("STOP: the braces do not match at the end"); sys.exit(4)

glob = [b for b in tops if lines_code[b[0]].strip() == "{"]
if len(glob) != 1 or glob[0] != tops[0]:
    print("STOP: the global options block was not found at the top"); sys.exit(4)

def hosts(i):
    """Address names of the block that starts at line i (an address list may run over several lines ending in a comma)."""
    j, text = i, lines_code[i].rsplit("{", 1)[0]
    while j > 0 and lines_code[j - 1].rstrip().endswith(","):
        j -= 1; text = lines_code[j] + " " + text
    out = []
    for a in re.split(r"[,\s]+", text):
        a = re.sub(r"^https?://", "", a); a = re.sub(r"[:/].*$", "", a)
        if a: out.append(a.lower())
    return out, lines_code[i]

sites = []
for b in tops:
    if b == glob[0]: continue
    h, addr = hosts(b[0])
    if "anexomail.com" in h and "http://" not in addr: sites.append(b)
if not sites:
    print("STOP: no site block for anexomail.com was found"); sys.exit(4)

add = {}                                   # after line n -> new lines
done = []
g0, g1 = glob[0]
gtext = "\n".join(lines_code[g0:g1 + 1])
if re.search(r"^\s*key_type\b", gtext, re.M):
    if not re.search(r"^\s*key_type\s+p384\b", gtext, re.M): print("STOP: another key_type is already set"); sys.exit(4)
else:
    add.setdefault(g0, []).append("\t# K2-19: new certificate keys are ECDSA P-384\n\tkey_type p384"); done.append("key_type p384")
m = re.search(r"^\s*cert_issuer\b", gtext, re.M)
if m:
    if not re.search(r"^\s*profile\s+%s\b" % profile, gtext, re.M): print("STOP: a cert_issuer is already set with another profile"); sys.exit(4)
else:
    add.setdefault(g0, []).append("\t# K2-23: Let's Encrypt only (our CAA allows no other), newest profile\n\tcert_issuer acme {\n\t\tprofile %s\n\t}" % profile); done.append("cert_issuer profile " + profile)
for i, l in enumerate(lines):
    if i > g1 and re.match(r"^\s*issuer\s+acme\s*\{\s*$", lines_code[i]):
        d, j, inner = 1, i + 1, []
        while d and j < len(lines):
            d += lines_code[j].count("{") - lines_code[j].count("}"); inner.append(lines_code[j]); j += 1
        if not any(re.match(r"^\s*profile\b", x) for x in inner):
            ind = re.match(r"^\s*", l).group(0)
            add.setdefault(i, []).append(ind + "\tprofile " + profile); done.append("issuer block line %d profile" % (i + 1))

HEAD = """\t%s: each one only when the answer carries none of its own
\theader {
\t\t?Strict-Transport-Security "max-age=63072000; includeSubDomains"
\t\t?X-Content-Type-Options "nosniff"
\t\t?Referrer-Policy "strict-origin-when-cross-origin"
\t\t?Cross-Origin-Opener-Policy "same-origin-allow-popups"
\t\t?Permissions-Policy "accelerometer=(), bluetooth=(), browsing-topics=(), camera=(self), display-capture=(self), geolocation=(self), gyroscope=(), magnetometer=(), microphone=(self), midi=(), payment=(), publickey-credentials-create=(self), publickey-credentials-get=(self), serial=(), usb=()"
\t\t?Content-Security-Policy "base-uri 'self'; object-src 'none'; frame-ancestors 'self'; form-action 'self' https://polar.sh; upgrade-insecure-requests"
\t}""" % MARK
for b in sites:
    if MARK in "\n".join(lines[b[0]:b[1] + 1]): continue
    if b[0] == b[1]: print("STOP: the anexomail.com block is written on one line"); sys.exit(4)
    add.setdefault(b[0], []).append(HEAD); done.append("headers in the block of line %d" % (b[0] + 1))

out = []
for i, l in enumerate(lines):
    out.append(l); out += add.get(i, [])
open(sys.argv[2], "w").write("\n".join(out))
print("CHANGE: " + "; ".join(done) if done else "SAME")
PY
rc=$?; [ $rc -eq 0 ] || exit 3
if cmp -s "$CF" "$T"; then echo "Pehle se laga hai. Kuch nahi badla."; exit 0; fi
echo "==> PLAN (Caddyfile farq):"; diff "$CF" "$T" | cut -c1-200 | sed 's/^/    /'
TT="$(dirname "$CF")/.Caddyfile.awamtop-try.$$"; cp "$T" "$TT"; V="$(mktemp)"
if caddy validate --config "$TT" --adapter caddyfile >"$V" 2>&1; then rm -f "$TT" "$V"; echo "==> naya config validate OK (copy par)"
else rm -f "$TT"; echo "!! naya config validate FAIL, kuch nahi badla:"; grep -v '^$' "$V" | tail -8 | cut -c1-220; rm -f "$V"; exit 1; fi
[ "$MODE" = "apply" ] || { echo; echo "Yeh sirf PLAN tha. Kuch nahi badla. Lagane ke liye: MODE=apply"; exit 0; }

NAMES="${NAMES:-anexomail.com www.anexomail.com anexochat.anexomail.com commandcenteros.anexomail.com founderworkspace.anexomail.com polarpayments.anexomail.com}"
codes() { for n in $NAMES; do printf '%s=%s ' "$n" "$(curl -s -m 10 -o /dev/null -w '%{http_code}' "https://$n/")"; done; }
BEFORE="$(codes)"
cp -p "$CF" "$BAK" || { echo "FAIL: backup nahi bana, kuch nahi badla"; exit 1; }
rollback() { echo "!!! ROLLBACK: $1"; cp -p "$BAK" "$CF"; caddy validate --config "$CF" >/dev/null 2>&1 && systemctl reload caddy; echo "    purani Caddyfile wapas. Backup: $BAK"; exit 1; }
cat "$T" > "$CF"
caddy validate --config "$CF" >/dev/null 2>&1 || rollback "caddy validate fail"
systemctl reload caddy || rollback "caddy reload fail"
sleep 4
AFTER="$(codes)"
[ "$BEFORE" = "$AFTER" ] || { echo "    pehle: $BEFORE"; echo "    ab   : $AFTER"; rollback "ek naam ka jawab badal gaya"; }
echo "    OK   har naam ka jawab pehle jaisa: $AFTER"
H="$(curl -s -m 10 -D - -o /dev/null https://anexomail.com/ | tr -d '\r' | tr 'A-Z' 'a-z')"; FAIL=0
for k in strict-transport-security x-content-type-options referrer-policy cross-origin-opener-policy permissions-policy content-security-policy; do
  if [ "$(printf '%s\n' "$H" | grep -c "^$k:")" = "1" ]; then echo "    OK   $k"; else echo "    FAIL $k"; FAIL=1; fi
done
[ "$FAIL" = "0" ] || rollback "header nahi aaya"
echo; echo "PROOF awam top: headers 6 of 6; naye certificate P-384 aur profile $PROFILE par banenge (Caddy khud waqt par badlega). Backup: $BAK"
