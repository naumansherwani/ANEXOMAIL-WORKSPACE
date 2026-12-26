#!/usr/bin/env bash
# ANEXOMAIL: the parent company's ACME email leaves the Anexomail Caddy (server 2).
# His word (27 Dec 2026 03:28 and 03:41 PKT): "YEH NEXATECT KO NIKAL DO IS SERVER MAIN SE ... YEH ALAG PRODUCT HAI ... SERVER 1 KE CADDY
# SERVER PE AYE GA" and "MAIN IN DONO KO MIX NAHI HONE DAITA HOON IS LIYE ALAG ALAG SERVER LETA HOON".
# Facts from his read-only look (nexatect-look.sh, 27 Dec 03:41): the global Caddy email on server 2 is the nexatect address, and Caddy
# keeps a Let's Encrypt account for it beside the Anexomail account (admin@anexomail.com, account 3598646591).
# ONE change only: the global "email" line becomes admin@anexomail.com, so every new or renewed Anexomail certificate is asked for by the
# Anexomail account. NO port, NO listener, NO site block, NO header, NO key file is touched or deleted. A site block that names
# nexatect is only reported (it moves to server 1 with the backup of nexatect-keep.sh, by his word); the old ACME account folder stays
# where it is until that backup is on server 1.
# His 27 Dec 2026 04:22 word: "admin@anexomail.com kyun hai yeh mamala security se realted hai toh yeh security@anexomail.com":
# the ACME contact is now security@anexomail.com (the restricted Hub security mailbox). Allowed old emails: the nexatect address or
# admin@anexomail.com; Caddy makes a NEW Let's Encrypt account for the new email at its next certificate, so the CAA account binding
# (K2-22) waits for that new account number.
#   plan (default)  -> shows the change, changes nothing
#   MODE=apply      -> backup, change, caddy validate, per-name policy proof, reload, every name answers as before, rollback on any failure
set -uo pipefail
MODE="${MODE:-plan}"; CF="${CADDYFILE:-/etc/caddy/Caddyfile}"; NEW_EMAIL="security@anexomail.com"
[ -r "$CF" ] || { echo "FAIL: $CF nahi mili"; exit 2; }
STAMP="$(date +%Y%m%d-%H%M%S)"; BAK="$CF.bak.anexoemail-$STAMP"
T="$(mktemp)"; trap 'rm -f "$T"' EXIT
python3 -I - "$CF" "$T" "$NEW_EMAIL" <<'PY'
import re, sys
src = open(sys.argv[1]).read(); new_email = sys.argv[3]
lines = src.split("\n")

def mask(text):
    """Caddy's own token rules, line count kept (same reader as caddy-awam-top.sh): quoted text, backtick text, heredocs and comments
    become blanks; text that never closes is refused."""
    out, i, n = [], 0, len(text)
    while i < n:
        ch = text[i]
        if ch == "\n":
            out.append(ch); i += 1; continue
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
code = [re.sub(r"\{[A-Za-z0-9_.$%-][^\s{}]*\}", "", m) for m in masked]

tops, depth, start = [], 0, None
for i, c in enumerate(code):
    o, cl = c.count("{"), c.count("}")
    if depth == 0 and o: start = i
    depth += o - cl
    if depth < 0: print("STOP: the braces do not match at line %d" % (i + 1)); sys.exit(4)
    if depth == 0 and start is not None: tops.append((start, i)); start = None
if depth: print("STOP: the braces do not match at the end"); sys.exit(4)
if not tops or code[tops[0][0]].strip() != "{":
    print("STOP: the global options block was not found at the top"); sys.exit(4)
g0, g1 = tops[0]

# the email line must sit directly in the global block (depth 1), not inside a nested option
d, hit = 0, []
for i in range(g0, g1 + 1):
    if d == 1 and re.match(r"^\s*email\s+\S+\s*$", code[i]): hit.append(i)
    d += code[i].count("{") - code[i].count("}")
if len(hit) != 1:
    print("STOP: the global block has %d email lines (one is expected); nothing changed" % len(hit)); sys.exit(4)
k = hit[0]
old = re.match(r"^\s*email\s+(\S+)\s*$", lines[k]).group(1)
nx = []
for t in tops[1:]:
    j, head = t[0], code[t[0]]
    while j > 0 and code[j - 1].rstrip().endswith(","):
        j -= 1; head = code[j] + " " + head
    if "nexatect" in head.lower(): nx.append(t[0] + 1)
if nx:
    # with the email changed, a nexatect name here would ask for its certificate with the Anexomail account: that is mixing (his law)
    print("STOP: the site block(s) of line %s name nexatect; with the new email they would use the Anexomail account, which is mixing. "
          "They leave first (backup with nexatect-keep.sh, then their own step); nothing changed" % ", ".join(map(str, nx))); sys.exit(4)
if old.lower() == new_email:
    open(sys.argv[2], "w").write(src); print("SAME"); sys.exit(0)
lines[k] = re.sub(r"(email\s+)\S+", r"\g<1>" + new_email, lines[k], count=1)
open(sys.argv[2], "w").write("\n".join(lines))
print("CHANGE: global email line %d: %s -> %s" % (k + 1, old.split("@")[-1] and "***@" + old.split("@")[-1], new_email))
PY
rc=$?; [ $rc -eq 0 ] || exit 3
if cmp -s "$CF" "$T"; then echo "Pehle se laga hai. Kuch nahi badla."; exit 0; fi
echo "==> PLAN (Caddyfile farq):"; diff "$CF" "$T" | sed -E 's/[A-Za-z0-9._%+-]+@nexatect/***@nexatect/g' | cut -c1-200 | sed 's/^/    /'
TT="$(dirname "$CF")/.Caddyfile.anexoemail-try.$$"; cp "$T" "$TT"; V="$(mktemp)"
if caddy validate --config "$TT" --adapter caddyfile >"$V" 2>&1; then echo "==> naya config validate OK (copy par)"
else rm -f "$TT"; echo "!! naya config validate FAIL, kuch nahi badla:"; grep -v '^$' "$V" | tail -8 | cut -c1-220; rm -f "$V"; exit 1; fi
# Policy proof from Caddy's own JSON: every name keeps its policy byte for byte EXCEPT the email of an ACME issuer that carried the old
# global email, which must now be the Anexomail address; an issuer with its own email (the Hub) keeps it.
A0="$(mktemp)"; A1="$(mktemp)"
caddy adapt --config "$CF" --adapter caddyfile >"$A0" 2>/dev/null; caddy adapt --config "$TT" --adapter caddyfile >"$A1" 2>/dev/null; rm -f "$TT" "$V"
python3 -I - "$A0" "$A1" "$NEW_EMAIL" <<'PY2' || { rm -f "$A0" "$A1"; echo "!! policy proof FAIL, kuch nahi badla"; exit 1; }
import json, sys, copy
def pols(f):
    try: c = json.load(open(f))
    except Exception: print("   policy proof: Caddy JSON nahi mila"); sys.exit(1)
    return c.get("apps", {}).get("tls", {}).get("automation", {}).get("policies", []) or []
def per_name(f):
    out = {}
    for p in pols(f):
        body = {k: v for k, v in p.items() if k != "subjects"}
        for n in (p.get("subjects") or ["(catch-all)"]): out[n] = body
    return out
def strip(p):
    q = copy.deepcopy(p)
    for i in q.get("issuers", []): i.pop("email", None)
    return q
old = per_name(sys.argv[1]); new = per_name(sys.argv[2]); ne = sys.argv[3]; bad = 0
for n, p in sorted(new.items()):
    o = old.get(n)
    if o is None: print("   FAIL %s: new policy" % n); bad += 1; continue
    if strip(o) != strip(p): print("   FAIL %s: more than the email changed" % n); bad += 1; continue
    moved, wrong = 0, False
    for io, inew in zip(o.get("issuers", []), p.get("issuers", [])):
        eo, en = io.get("email"), inew.get("email")
        if eo == en: continue
        if ("nexatect" in (eo or "").lower() or eo == "admin@anexomail.com") and en == ne: moved += 1; continue
        wrong = True
    emails = [i.get("email") for i in p.get("issuers", []) if i.get("email")]
    if wrong: print("   FAIL %s: an issuer email changed in a way not allowed" % n); bad += 1; continue
    if any("nexatect" in e.lower() for e in emails): print("   FAIL %s: still asks with the old email" % n); bad += 1; continue
    if "nexatect" in n.lower() and moved: print("   FAIL %s: a nexatect name may never use the Anexomail account" % n); bad += 1; continue
    print("   OK   %s: %s" % (n, "email now Anexomail" if moved else "unchanged"))
for n in old:
    if n not in new: print("   FAIL %s: policy gone" % n); bad += 1
sys.exit(1 if bad else 0)
PY2
rm -f "$A0" "$A1"
[ "$MODE" = "apply" ] || { echo; echo "Yeh sirf PLAN tha. Kuch nahi badla. Lagane ke liye: MODE=apply"; exit 0; }

NAMES="${NAMES:-anexomail.com www.anexomail.com anexochat.anexomail.com commandcenteros.anexomail.com founderworkspace.anexomail.com polarpayments.anexomail.com}"
# His 27 Dec 2026 04:41 word: the founder name is HTTP/3 only (K8e, its TCP 443 closes every connection by design) and this server's curl has no
# HTTP/3, so curl can only print 000 for it. The founder road is WebTransport primary, HTTP/3 fallback (his 04:46 word): such a name is asked
# with the founder's OWN checker (anexomail-founder h3check: WebTransport session first, then HTTP/3 on every address); never 000.
H3_ONLY="${H3_ONLY:-founderworkspace.anexomail.com}"; FB="${FOUNDER_BIN:-/opt/anexomail-founder/anexomail-founder}"
name_code() {
  case " $H3_ONLY " in *" $1 "*)
    if [ -x "$FB" ] && grep -aq "h3check" "$FB" 2>/dev/null; then
      # the PRIMARY road (WebTransport) and the HTTP/3 fallback must both answer; h3check exits 0 only then
      if "$FB" h3check "$1" >/dev/null 2>&1; then echo "wt+h3:ok"; else echo "wt+h3:FAIL"; fi
    else echo "h3-only"; fi ;;
  *) curl -s -m 10 -o /dev/null -w '%{http_code}' "https://$1/" ;; esac
}
codes() { for n in $NAMES; do printf '%s=%s ' "$n" "$(name_code "$n")"; done; }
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
echo; echo "PROOF anexo email: Caddy ab naye aur renew hone wale certificate Anexomail ke account se mangega; koi certificate, key ya site block delete nahi hua. Backup: $BAK"
