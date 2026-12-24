#!/usr/bin/env python3
"""Awam package endpoint table, made from docs/claude/ENDPOINT-PACKAGE-MAP.csv.

Standing rule (his 14 Dec 2026 02:01 PKT word: TABLE AUTO TUM UPDATE KERO HAMESHA):
every awam reply prints this table from this script, never by hand; every migration
step that gives an endpoint its Rust twin changes its CSV row to RUST-FIRST with the
procedure name in the same commit. Business Premium and Business Max add no endpoint
of their own, so their two lines are fixed text (his decided wording).
"""
import csv, os, sys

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

def table(path=CSV):
    c = counts(path)
    out = ["Package\tTotal\tRust twin\tBun-only"]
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
    ch = getattr(counts, "chat", [0, 0, 0])
    if ch[0]:
        out.append(f"ANEXOChat\t{ch[0]}\t{ch[1]}\t{ch[2]} (P11, sab se aakhir mein, MoQ; Business aur upar ke packages mein)")
    total = sum(c[k][0] for k, _ in ORDER) + ch[0]
    # His 13 Dec 19:52 word: Business Max keeps its EXISTING number, no new sum.
    out.append(f"Business Max\t{total}\t162 + Org 21 + sign-in 17 + wave B 17\tbaqi \"Not available yet\", Bun fallback off")
    tr = getattr(counts, "trial", 0)
    if tr:
        out.append(f"Trial\t{tr}\t0\t{tr} (purana trial, sab se aakhir mein naye sire se, his word)")
    return "\n".join(out)

if __name__ == "__main__":
    print(table(sys.argv[1] if len(sys.argv) > 1 else CSV))
