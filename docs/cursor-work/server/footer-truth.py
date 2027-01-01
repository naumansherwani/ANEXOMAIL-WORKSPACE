#!/usr/bin/env python3
"""FOOTER TRUTH (his 25 Dec 2026 05:07 PKT word, STANDING FOREVER, SIDE: AWAM):
"FOOTER KI TECHNOLOGY FINAL SOURCE OF TRUTH HAI AGAR CODES MAIN NAHI NO COMMIT".

Every line of the awam footer (src/components/site/SiteFooter.tsx, const stack) is MEASURED against the code. A rule in words reminds; only a
count proves. This script is the one measure; rules-gate.py (check FOOTER TRUTH, in GATE FOREVER) and tech-first.sh both call it.

  python3 footer-truth.py            print the table (footer line | state | count | what is counted)
  python3 footer-truth.py --json     the same as JSON (used by the gate)
  python3 footer-truth.py --lower    write lower counts into docs/claude/FOOTER-TRUTH.json (counts only go DOWN; a rise is never written)

States: SACH (count 0, with proof), KHULI n (n places in the awam code break the line), APNI BARI (his word: ANEXOChat and MoQ come in their
own turn, P11; shown, never hidden, never called SACH). ANEXOChat files are counted apart (his 05:07 word: "IN MAIN SE ANEXOCHAT NAHI AYE GA").
"""
import json, os, re, sys

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
LEDGER = os.path.join(ROOT, "docs/claude/FOOTER-TRUTH.json")

# doors that are not the awam workspace: the AI product (its own host, his 24 Dec word: never in awam) and the founder's own pages.
# They are counted and SHOWN apart, never hidden, never mixed into the awam number (founder, awam, Hub never mixed).
_FOUNDER_PROCS = set()
OTHER_SIDES = ("ai", "aiBilling", "knowledge", "founder", "revenue", "admin")
# K11.2 (his 26 Dec 2026 11:50 word: "AWAM AUR FOUNDER AUR HUB KABHI MIX NAHI HO SAKTAY FORERVER"): a founder procedure that carries an awam-looking
# name (billing.markFounderReplySent, the founder reply queue) is named in docs/claude/state/K11-2-DOORS.json "founder_side" and counted with the
# founder side, never in the awam kernel line. The gate lets the founder count rise ONLY by the doors so moved, and only when the awam count fell by them.
def _founder_procs():
    try:
        return set(json.load(open(os.path.join(ROOT, "docs/claude/state/K11-2-DOORS.json"))).get("founder_side", {}).keys())
    except (OSError, ValueError):
        return set()

def footer_lines():
    s = open(os.path.join(ROOT, "src/components/site/SiteFooter.tsx"), errors="ignore").read()
    blk = s[s.find("const stack = ["):]
    blk = blk[:blk.find("];") + 2]
    return re.findall(r'where:\s*"([^"]+)",\s*what:\s*"([^"]+)"', blk, re.S)

def is_chat(path):
    p = path.replace("\\", "/").lower()
    return "/chat" in p or "chat-" in os.path.basename(p) or "anexochat" in p or "/call" in p

def is_ai(path):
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
def awam_sources():
    """(path, code without comments) of every awam browser file; tests and founder files left out."""
    for d, _, files in os.walk(os.path.join(ROOT, "src")):
        for f in files:
            if not f.endswith((".ts", ".tsx")) or ".test." in f or "founder" in (d + f).lower():
                continue
            p = os.path.join(d, f)
            with open(p, encoding="utf-8", errors="ignore") as fh:
                yield p, re.sub(r"(?m)^\s*//.*$", "", re.sub(r"/\*[\s\S]*?\*/", "", fh.read()))

def signed_rules():
    """Every door the engine signs, read from server/rust/ansign_core.rs: (prefixes ending with a dot, exact names)."""
    s = open(os.path.join(ROOT, "server/rust/ansign_core.rs"), errors="ignore").read()
    names = set()
    for line in s.splitlines():
        if re.match(r"\s*(pub )?const SIGNED_\w+: &\[&str\]", line):
            names.update(re.findall(r'"/rpc/([^"]+)"', line))
    # K11.2 K2-9: the two K2 lists must be among the lists read here; if the engine file loses one, the census says so instead of counting silently.
    for need in ("SIGNED_EXACT_K2", "SIGNED_EXACT_K2P"):
        if not re.search(r"pub const %s: &\[&str\]" % need, s):
            sys.stderr.write("footer-truth: %s is missing from server/rust/ansign_core.rs\n" % need)
    return {n for n in names if n.endswith(".")}, {n for n in names if not n.endswith(".")}

def rule52_unproven():
    """RULE 52 = SOURCE OF TRUTH with the footer (his 25 Dec 2026 05:33 word: "AB SE FOOTER AUR RULE 52 SOURCE OF TRUTH HAI GATES KO RULE 52 SARA
    DAI DO"). Every ENTRY of docs/claude/RULE-52-COMBO-LAW-24NOV.md (all of them, from the first) must be proven in real code NOW: one of its gate ids is
    ok in TECH-LAW-GATE.json, points at a code file (never .md) and its text is really in that file; or the entry says NOT APPLIED with his reason.
    The LIVE TECHNOLOGY LIST of the same file is held by the gate check TECH STACK REGISTRY. Returns the entries that are not proven."""
    g = {c["id"]: c for c in json.load(open(os.path.join(ROOT, "docs/claude/TECH-LAW-GATE.json")))["checks"]}
    out = []
    for l in open(os.path.join(ROOT, "docs/claude/RULE-52-COMBO-LAW-24NOV.md"), errors="ignore").read().splitlines():
        if not re.match(r"^\s*(?:-\s*)?[A-Z]+(?:-[A-Z]+)* ENTRY\b", l):
            continue
        if "NOT APPLIED" in l and "WHERE IT BECAME CODE" not in l:
            continue
        ok = False
        for i in re.findall(r"((?:[A-Z0-9]+-)+\d+)", l):
            c = g.get(i)
            f = c and os.path.join(ROOT, c.get("file", ""))
            if c and c.get("status") == "ok" and c.get("must") and not c["file"].endswith(".md") and os.path.exists(f) and c["must"] in open(f, errors="ignore").read():
                ok = True
                break
        if not ok:
            out.append(l.strip().lstrip("- ")[:60])
    return out

# K11.1 ATT-30 PLAIN-READER CENSUS (his 25 Dec 2026 05:50 and 06:08 words): every program that reads the attachment store must open files through the
# shared opener (attroad_glue::open_*), or be closed. A known reader without its marker counts; a NEW program that reads the store and is not on this
# list counts too. E279 refuses to switch the sealer on while the recorded count is above 0; the gate refuses a rise of this count.
ATTACH_READERS = {
    "server/rust/attach_glue.rs": "attroad_glue::open_stream(",
    "server/rust/mail_glue.rs": "attroad_glue::open_whole(",
    "server/rust/export_glue.rs": "attroad_glue::open_stream(",
    "server/rust/attvault_glue.rs": "attroad_glue::open_stream(",   # V14-17 (26 Dec 2026): the move to a new storage proves every file through the opener
    "server/routes/mail.ts": "BUN_SENDER_CLOSED = true",
    "server/mail-worker.ts": "BUN_WORKER_CLOSED = true",
}
# programs that touch the store but are not readers of stored mail files: the opener itself, the parts staging, the inbound writer, the evidence store
ATTACH_NOT_READERS = {"server/rust/attroad_glue.rs", "server/rust/attachup_glue.rs", "server/rust/inbound_attach.rs", "server/rust/evidence_glue.rs"}

def attach_plain_readers():
    bad = []
    for f, mark in ATTACH_READERS.items():
        t = open(os.path.join(ROOT, f), errors="ignore").read() if os.path.exists(os.path.join(ROOT, f)) else ""
        if mark not in t:
            bad.append(f)
    for f in sorted(os.listdir(os.path.join(ROOT, "server/rust"))):
        p = "server/rust/" + f
        if not f.endswith(".rs") or p in ATTACH_READERS or p in ATTACH_NOT_READERS:
            continue
        t = open(os.path.join(ROOT, p), errors="ignore").read()
        if ("ATTACH_DIR" in t or "attach_root()" in t) and re.search(r"tokio::fs::(read|File::open)|std::fs::(read|File::open)", t):
            bad.append(p)
    return bad

# K11.1 ATT-37 and the Files footer line: every awam attachment upload goes by parts with proof, every download is verified part by part.
def files_without_proof():
    need = {"src/lib/mail-attachments.ts": ["chunkedUpload(", "downloadVerified("], "src/lib/appeal-evidence.ts": ["chunkedUpload("]}
    n = 0
    for f, marks in need.items():
        t = open(os.path.join(ROOT, f), errors="ignore").read() if os.path.exists(os.path.join(ROOT, f)) else ""
        n += sum(1 for m in marks if m not in t)
    return n

def measure():
    global _FOUNDER_PROCS
    _FOUNDER_PROCS = _founder_procs()
    pre, exact = signed_rules()
    unsigned, other, old_awam, old_chat, http_file, http_file_chat = set(), set(), 0, 0, 0, 0
    old_ai, ai_files = 0, 0
    for p, text in awam_sources():
        chat = is_chat(p)
        n_old = len(re.findall(r"""["'`]/api/""", text))
        if is_ai(p):
            old_ai += n_old; ai_files += 1
            for m in re.findall(r"""\brpc(?:OrRest|Verified)?(?:<[^()]*?>)?\(\s*["'`]([a-z][A-Za-z0-9_.]*)["'`]""", text):
                other.add(m)
            continue
        # a file road that never tries WebTransport: an XHR upload, or a fetch of a /file/ download door
        n_file = len(re.findall(r"new XMLHttpRequest\(", text)) + len(re.findall(r"fetch\(\s*`[^`]*/file/(?:download|attach/get)", text))
        if chat:
            old_chat += n_old; http_file_chat += n_file
        else:
            old_awam += n_old; http_file += n_file
            for m in sorted(set(re.findall(r"""\brpc(?:OrRest|Verified)?(?:<[^()]*?>)?\(\s*["'`]([a-z][A-Za-z0-9_.]*)["'`]""", text)) | named_doors(text)):
                if m.startswith("chat.") or m.startswith("call."):
                    continue
                if m in exact or any(m.startswith(x) for x in pre):
                    continue
                if m.split(".")[0] in OTHER_SIDES or m in _FOUNDER_PROCS:
                    other.add(m)
                    continue
                unsigned.add(m)
    wimse_src = open(os.path.join(ROOT, "server/rust/polar-payment/intentcheckout.rs"), errors="ignore").read()
    wimse_open = 0 if re.search(r'_\s*=>\s*"enforce"', wimse_src) else 1
    return {
        "kernel_unsigned_doors": len(unsigned), "_unsigned_names": sorted(unsigned), "_moved_to_founder": len(_FOUNDER_PROCS & other),
        "old_road_awam": old_awam, "http_only_file_roads": http_file, "wimse_not_enforced": wimse_open,
        "rule52_unproven": len(rule52_unproven()), "_rule52_names": rule52_unproven(),
        "other_side_unsigned_doors": len(other), "ai_product_old_road": old_ai, "anexochat_old_road": old_chat, "anexochat_http_only_file_roads": http_file_chat,
        "anexochat_line_not_coming_soon": 0 if re.search(r'where: "ANEXOCHAT TECHNOLOGY", what: "[^"]*Coming soon"', open(os.path.join(ROOT, "src/components/site/SiteFooter.tsx"), errors="ignore").read()) else 1,
        "attach_plain_readers": len(attach_plain_readers()), "_attach_reader_names": attach_plain_readers(), "files_without_proof": files_without_proof(),
    }

# 1 Jan 2027: the census read only rpc("area.door", ...) with the name inside the call. A door whose name stands in a variable, a hook or a table
# (the checkout, the invoices, the integrations) was never seen, and the count said 0 while sixteen answers went without a signature.
# Now every quoted name in the awam browser code that the engine also knows is a door, unless it stands here with its reason. A new name counts at once.
NOT_DOORS = {
    "kernel.ticket": "gives the session its key before any answer can be checked", "kernel.report": "a note to the engine, its answer is never shown",
    "notify.focus": "the name of a setting", "deal.stage": "the name of a rule's trigger", "member.revoke": "a word of the record", "member.role": "a word of the record",
    "support.access": "a word of the record", "founder.expiry.watch": "founder side", "anexochat.anexomail.com": "an address", "anexomail.com": "an address",
    "www.anexomail.com": "an address", "anexomail.ics": "a file name", "polar.sh": "an address",
}
_ENGINE = None
def _engine_names():
    global _ENGINE
    if _ENGINE is None:
        _ENGINE, d = set(), os.path.join(ROOT, "server/rust")
        for f in os.listdir(d):
            if f.endswith(".rs"):
                _ENGINE |= set(re.findall(r'"([a-z][A-Za-z0-9]*(?:\.[A-Za-z0-9]+)+)"', open(os.path.join(d, f), errors="ignore").read()))
    return _ENGINE
def named_doors(text):
    return {d for d in re.findall(r"""["'`]([a-z][A-Za-z0-9]*(?:\.[A-Za-z0-9]+)+)["'`]""", text) if d in _engine_names() and d not in NOT_DOORS}

# which measure decides which footer line (key = the footer's own "where" text). A footer line with no entry here FAILS the gate:
# the footer is the source of truth, so a new line on the footer must be measured before anything is committed.
RULES = {
    "Built into your browser": (["kernel_unsigned_doors"], "screens' doors whose answer is not signed (so the kernel cannot check it)"),
    "Backend Engine": (["old_road_awam", "http_only_file_roads"], "old-server paths + file roads that never try WebTransport (ANEXOChat counted apart)"),
    "Advance Network Layer": (["wimse_not_enforced"], "WIMSE only observes (1) or enforces (0); MoQ = APNI BARI with ANEXOChat (P11)"),
    "Transport security": ([], "proved: P6 and P12 (his pastes, AES-128 and TLS 1.2 refused, X25519MLKEM768 negotiated)"),
    "Signatures": ([], "proved: P4 (answers Ed25519 AND ML-DSA-65), E260 to E262 (OpenPGP PQC keys and lock)"),
    "Mail keys": ([], "proved: E261 key log and N3 signature check (his pastes, live Chrome)"),
    "Mail trust": ([], "proved: E273, E274, public MTA-STS policy 200, DMARC p=reject (his paste, live Chrome)"),
    "Sessions": ([], "proved: passkeys live, DBSC enforced (his paste 24 Dec)"),
    "Cryptographic proofs": (["attach_plain_readers", "files_without_proof"], "SHA-256 + SHA-512 chains (E225, E265, E279), dual-signed answers (P4 proof), RFC 9162 heads; counted: store readers off the opener + file roads without part proof"),
    "Data": ([], "proved: PostgreSQL 17 (the footer line is refused by E280 unless the database runs 17), forced RLS, append-only audit tables with ENABLE ALWAYS walls (CHECK files on his server)"),
    "Website": ([], "proved: package.json and imports (React 19, Vite 8, Tailwind 4, Framer Motion, GSAP, Three.js)"),
    "Files": ([], "proved: Storage Box and ClamAV on every attachment (his pastes)"),
    "ANEXOCHAT TECHNOLOGY": (["anexochat_line_not_coming_soon"], "P11, his word: the line must say Coming soon until that technology is in code (0 = it says so)"),
}

def rows():
    m = measure()
    out = []
    for where, what in footer_lines():
        keys, note = RULES.get(where, (None, "NOT MEASURED: add a rule for this footer line in footer-truth.py"))
        n = None if keys is None else sum(m[k] for k in keys)
        state = "NOT MEASURED" if n is None else ("SACH" if n == 0 else f"KHULI {n}")
        out.append({"where": where, "what": what, "state": state, "count": n, "parts": {k: m[k] for k in (keys or [])}, "note": note})
    return out, m

def summary(r=None):
    """The one line every record must carry, word for word (the gate compares it)."""
    r = r or rows()[0]
    g = {x["where"]: x["count"] for x in r}
    return f"FOOTER-TRUTH: kernel={g.get('Built into your browser')} road={g.get('Backend Engine')} wimse={g.get('Advance Network Layer')} sach={sum(1 for x in r if x['state'] == 'SACH')}/{len(r)} r52={len(rule52_unproven())}"

def main():
    r, m = rows()
    if "--summary" in sys.argv:
        print(summary(r))
        return
    if "--json" in sys.argv:
        print(json.dumps({"rows": r, "measure": m}))
        return
    if "--lower" in sys.argv:
        led = json.load(open(LEDGER)) if os.path.exists(LEDGER) else {"_why": "", "counts": {}}
        led["_why"] = "FOOTER TRUTH (his 25 Dec 2026 05:07): the count behind every awam footer line; rules-gate FOOTER TRUTH refuses a commit when one rises. Only footer-truth.py --lower writes here, and only downward."
        for k, v in m.items():
            if k.startswith("_"):
                continue
            old = led["counts"].get(k)
            if old is None or v < old:
                led["counts"][k] = v
        json.dump(led, open(LEDGER, "w"), indent=1)
        print("ledger:", json.dumps(led["counts"]))
        return
    print("## FOOTER TRUTH: har footer line ki ginti code se (0 = SACH; ginti sirf neeche ja sakti hai; KHULI line kabhi GREEN nahi)")
    for x in r:
        parts = ", ".join(f"{k}={v}" for k, v in x["parts"].items())
        print(f"  {x['where']:<24} | {x['state']:<12} | {parts or '-'} | {x['note']}")
    print(f"  APNI BARI (P11, his word)  | ANEXOChat old-server paths {m['anexochat_old_road']}, ANEXOChat file roads on HTTP only {m['anexochat_http_only_file_roads']}; Media over QUIC not in code")
    print(f"  ALAG SIDE: AI PRODUCT (his 05:26 word, never human) | old-server paths {m['ai_product_old_road']}; AI and founder unsigned doors {m['other_side_unsigned_doors']} (shown, never in the awam count)")
    print(f"  RULE 52 (source of truth) | {'SACH' if not m['rule52_unproven'] else 'KHULI ' + str(m['rule52_unproven'])} | entries not proven in code now: " + "; ".join(n[:40] for n in m["_rule52_names"]))
    print(f"  K11.1 READER CENSUS (ATT-30) | {'SACH' if not m['attach_plain_readers'] else 'KHULI ' + str(m['attach_plain_readers'])} | " + (", ".join(m["_attach_reader_names"]) or "every reader opens through attroad_glue"))
    print("  " + summary(r))
    if m["_unsigned_names"]:
        print("  unsigned doors: " + ", ".join(m["_unsigned_names"]))

if __name__ == "__main__":
    main()
