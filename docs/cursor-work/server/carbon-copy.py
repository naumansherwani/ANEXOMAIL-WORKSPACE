#!/usr/bin/env python3
"""COPY SYSTEM (his 1 Dec 2026 01:40 order: 'codes copy kero ... copy wala system kero aur sirf admin desk ke saath mix nahi kero').
The founder file is NOT hand-written beside the Desk file: founder file = apply(Desk file, patch table). The patch table (docs/claude/carbon-copy/<layer>.json) is the ONLY place where the founder differs from the Desk,
every difference is a visible (old -> new) pair, and every old text must occur exactly once in the Desk file.
  carbon-copy.py check          founder file must equal the generated output (commit gate: COPY SYSTEM). Exit 1 = drift, or a patch no longer fits the Desk file.
  carbon-copy.py write          regenerate every founder file from the Desk file + table (the normal way to carry a Desk change over)
  carbon-copy.py init <layer>   (re)build the table from the two files as they are now (only for a deliberate founder-side adaptation; the diff shows in git)
Isolation: the generated founder file may not import anything from src/desk (DESK ISOLATION LAW); checked here too."""
import difflib, json, os, re, sys
R = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
LAYERS = {  # layer -> (Desk file, founder file)
    "vault-pure": ("founder-web/src/desk/desk_vault_pure.ts", "founder-web/src/vault/vault_pure.ts"),
    "vault-doors": ("founder-web/src/desk/desk_vault.ts", "founder-web/src/vault/vault_api.ts"),
    "vault-screen": ("founder-web/src/desk/DeskVault.tsx", "founder-web/src/vault/FounderVault.tsx"),
}
TAB = R + "/docs/claude/carbon-copy/"
def rd(p): return open(R + "/" + p, encoding="utf-8").read()
def build(desk, founder):
    a, b = desk.split("\n"), founder.split("\n"); raw = difflib.SequenceMatcher(None, a, b, autojunk=False).get_opcodes(); codes = []
    for c in raw:  # changes separated by a short equal block are ONE change (so no two patches ever overlap)
        codes.append(c)
        while len(codes) >= 3 and codes[-1][0] != "equal" and codes[-2][0] == "equal" and codes[-3][0] != "equal" and codes[-2][2] - codes[-2][1] <= 4:
            z, e, y = codes.pop(), codes.pop(), codes.pop(); codes.append(("replace", y[1], z[2], y[3], z[4]))
    ops = []
    for n, (tag, i1, i2, j1, j2) in enumerate(codes):
        if tag == "equal": continue
        lo_lim = codes[n - 1][1] if n and codes[n - 1][0] == "equal" else i1   # equal lines before this change (never another change)
        hi_lim = codes[n + 1][2] if n + 1 < len(codes) and codes[n + 1][0] == "equal" else i2
        lo, hi = (i1 - 1 if i1 == i2 and i1 > 0 else i1), i2   # a pure insert needs one anchor line
        while True:
            old = "\n".join(a[lo:hi])
            if old and desk.count(old) == 1: break
            if lo > lo_lim: lo -= 1
            elif hi < hi_lim: hi += 1
            else: sys.exit("cannot anchor a change uniquely near Desk line %d" % (i1 + 1))
        ops.append({"old": old, "new": "\n".join(a[lo:i1] + b[j1:j2] + a[i2:hi])})
    return ops
def apply(desk, ops):
    spans = []
    for n, o in enumerate(ops, 1):
        if desk.count(o["old"]) != 1: return None, "patch %d does not fit the Desk file exactly once: %r" % (n, o["old"][:70])
        i = desk.index(o["old"]); spans.append((i, i + len(o["old"]), o["new"]))
    spans.sort()
    for x, y in zip(spans, spans[1:]):
        if x[1] > y[0]: return None, "two patches overlap near %r" % desk[y[0]:y[0] + 50]
    t = desk
    for i, j, new in reversed(spans): t = t[:i] + new + t[j:]
    return t, None
def table(layer):
    with open(TAB + layer + ".json", encoding="utf-8") as f: return json.load(f)["ops"]
def isolation(layer, text):
    bad = re.findall(r"""from\s+["'][^"']*/desk/[^"']*["']|from\s+["']\.\./desk/""", text)
    return ["%s imports Desk code: %s" % (layer, bad[0])] if bad else []
def main(mode, layer=None):
    errs = []
    for name, (dp, fp) in LAYERS.items():
        if mode == "init" and name != layer: continue
        desk = rd(dp)
        if mode == "init":
            os.makedirs(TAB, exist_ok=True)
            json.dump({"layer": name, "desk": dp, "founder": fp, "ops": build(desk, rd(fp))}, open(TAB + name + ".json", "w", encoding="utf-8"), indent=1, ensure_ascii=False); print("table written", name); continue
        try: out, err = apply(desk, table(name))
        except OSError: errs.append(name + ": patch table missing"); continue
        if err: errs.append(name + ": " + err); continue
        errs += isolation(name, out)
        if mode == "write": open(R + "/" + fp, "w", encoding="utf-8").write(out)
        elif out != rd(fp): errs.append(name + ": founder file differs from Desk file + patch table (hand-edited, or the Desk changed): run carbon-copy.py write")
    if errs: print("COPY SYSTEM FAIL: " + "; ".join(errs)); sys.exit(1)
    if mode != "init": print("COPY SYSTEM OK: %d founder files = Desk file + patch table (%s)" % (len(LAYERS), ", ".join(LAYERS)))
if __name__ == "__main__":
    m = sys.argv[1] if len(sys.argv) > 1 else "check"
    if m not in ("check", "write", "init") or (m == "init" and len(sys.argv) < 3): sys.exit(__doc__)
    main(m, sys.argv[2] if len(sys.argv) > 2 else None)
