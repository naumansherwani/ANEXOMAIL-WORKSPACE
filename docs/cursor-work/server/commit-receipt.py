#!/usr/bin/env python3
"""COMMIT RECEIPT (his 30 Dec 2026 21:06 law, docs/claude/WORK-RECEIPT-LAW-30DEC.md): no code without its plan, checklist, web search, technology in code, demo word and attack result.
  commit-receipt.py          fills the SHA-256 of every staged code file into docs/claude/state/COMMIT-RECEIPT.json
  commit-receipt.py --check  prints one line for each thing that is missing and ends with 1
Written by hand in the receipt: plan, checklist, web_search, technology, demo, attacks. The files and their hashes are written by this program."""
import hashlib, json, os, re, subprocess, sys
P = "docs/claude/state/COMMIT-RECEIPT.json"
CODE = re.compile(r"\.(rs|sql|ts|tsx|css|sh|py)$")

def sh(*a): return subprocess.run(a, capture_output=True, text=True).stdout
def staged(): return [f for f in sh("git", "diff", "--cached", "--name-only", "--diff-filter=ACMR").splitlines() if CODE.search(f) and not f.startswith(("lovable-gold/", "lanes/"))]
def sha(f): return hashlib.sha256(open(f, "rb").read()).hexdigest()
def words(v, n): return isinstance(v, str) and len(v.strip()) >= n

def check(r, files, old, read=lambda f: open(f, errors="ignore").read(), sha=sha):
    bad = []
    if not words(r.get("plan"), 40): bad.append("plan: say in a full sentence what is built and why")
    cl = r.get("checklist") or []
    if not cl or any(not os.path.exists(c) for c in cl): bad.append("checklist: name the checklist or law file that holds his lines")
    w = r.get("web_search") or {}
    if not [u for u in w.get("pages", []) if str(u).startswith("https://")] and not words(w.get("none_because"), 30): bad.append("web_search: the pages that were read, or a plain reason why none was needed")
    te = r.get("technology") or []
    if not te: bad.append("technology: at least one, with its file and the text that proves it in the code")
    for t in te:
        f, c = str(t.get("file")), str(t.get("code"))
        if f not in files: bad.append(f"technology {t.get('name')}: {f} is not a code file of this commit")
        elif len(c) < 8 or c not in read(f): bad.append(f"technology {t.get('name')}: its text is not in {f}")
        elif all(l.strip().startswith(("//", "#", "--", "*", "/*")) for l in read(f).splitlines() if c in l): bad.append(f"technology {t.get('name')}: its text stands only in a comment of {f}")
    d = r.get("demo") or {}
    if not (d.get("file") and os.path.exists(d["file"])) and not words(d.get("none_because"), 20): bad.append("demo: the demo file, or why the look does not change")
    at = r.get("attacks") or []
    if len(at) < 3 or any(not words(a.get("tried"), 15) or not words(a.get("result"), 8) for a in at): bad.append("attacks: at least three attacks that were really tried, each with its result")
    if any(re.search(r"\b(open|not fixed|passed through|succeeded)\b", str(a.get("result", "")), re.I) for a in at): bad.append("attacks: a weakness is still open; fix it first")
    if old and at and at == old.get("attacks"): bad.append("attacks: the same list as in the last commit; a new code needs its own attacks")
    want = {f: sha(f) for f in files if f != P}
    if r.get("files") != want: bad.append("files: the receipt is not of this code (run commit-receipt.py after the last change)")
    return bad

if __name__ == "__main__":
    os.chdir(sh("git", "rev-parse", "--show-toplevel").strip())
    fs = staged()
    r = json.load(open(P))
    if "--check" in sys.argv:
        if not fs: sys.exit(0)
        try: old = json.loads(sh("git", "show", "HEAD:" + P) or "{}")
        except ValueError: old = {}
        bad = check(r, fs, old)
        print("\n".join(bad)); sys.exit(1 if bad else 0)
    r["files"] = {f: sha(f) for f in fs}
    json.dump(r, open(P, "w"), indent=1, ensure_ascii=False); print(f"receipt written over {len(fs)} code files")
