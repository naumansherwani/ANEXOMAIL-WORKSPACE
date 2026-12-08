#!/usr/bin/env python3
"""HUB FREEZE (founder 9 Dec 2026 02:59, in his words: make it STRICT, or the software gets compromised). Verifies that every Resolution Hub source file listed in
docs/claude/HUB-FREEZE.json (screens, words, kernel glue, Rust doors, SQL AD files and their checks, install scripts) still has the SHA-256 of the platinum state of 9 Dec 2026.
A changed or deleted frozen file FAILS the commit gate unless docs/claude/HUB-UNFREEZE-OK.txt names it with a line:  <path> | <date> | HIS WORD: "<his own words from the chat>".
Adding NEW files is allowed (new phases need his code kero first anyway). --refreeze (after his word) re-hashes the listed files, drops the allowances that were used, and keeps the list.
--init builds the list from the tracked files (first freeze only)."""
import hashlib, json, os, re, subprocess, sys
FZ = "docs/claude/HUB-FREEZE.json"; OK = "docs/claude/HUB-UNFREEZE-OK.txt"
AD = "docs/claude/anexomail-command-center/admin-desk"
h = lambda f: hashlib.sha256(open(f, "rb").read()).hexdigest() if os.path.exists(f) else "MISSING"
def tracked():
    out = subprocess.run(["git", "ls-files"], capture_output=True, text=True).stdout.splitlines()
    keep = []
    for f in out:
        if f.startswith("founder-web/src/desk/") and not f.endswith(".test.ts") and not f.endswith(".md"): keep.append(f)
        elif f.startswith((AD + "/server/", AD + "/kernel/", AD + "/sql/", AD + "/scripts/")) and "/target/" not in f and not f.endswith(".md"): keep.append(f)
        elif f in ("docs/cursor-work/server/hub-freeze.py",): keep.append(f)
    return sorted(keep)
def head(path):
    r = subprocess.run(["git", "show", "HEAD:" + path], capture_output=True, text=True)
    return r.stdout if r.returncode == 0 else None
def allowances():
    # SINGLE USE (his 9 Dec 2026 03:3x strict order): only lines NEW in this commit (not already in HEAD's file) count, so an old line never opens a file again.
    ok = {}; old = set((head(OK) or "").splitlines())
    if os.path.exists(OK):
        for l in open(OK):
            if l.rstrip("\n") in old: continue
            if not l.strip() or l.startswith("#"): continue
            m = re.match(r'^(\S+) \| (\d{1,2} [A-Z][a-z]{2} 20\d\d) \| HIS WORD: "(.{8,})"\s*$', l.strip())
            if m: ok[m.group(1)] = l.strip()
    return ok
if "--init" in sys.argv:
    files = {f: h(f) for f in tracked()}
    json.dump({"_why": "HUB FREEZE (founder 9 Dec 2026): the platinum state of the Resolution Hub. Law docs/claude/HUB-PLATINUM-RESTRICTED-09DEC.md. Backup branch backup/hub-platinum-20261209. A change needs his word in chat, then a line in docs/claude/HUB-UNFREEZE-OK.txt, then --refreeze.", "files": files}, open(FZ, "w"), indent=1)
    print("frozen", len(files)); sys.exit(0)
d = json.load(open(FZ)); allow = allowances()
_hj = head(FZ)
if _hj and "--refreeze" not in sys.argv:
    d = json.loads(_hj)   # the baseline is the COMMITTED list: editing the list in the working tree hides nothing
if "--refreeze" in sys.argv:
    d["files"] = {f: h(f) for f in d["files"] if os.path.exists(f)}
    for f in tracked():
        d["files"].setdefault(f, h(f))
    json.dump(d, open(FZ, "w"), indent=1)
    print("refrozen", len(d["files"]), "(the allowance lines stay as the audit trail of his words)"); sys.exit(0)
bad = [f for f, x in d["files"].items() if h(f) != x and f not in allow]
for f in bad: print("HUB FROZEN CHANGED:", f)
print("hub-freeze:", len(d["files"]), "files,", len(bad), "changed without his word"); sys.exit(1 if bad else 0)
