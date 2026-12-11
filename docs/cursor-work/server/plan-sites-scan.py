#!/usr/bin/env python3
"""ANEXOMAIL AWAM plan sites scanner (12 Dec 2026). READ ONLY.

Why: his 12 Dec 2026 01:35 word, "how do I add two plans or raise the limits of the existing plans". Every plan limit
lives in a SQL table or function, a Rust gate, a TypeScript list or a screen. Twice (E227, E228) a closed list that did
not know business_premium / business_max made a sold plan read as basic. This scanner finds EVERY code file that names
business_pro (the plan the two top packages were copied from) and says whether it also names business_max or
business_premium. A file that does not must be in docs/claude/PLAN-SITES-ALLOWLIST.json with a reason; anything else is a
NEW gap and the gate refuses the commit (rules-gate.py, check PLAN SITES).

  python3 docs/cursor-work/server/plan-sites-scan.py            # table of every site
  python3 docs/cursor-work/server/plan-sites-scan.py --check    # exit 1 when a site is neither covered nor allowed
  python3 docs/cursor-work/server/plan-sites-scan.py --json     # machine readable
"""
import fnmatch, json, os, re, sys

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", ".."))
ALLOW = os.path.join(ROOT, "docs", "claude", "PLAN-SITES-ALLOWLIST.json")
ROOTS = ["sql", "docs/cursor-work/sql", "anexochat/sql", "server", "src", "admin-desk/server", "founder-web/src"]
EXTS = (".sql", ".rs", ".ts", ".tsx")
SKIP_DIRS = ("node_modules", "target", "dist", "lovable-gold", ".git")
NAMES_TOP = re.compile(r"business_max|business_premium")


def scan():
    out = []
    for r in ROOTS:
        base = os.path.join(ROOT, r)
        for dp, dn, fn in os.walk(base):
            dn[:] = [d for d in dn if d not in SKIP_DIRS]
            if any(x in dp for x in SKIP_DIRS):
                continue
            for f in fn:
                if not f.endswith(EXTS) or ".test." in f or f.startswith("CHECK_"):
                    continue
                p = os.path.join(dp, f)
                try:
                    t = open(p, errors="ignore").read()
                except OSError:
                    continue
                if "business_pro" not in t:
                    continue
                out.append({
                    "path": os.path.relpath(p, ROOT).replace(os.sep, "/"),
                    "business_pro": t.count("business_pro"),
                    "names_top": bool(NAMES_TOP.search(t)),
                })
    return sorted(out, key=lambda x: x["path"])


def load_allow():
    try:
        d = json.load(open(ALLOW))
    except (OSError, ValueError):
        return []
    return d.get("rules", [])


def allowed(path, rules):
    for r in rules:
        if fnmatch.fnmatch(path, r["glob"]):
            return r
    return None


def main():
    sites = scan()
    rules = load_allow()
    gaps = []
    for s in sites:
        r = allowed(s["path"], rules)
        s["allowed"] = r["reason_kind"] if r else None
        s["reason"] = r["reason"] if r else None
        s["gap"] = (not s["names_top"]) and not r
        if s["gap"]:
            gaps.append(s)
    if "--json" in sys.argv:
        print(json.dumps(sites, indent=1))
        return 0
    covered = sum(1 for s in sites if s["names_top"])
    print(f"sites naming business_pro: {len(sites)} | also name premium/max: {covered} | "
          f"allowed with a reason: {sum(1 for s in sites if not s['names_top'] and s['allowed'])} | NEW GAPS: {len(gaps)}")
    if "--check" not in sys.argv:
        for s in sites:
            tag = "OK  " if s["names_top"] else ("ALLOW" if s["allowed"] else "GAP ")
            print(f"{tag:5} {s['business_pro']:3d} {s['path']}" + (f"  [{s['allowed']}]" if s["allowed"] and not s["names_top"] else ""))
    if gaps:
        print("\nNEW GAP: these files name business_pro but not business_premium / business_max, and they are not in")
        print("docs/claude/PLAN-SITES-ALLOWLIST.json. Add the two plan names where the list decides a right or a limit, or add an")
        print("allowlist rule WITH a real reason (history file, comment only, Hub side, parked billing, P11 chat):")
        for g in gaps:
            print("  -", g["path"])
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
