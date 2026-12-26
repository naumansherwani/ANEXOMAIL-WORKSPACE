#!/usr/bin/env bash
# READ ONLY (his 27 Dec 2026 03:15 word: "read only command do bina read only ke ... JO CODES LIKHE HAIN USE KO INTACT RAKHO").
# Looks at his Caddyfile before caddy-awam-top.sh is applied again. Nothing under /etc/caddy is written, nothing is reloaded:
# the file is COPIED to a private temp folder and every step runs on that copy only.
#   1. every top-level block: line number and its address line
#   2. lines with tls, issuer, on_demand, key_type, profile, cert_issuer, email (address user hidden), heredoc start, backtick
#   3. the plan of caddy-awam-top.sh on the COPY: the change, the real caddy validate, and the per-name certificate policy proof
set -uo pipefail
CF="${CADDYFILE:-/etc/caddy/Caddyfile}"
[ -r "$CF" ] || { echo "FAIL: $CF nahi mili"; exit 2; }
W="$(mktemp -d)"; trap 'rm -rf "$W"' EXIT
cp "$CF" "$W/Caddyfile"
echo "== 1. top-level blocks of $CF (copy, read only)"
python3 -I - "$W/Caddyfile" <<'PY'
import re, sys
lines = open(sys.argv[1]).read().split("\n")
d = 0
for i, l in enumerate(lines):
    c = re.sub(r'"(?:\\.|[^"\\])*"', '""', l); c = re.sub(r"(^|\s)#.*$", r"\1", c)
    c = re.sub(r"\{[A-Za-z0-9_.$%-][^\s{}]*\}", "", c)
    if d == 0 and "{" in c: print("   %4d: %s" % (i + 1, l.strip()[:110]))
    d += c.count("{") - c.count("}")
PY
echo "== 2. certificate lines, heredoc and backtick"
grep -nE '^\s*(tls|issuer|on_demand|key_type|profile|cert_issuer|email)\b|<<[A-Za-z0-9_]+\s*$|`' "$W/Caddyfile" | sed -E 's/(email\s+)[^@ ]+@/\1***@/' | cut -c1-140 | sed 's/^/   /'
echo "== 3. caddy-awam-top.sh PLAN on the copy (nothing on the server changes)"
S="$W/top.sh"
git -C /opt/anexomail-web show origin/main:docs/cursor-work/server/caddy-awam-top.sh > "$S" 2>/dev/null || { echo "   could not read the script from origin/main"; exit 1; }
CADDYFILE="$W/Caddyfile" bash "$S" 2>&1 | grep -vE '^\s+>' | cut -c1-170 | sed 's/^/   /'
cmp -s "$CF" "$W/Caddyfile" && echo "   the copy is unchanged after the plan (as it must be)"
echo "== done (nothing changed on the server)"
