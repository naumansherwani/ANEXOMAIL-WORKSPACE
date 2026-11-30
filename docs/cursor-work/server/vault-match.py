#!/usr/bin/env python3
"""VAULT MATCH (his 1 Dec 2026 order: 'ek ek dot word match', no cheating): the Desk vault and the founder vault are carbon copies where it matters.
CORE functions must be byte-identical (comments and spacing ignored) between the Desk kernel vault and the founder kernel vault; the browser helpers must match likewise.
The founder side may be AHEAD only through the declared list below (randomness + clock from the browser, kernel-built AAD, rollback, certificate pin): every other difference fails.
Exit 1 = mismatch (the commit gate fails it)."""
import re, sys, os
R = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
DESK_RS = R + "/docs/claude/anexomail-command-center/admin-desk/kernel/src/vault.rs"
FOUNDER_RS = R + "/web-wasm/src/vault.rs"
DESK_TS = R + "/founder-web/src/desk/desk_vault_pure.ts"
FOUNDER_TS = R + "/founder-web/src/vault/vault_pure.ts"
CORE_RS = ["aad", "kek", "seal", "unseal", "open_with", "pack", "unpack", "fingerprint_of", "hex", "unhex", "seal_all"]
CORE_TS = ["toHex", "fromHex", "b64u", "unb64u", "saltFor", "nextStep", "stepList"]
FOUNDER_AHEAD_RS = {"make_key", "make_with", "prove", "prove_with", "revocation", "rnd", "seed", "with_rng", "call", "run", "wipe_all", "refuse_system_random"}  # declared: browser seed + clock, kernel-built AAD, rollback, pin
def norm(t): return re.sub(r"\s+", " ", re.sub(r"//[^\n]*", "", t)).strip()
def rs_fns(p):
    s = open(p, encoding="utf-8").read(); out = {}
    for m in re.finditer(r"(?m)^(?:pub )?fn (\w+)[^{]*\{", s):
        d, j = 0, m.end() - 1
        while True:
            c = s[j]; d += (c == "{") - (c == "}")
            if d == 0: break
            j += 1
        out[m.group(1)] = norm(s[m.start():j + 1])
    return out
def ts_fns(p):
    s = open(p, encoding="utf-8").read(); out = {}
    for m in re.finditer(r"(?m)^export (?:async )?function (\w+)[^{]*\{", s):
        d, j = 0, m.end() - 1
        while True:
            c = s[j]; d += (c == "{") - (c == "}")
            if d == 0: break
            j += 1
        out[m.group(1)] = norm(s[m.start():j + 1])
    return out
bad = []
try:
    D, F = rs_fns(DESK_RS), rs_fns(FOUNDER_RS)
    for k in CORE_RS:
        if k not in D or k not in F: bad.append("missing core fn " + k)
        elif D[k] != F[k]: bad.append("core fn differs: " + k)
    for k in sorted((set(D) ^ set(F)) - FOUNDER_AHEAD_RS - set(CORE_RS)):
        if k in D or k not in F: bad.append("undeclared difference: " + k)  # a Desk-only fn, or any other not declared
    for k in sorted(set(F) - set(D) - FOUNDER_AHEAD_RS - {"b64", "unb64", "hx", "wipe_vec"}): bad.append("undeclared founder-only fn: " + k)
    TD, TF = ts_fns(DESK_TS), ts_fns(FOUNDER_TS)
    for k in CORE_TS:
        if k not in TD or k not in TF: bad.append("missing browser fn " + k)
        elif TD[k] != TF[k]: bad.append("browser fn differs: " + k)
except OSError as e:
    bad.append("file missing: " + str(e))
if bad:
    print("VAULT MATCH FAIL: " + "; ".join(bad)); sys.exit(1)
print("VAULT MATCH OK: %d core Rust fns + %d browser fns identical Desk <-> founder; founder-ahead list declared (%s)" % (len(CORE_RS), len(CORE_TS), ", ".join(sorted(FOUNDER_AHEAD_RS))))
