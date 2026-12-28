#!/usr/bin/env python3
# SITE IMPORTS RESOLVE (his 28 Dec 2026 09:23 word "JO NAHI USE KO FIX KER KE SEND KERO"): the awam WEB build failed on his server because
# a screen imported a name (exportPath) that K11.3.C had removed from src/lib/calendar.ts. Vite stops on a missing file or a missing named
# export, and this workspace can not run the full build, so the gate checks the same thing itself: every relative or "@/" import of every
# site file must point at a file that exists and every named value it takes must be exported there. Prints one line per fault, exit 1 on any.
import os, re, sys, glob
ROOT = sys.argv[1] if len(sys.argv) > 1 else "."
os.chdir(ROOT)
files = [f for f in glob.glob("src/**/*.ts", recursive=True) + glob.glob("src/**/*.tsx", recursive=True) if not re.search(r"\.test\.tsx?$", f)]
def resolve(fr, spec):
    spec = spec.split("?")[0]
    if spec.startswith("@/"): base = "src/" + spec[2:]
    elif spec.startswith("."): base = os.path.normpath(os.path.join(os.path.dirname(fr), spec))
    else: return None
    for c in (base, base + ".ts", base + ".tsx", base + "/index.ts", base + "/index.tsx", base + ".js"):
        if os.path.isfile(c): return c
    return "MISSING"
_cache = {}
def exports(f):
    if f in _cache: return _cache[f]
    s = re.sub(r"(?m)^\s*//.*$", "", open(f, encoding="utf-8", errors="ignore").read())
    s = re.sub(r"(?m)^\s*/\*.*?\*/", "", s, flags=re.S)
    n = set(re.findall(r"export\s+(?:declare\s+)?(?:default\s+)?(?:async\s+)?(?:function\*?|class|type|interface|enum|abstract\s+class|namespace)\s+([A-Za-z_$][\w$]*)", s))
    for m in re.finditer(r"export\s+(?:declare\s+)?(?:const|let|var)\s+", s):
        i, depth, want, cur = m.end(), 0, True, ""
        while i < len(s):
            ch = s[i]
            if want:
                if ch == "{" and not cur:
                    j = s.index("}", i); n.update(x.split(":")[-1].strip() for x in s[i + 1:j].split(",") if x.strip()); i = j + 1; want = False; continue
                if re.match(r"[\w$]", ch): cur += ch; i += 1; continue
                if cur: n.add(cur); cur = ""; want = False
            if ch in "([{": depth += 1
            elif ch in ")]}": depth -= 1
            elif ch == ";" and depth <= 0: break
            elif ch == "\n" and depth <= 0 and s[i + 1:i + 1].strip() and not s[i - 1:i].strip() in (",", "=") and s[i - 1] not in ",=": break
            elif ch == "," and depth == 0: want = True
            i += 1
    for g in re.findall(r"export\s*(?:type\s*)?\{([^}]*)\}", s):
        for p in g.split(","):
            p = p.strip().replace("type ", "")
            if p: n.add(p.split(" as ")[-1].strip())
    _cache[f] = (n, "export *" in s)
    return _cache[f]
bad = []
for f in files:
    s = open(f, encoding="utf-8", errors="ignore").read()
    for m in re.finditer(r"import\s+(type\s+)?([^;]*?)\s+from\s+[\"']([^\"']+)[\"']", s, re.S):
        r = resolve(f, m.group(3))
        if r is None: continue
        if r == "MISSING":
            bad.append(f"{f}: the file {m.group(3)} does not exist"); continue
        if m.group(1): continue
        names = re.search(r"\{([^}]*)\}", m.group(2))
        if not names: continue
        have, star = exports(r)
        if star: continue
        for p in names.group(1).split(","):
            p = p.strip()
            if not p or p.startswith("type "): continue
            nm = p.split(" as ")[0].strip()
            if nm not in have: bad.append(f"{f}: {nm} is not exported by {r}")
for b in bad: print(b)
print(f"site-imports-check: {len(files)} files, {len(bad)} bad")
sys.exit(1 if bad else 0)
