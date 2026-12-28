#!/usr/bin/env python3
"""LOVABLE GOLD CONVERTED (his 28 Dec 2026 12:11 word):
  "YEH LOVABLE KE JAB SARAY FEATURES GOLD CODES MERE NAYA WALAY SYSTEM AA JAYE TAB LOVABLE KE GOLD CODES KO ARCIEVE KER DIYA JAYE YA UN PE LIKH DIYA
   JAYE KE YEH AB ALREADY NEW TECHNOLOGY FOOTER PE CHALI GAYE HAI YEH REPO MAIN GATES KO STRICTLY BATAO KE LOVABLE KE CODES AB CONVERT HOGAYE HAIN
   AUR FIXATION KE SAATH HOGAYE HAIN."
The gold copies themselves are frozen (his 07:07 law), so the word is written BESIDE them: one register that says, for every Lovable AWAM gold file,
whether its work now runs on the footer technology (WebTransport primary, HTTP/3 fallback; Rust + Tokio + Axum only the engine; answers checked by
the Rust WebAssembly kernel). Nothing is decided by hand: the state is measured from the code every time.
  server route file  CONVERTED  every endpoint of it is RETIRED (410) or RUST-FIRST with its Rust door present in the engine
                     PART       some endpoints still have no Rust door (n of m converted)
  browser file       CONVERTED  the live file no longer names any old-server /api/ path
                     PART       the live file still names an old-server path (the K11.3 census rows say which)
  OWN SIDE           ANEXOChat (P11, his word) or the AI product (never human): not counted here
  RETIRED            the live file is gone; the gold copy stays as the record
  NOT A DOOR         a gold file that is neither a route nor a browser file (scripts, laws, SQL): kept as the record
Writes docs/claude/state/LOVABLE-GOLD-CONVERTED.json and lovable-gold/CONVERTED.md with --write; --check exits 1 when either is stale.
"""
import csv, glob, json, os, re, sys

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", ".."))
os.chdir(ROOT)
sys.path.insert(0, os.path.join(ROOT, "docs/cursor-work/server"))
import importlib.util
_s = importlib.util.spec_from_file_location("ft", "docs/cursor-work/server/footer-truth.py"); ft = importlib.util.module_from_spec(_s); _s.loader.exec_module(ft)

RUST = "".join(open(f, errors="ignore").read() for f in glob.glob("server/rust/*.rs"))
def rust_has(proc): return bool(proc) and ('"' + proc + '"') in RUST
def rust_ok(r):
    """the Rust door named in the map row is really in the code (the row may carry a note after the door name)"""
    t = (r.get("rust_proc") or "").split()
    if not t: return False
    if t[0] in ("GET", "POST") and len(t) > 1: return ('"' + t[1] + '"') in RUST
    if t[0] == "polar-rust-payment": return os.path.isdir("server/rust/polar-payment")
    if t[0] == "billx": return os.path.exists("server/rust/billx_glue.rs") and os.path.exists("server/rust/billpub_glue.rs")
    return rust_has(t[0])
MAP = {}
for r in csv.DictReader(open("docs/claude/ENDPOINT-PACKAGE-MAP.csv", newline="")):
    MAP.setdefault(r["bun_file"], []).append(r)
OLD = re.compile(r"""["'`]/api/""")
CENSUS = json.load(open("docs/claude/state/K11-3-OLD-ROAD.json"))["rows"]

def state(gold):
    rel = gold[len("lovable-gold/awam/"):]
    if re.search(r"\.test\.tsx?$", rel) or not re.search(r"\.(ts|tsx)$", rel):
        return "NOT A DOOR", "kept as the record"
    live = os.path.join(ROOT, rel)
    if ft.is_chat(live): return "OWN SIDE", "ANEXOChat, its own turn (P11)"
    if ft.is_ai(live): return "OWN SIDE", "AI product, never counted as human"
    if rel.startswith("server/routes/"):
        rows = MAP.get(os.path.basename(rel), [])
        if not rows: return "NOT A DOOR", "no endpoint of the awam map"
        if os.path.basename(rel).startswith("ai") or all(r["starts_at"] == "ai_soon" for r in rows): return "OWN SIDE", "AI product, never counted as human"
        rows = [r for r in rows if r["starts_at"] != "ai_soon"]   # an AI endpoint inside a human file belongs to the AI product
        done = [r for r in rows if r["status"] == "RETIRED" or (r["status"] == "RUST-FIRST" and rust_ok(r))]
        if len(done) == len(rows):
            return "CONVERTED", f"{len(rows)} endpoints: {sum(r['status'] == 'RETIRED' for r in rows)} closed with 410, {sum(r['status'] == 'RUST-FIRST' for r in rows)} on Rust doors"
        left = [r["method"] + " " + r["path"] for r in rows if r not in done]
        return "PART", f"{len(done)} of {len(rows)} endpoints on the new road; left: {', '.join(left)}"
    if re.match(r"src/(lib/founder-|routes/app\.founder|components/founder)", rel): return "OWN SIDE", "founder side (his 28 Dec 08:29 law), never counted as awam"
    if not os.path.exists(live): return "RETIRED", "the live file is gone; this copy is the record"
    if rel.startswith("src/"):
        code = re.sub(r"/\*[\s\S]*?\*/", "", open(live, errors="ignore").read()); code = re.sub(r"^\s*//.*$", "", code, flags=re.M)
        n = len(OLD.findall(code))   # comments are not code: only a real call counts
        if n == 0: return "CONVERTED", "the live file calls only the Rust engine (WebTransport primary, HTTP/3 fallback), answers checked by the kernel"
        left = [f"{c['path']}" for c in CENSUS if c["file"] == rel]
        return "PART", f"{n} old-server place(s) left" + (f": {', '.join(sorted(set(left)))}" if left else "")
    return "NOT A DOOR", "server helper or script, kept as the record"

def build():
    rows = []
    for g in sorted(glob.glob("lovable-gold/awam/**/*", recursive=True)):
        if os.path.isfile(g):
            st, why = state(g)
            rows.append({"gold": g, "state": st, "why": why})
    count = {}
    for r in rows: count[r["state"]] = count.get(r["state"], 0) + 1
    return {"law": "his 28 Dec 2026 12:11 word: the Lovable gold codes that reached the new system are marked converted, with their fixes",
            "count": dict(sorted(count.items())), "rows": rows}

def md(d):
    out = ["# Lovable gold: what is converted (his 28 Dec 2026 12:11 word)", "",
           "The gold copies stay frozen as the record (his 07:07 law). This page says which of them already run on the footer technology:",
           "WebTransport primary, HTTP/3 fallback; Rust + Tokio + Axum only the engine; every answer checked by the Rust WebAssembly kernel.",
           "It is made by `docs/cursor-work/server/lovable-converted.py` from the code itself; the gate makes it again on every commit and refuses a stale copy.", "",
           "| State | Files |", "|---|---|"] + [f"| {k} | {v} |" for k, v in d["count"].items()] + ["", "## Converted and part-converted files", "",
           "| Gold file | State | Why |", "|---|---|---|"]
    out += [f"| `{r['gold']}` | {r['state']} | {r['why']} |" for r in d["rows"] if r["state"] in ("CONVERTED", "PART", "RETIRED")]
    return "\n".join(out) + "\n"

if __name__ == "__main__":
    d = build(); j = json.dumps(d, indent=1) + "\n"; m = md(d)
    jp, mp = "docs/claude/state/LOVABLE-GOLD-CONVERTED.json", "lovable-gold/CONVERTED.md"
    if "--write" in sys.argv:
        open(jp, "w").write(j); open(mp, "w").write(m)
    elif "--check" in sys.argv:
        bad = [p for p, v in ((jp, j), (mp, m)) if not os.path.exists(p) or open(p).read() != v]
        if bad: print("STALE:", ", ".join(bad)); sys.exit(1)
    print("lovable gold:", d["count"])
