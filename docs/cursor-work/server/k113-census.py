#!/usr/bin/env python3
"""K11.3 census (his 28 Dec 2026 06:45 word): every old-server /api/ place in the awam browser code,
one row each, with its kind. Counts only go down. Read only: writes docs/claude/state/K11-3-OLD-ROAD.json.
Kinds:
  fallback   the rest path of rpcOrRest(...): the Rust door is tried first; the path is only the old way back
  rust_door  a direct call whose path has a Rust door in the engine (ENDPOINT-PACKAGE-MAP RUST-FIRST or the proc is in server/rust)
  no_door    a direct call with no Rust door yet: K11.3 writes the door
  founder    a /api/founder path in awam code (founder side, never counted as awam work; moved out)
"""
import os, re, json, csv, glob, importlib.util, sys
ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", ".."))
spec = importlib.util.spec_from_file_location("ft", os.path.join(ROOT, "docs/cursor-work/server/footer-truth.py"))
ft = importlib.util.module_from_spec(spec); spec.loader.exec_module(ft)
ft._FOUNDER_PROCS = ft._founder_procs()

MOUNT = {}
for line in open(os.path.join(ROOT, "server/index.ts"), errors="ignore"):
    m = re.search(r'app\.use\("(/api/[a-z-]+)",\s*([A-Za-z]+Router)', line)
    if m: MOUNT.setdefault(m.group(2), []).append(m.group(1))
IMPORTS = {}
for m in re.finditer(r'import\s+(?:\{([^}]*)\}|([A-Za-z]+))\s+from\s+"\./routes/([a-z0-9-]+)(?:\.ts)?"', open(os.path.join(ROOT, "server/index.ts"), errors="ignore").read()):
    names = (m.group(1) or m.group(2) or "")
    for n in re.split(r"[,\s]+", names):
        n = n.split(" as ")[-1].strip()
        if n: IMPORTS[n] = m.group(3) + ".ts"
FILE_MOUNTS = {}
for router, mounts in MOUNT.items():
    f = IMPORTS.get(router)
    if f: FILE_MOUNTS.setdefault(f, set()).update(mounts)

DOORS = {}
for r in csv.DictReader(open(os.path.join(ROOT, "docs/claude/ENDPOINT-PACKAGE-MAP.csv"))):
    for mnt in FILE_MOUNTS.get(r["bun_file"], {""}):
        full = (mnt + r["path"]) if not r["path"].startswith("/api/") else r["path"]
        DOORS[(r["method"].upper(), re.sub(r":[A-Za-z_]+", ":p", full))] = (r["status"], r["rust_proc"])

RUST = "\n".join(open(p, errors="ignore").read() for p in glob.glob(os.path.join(ROOT, "server/rust/**/*.rs"), recursive=True))
def rust_has(proc): return bool(proc) and ('"' + proc + '"') in RUST

PATH_RE = re.compile(r"""(["'`])(/api/[^"'`?]*)""")
def norm(p): return re.sub(r"\$\{[^}]*\}", ":p", p).rstrip("/")

rows = []
for p, text in ft.awam_sources():
    if ft.is_chat(p) or ft.is_ai(p): continue
    rel = os.path.relpath(p, ROOT)
    for m in PATH_RE.finditer(text):
        path = norm(m.group(2)); before = text[max(0, m.start() - 260):m.start()]
        line = text.count("\n", 0, m.start()) + 1
        meth = "POST" if re.search(r"method:\s*[\"']POST|body:", text[m.start():m.start() + 200]) else "GET"
        call = re.search(r"rpcOrRest(?:<[^()]*?>)?\(\s*[\"'`]([a-z][A-Za-z0-9_.]*)[\"'`]\s*,\s*\{[^{}]*$", before, re.S)
        if path.startswith("/api/founder"):
            kind, proc = "founder", ""
        elif call:
            proc = call.group(1); kind = "fallback" if rust_has(proc) else "no_door"
        else:
            st = DOORS.get((meth, re.sub(r":[A-Za-z_]+", ":p", path))) or DOORS.get(("GET" if meth == "POST" else "POST", re.sub(r":[A-Za-z_]+", ":p", path)))
            proc = st[1] if st else ""
            kind = "rust_door" if (st and st[0] == "RUST-FIRST" and rust_has(proc)) else ("retired" if st and st[0] == "RETIRED" else "no_door")
        rows.append({"file": rel, "line": line, "path": path, "method": meth, "kind": kind, "rust_proc": proc})

out = {"total": len(rows), "by_kind": {}, "rows": rows}
for r in rows: out["by_kind"][r["kind"]] = out["by_kind"].get(r["kind"], 0) + 1
if "--write" in sys.argv:
    json.dump(out, open(os.path.join(ROOT, "docs/claude/state/K11-3-OLD-ROAD.json"), "w"), indent=1)
print("K11.3 census: total", out["total"], out["by_kind"])
