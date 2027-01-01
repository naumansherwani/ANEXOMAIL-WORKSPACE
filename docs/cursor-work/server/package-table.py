#!/usr/bin/env python3
"""Awam package endpoint table, made from docs/claude/ENDPOINT-PACKAGE-MAP.csv.

Standing rule (his 14 Dec 2026 02:01 PKT word: TABLE AUTO TUM UPDATE KERO HAMESHA):
every awam reply prints this table from this script, never by hand; every migration
step that gives an endpoint its Rust twin changes its CSV row to RUST-FIRST with the
procedure name in the same commit. Business Premium and Business Max add no endpoint
of their own, so their two lines are fixed text (his decided wording).
"""
import csv, json, os, re, sys

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
CSV = os.path.join(ROOT, "docs", "claude", "ENDPOINT-PACKAGE-MAP.csv")
ORDER = [("basic", "Basic"), ("pro", "Pro"), ("business", "Business"), ("business_pro", "Business Pro")]

def counts(path=CSV):
    c = {k: [0, 0, 0] for k, _ in ORDER}
    names = {k: [] for k, _ in ORDER}
    counts.trial = 0
    counts.chat = [0, 0, 0]
    with open(path, newline="", encoding="utf-8") as fh:
        for r in csv.DictReader(fh):
            k = (r.get("starts_at") or "").strip()
            if k not in c:
                continue
            # an endpoint removed on his word (status RETIRED, e.g. the five two-step routes, his 16 Dec 2026 word) no longer exists: not counted anywhere
            if (r.get("status") or "").strip() == "RETIRED":
                continue
            # his 21 Dec 2026 00:53 word: the old trial's Bun-only route is not Basic's work; it is its own line under Business Max
            if (r.get("bun_file") or "").strip() == "trial.ts" and (r.get("status") or "").strip() == "BUN-ONLY":
                counts.trial = getattr(counts, "trial", 0) + 1
                continue
            # his 24 Dec 2026 10:13 word: ANEXOChat is its own line, separate from Business (P11, MoQ)
            if (r.get("bun_file") or "").strip() == "chat.ts":
                ch = counts.chat
                ch[0] += 1
                s0 = (r.get("status") or "").strip()
                if s0 == "RUST-FIRST": ch[1] += 1
                elif s0 == "BUN-ONLY": ch[2] += 1
                continue
            c[k][0] += 1
            s = (r.get("status") or "").strip()
            if s == "RUST-FIRST":
                c[k][1] += 1
            elif s == "BUN-ONLY":
                c[k][2] += 1
                names[k].append((r.get("bun_file") or "").strip())
    counts.names = names
    return c

def _is_ai(path):
    """AI product files (his 25 Dec 2026 05:26 word: "AI KO SAB SE PEHLE ALAG KER DO. YEH HUMAN PRODUCT MAIN NAHI ATA HAI ... AINDA YEH HUMAN MAIN
    COUNT NAHI HO"). Only the files named in docs/claude/AI-PRODUCT-FILES.json leave the human count, by name, so no human file can escape by a rename."""
    rel = os.path.relpath(path, ROOT).replace("\\", "/")
    return rel in _ai_files()

_AI = None
def _ai_files():
    global _AI
    if _AI is None:
        _AI = set(json.load(open(os.path.join(ROOT, "docs/claude/AI-PRODUCT-FILES.json")))["files"])
    return _AI
def old_road():
    """K11 (25 Dec 2026): how many places in the awam browser code still name an old-server path (/api/...), comments, tests and founder files left out."""
    total, files_n = 0, 0
    for d, _, files in os.walk(os.path.join(ROOT, "src")):
        for f in files:
            if not f.endswith((".ts", ".tsx")) or ".test." in f or "founder" in f.lower():
                continue
            if _is_ai(os.path.join(d, f)):
                continue  # his 25 Dec 05:26 word: the AI product is never counted in the human (awam) product
            with open(os.path.join(d, f), encoding="utf-8", errors="ignore") as fh:
                text = re.sub(r"(?m)^\s*//.*$", "", re.sub(r"/\*[\s\S]*?\*/", "", fh.read()))
            n = len(re.findall(r"""["'`]/api/""", text))
            total += n
            files_n += 1 if n else 0
    return total, files_n

def table(path=CSV):
    c = counts(path)
    out = ["Package\tTotal\tWebTransport darwaza (HTTP/3 fallback)\tSirf purana server"]
    for k, name in ORDER:
        t, r, b = c[k]
        # his 21 Dec 2026 word: a small Bun-only number says WHAT it is (e.g. "1 (purana trial)")
        nm = getattr(counts, "names", {}).get(k, [])
        label = ""
        if b > 0:
            words = {"trial.ts": "purana trial", "billing-sync.ts": "billing-sync", "auth.ts": "sign-in", "chat.ts": "ANEXOChat", "files.ts": "files", "org.ts": "Org export"}
            parts = []
            for f in sorted(set(nm)):
                parts.append(f"{words.get(f, f)}{' ' + str(nm.count(f)) if nm.count(f) > 1 else ''}")
            label = " (" + ", ".join(parts) + ")"
        out.append(f"{name}\t{t}\t{r}\t{b}{label}")
    out.append("Business Premium\tBusiness Pro jaisa set, apne rang aur UI, exact set P10 mein\t\t")
    # His 1 Jan 2027 13:04 word: "YEH 141 MAX MAIN BAHAR NIKAL DO": Business Max is the human product only, the sum of the packages above.
    # 1 Jan 2027: the split of Business Max was typed by hand and went stale (217 of 367, so a reply said 150 were left). It is counted now.
    # ANEXOChat is its own product (P11) on its own line and is never added to Max. Gate check MAX WITHOUT CHAT.
    total, new, left = (sum(c[k][x] for k, _ in ORDER) for x in range(3))
    out.append(f"Business Max\t{total}\t{new}\t{left}")
    ch = getattr(counts, "chat", [0, 0, 0])
    if ch[0]:
        out.append(f"ANEXOChat (alag product, P11, Max mein shamil nahi)\t{ch[0]}\t{ch[1]}\t{ch[2]}")
    tr = getattr(counts, "trial", 0)
    if tr:
        out.append(f"Trial\t{tr}\t0\t{tr} (purana trial, sab se aakhir mein naye sire se, his word)")
    n, f = old_road()
    out.append(f"K11 KHULA: awam code mein purane server ke raaste abhi {n} jagah ({f} files) par likhe hain (ANEXOChat shamil, AI product alag); footer ka vaada is par poora GREEN nahi jab tak yeh 0 na ho")
    try:
        import csv as _csv
        _ai = sum(1 for r in _csv.DictReader(open(path)) if r.get("starts_at") == "ai_soon")
    except OSError:
        _ai = 0
    out.append(f"AI PRODUCT ALAG (his 25 Dec 05:26 word: human product mein kabhi count nahi): {_ai} endpoints, kisi human package mein nahi")
    return "\n".join(out)

if __name__ == "__main__":
    print(table(sys.argv[1] if len(sys.argv) > 1 else CSV))
