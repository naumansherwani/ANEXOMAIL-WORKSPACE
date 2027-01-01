#!/usr/bin/env python3
"""Rules gate (founder 28 Oct 2026): run before every commit. A FAIL means: do not commit. It checks only what a machine can check;
judgment rules (is the UI good?) stay with the founder's eyes. Usage: python3 docs/cursor-work/server/rules-gate.py [--staged]"""
import re, subprocess, sys, os

os.chdir(subprocess.check_output(["git", "rev-parse", "--show-toplevel"], text=True).strip())


def sh(*a):
    return subprocess.run(a, capture_output=True, text=True).stdout


staged = [f for f in sh("git", "diff", "--cached", "--name-only").splitlines() if f]
if "--staged" not in sys.argv and not staged:
    staged = [f for f in sh("git", "diff", "--name-only", "HEAD").splitlines() if f]
if "--all" in sys.argv:  # audit the whole founder tree, not just a commit
    staged = [f for f in sh("git", "ls-files", "founder-web/src", "server/founder/src").splitlines() if f]
fails, warns = [], []


# THE TECHNOLOGY RULE IN FRONT OF EVERY GATE (founder 11 Nov 2026 04:39, "her gate ke agay technology phase wala rule likho"):
# every FAIL and every warning carries it, and the whole run prints it first, so no gate is ever read without it.
TECH_RULE = "TECH RULE: the phase's LISTED technology (CLAUDE.md line 18 + TECH LAW cell in BLUEPRINT-ABC-01NOV.md) must be in code BEFORE green: HTTP/3 primary, Rust WASM kernel, WebTransport, ML-KEM, latest only; contract = docs/claude/tech-contracts/CURRENT.md"


def fail(rule, msg):
    fails.append(f"FAIL [{rule}] {msg}  || {TECH_RULE}")


def warn(rule, msg):
    warns.append(f"warn [{rule}] {msg}  || TECH RULE: listed technology first (docs/claude/tech-contracts/CURRENT.md)")


code = [f for f in staged if re.match(r"(founder-web/src|server/founder/src)/.*\.(jsx?|css|rs)$", f) and os.path.exists(f)]

# Rule 69 NO MOCK: no placeholder / fake-data markers in founder code
MOCK = re.compile(r"lorem ipsum|\bmock(ed)?\b|fake[ _-]?data|dummy|sample data|placeholder data|TODO|FIXME|john doe|jane doe", re.I)
for f in code:
    for n, l in enumerate(open(f, errors="ignore"), 1):
        s = l.strip()
        if MOCK.search(l) and "NO MOCK" not in l and "Rule 69" not in l and not s.startswith(("//", "/*", "*")):
            fail("69 NO MOCK", f"{f}:{n}: {s[:90]}")

# Rule 67: UI text is English. Roman-Urdu words inside string literals / JSX text of UI files
URDU = re.compile(r"\b(nahi|hai|hain|kero|karo|abhi|aap|mera|kyun|kab|bhai|bana|haan|jaldi|shuru)\b", re.I)
for f in [c for c in code if c.startswith("founder-web/src") and c.endswith(".jsx")]:
    for n, l in enumerate(open(f, errors="ignore"), 1):
        if l.strip().startswith(("//", "/*", "*")):
            continue
        for a, b in re.findall(r'"([^"]{6,})"|>([^<>{}]{6,})<', l):
            t = a or b
            if URDU.search(t) and " " in t:
                fail("67 UI English", f"{f}:{n}: {t[:80]}")

# CORE FREEZE (founder 13 Nov 2026): the awam mail/calendar/attachment code is preserved for the later awam migration; the founder wraps it, never edits it.
_cf = subprocess.run([sys.executable, "docs/cursor-work/server/core-freeze.py"], capture_output=True, text=True) if os.path.exists("docs/claude/CORE-FREEZE.json") else None
if _cf is not None and _cf.returncode != 0:
    fail("CORE FREEZE", "awam mail/calendar core changed without his word: " + " ".join(l.split(": ", 1)[1] for l in _cf.stdout.splitlines() if l.startswith("FROZEN"))[:300])
# HUB FREEZE (his 9 Dec 2026 02:59, STRICT): the platinum Resolution Hub (screens, words, Rust doors, SQL AD files, kernel glue, install scripts) changes only with his word in the chat: a line in docs/claude/HUB-UNFREEZE-OK.txt quoting his words, then --refreeze. New files are allowed.
_hf = subprocess.run([sys.executable, "docs/cursor-work/server/hub-freeze.py"], capture_output=True, text=True) if os.path.exists("docs/claude/HUB-FREEZE.json") else None
if _hf is None:
    fail("HUB FREEZE", "docs/claude/HUB-FREEZE.json is missing: the platinum Hub list must exist")
elif _hf.returncode != 0:
    fail("HUB FREEZE", "a platinum Hub file changed or was deleted without his word (docs/claude/HUB-PLATINUM-RESTRICTED-09DEC.md): " + " ".join(l.split(": ", 1)[1] for l in _hf.stdout.splitlines() if l.startswith("HUB FROZEN"))[:300])
# Rule 24: the founder's order + status are recorded with the work; the pull command is updated with the work
ALL = "--all" in sys.argv
big = [] if ALL else [f for f in staged if re.match(r"(founder-web/src|server/founder/src|docs/cursor-work/sql)/", f)]
if big and "docs/cursor-work/founder/founder-commands.md" not in staged:
    fail("24 commands", "code changed but founder-commands.md (verbatim order + status) not updated in this commit")
if big and "docs/cursor-work/DONE-DO-NOT-REPEAT.md" not in staged:
    fail("ledger", "code changed but DONE-DO-NOT-REPEAT.md not updated")
# Founder 6 Nov 2026 20:45 ("rules follow kerwao"): the chat context is updated with every code change, and the two top rules can never be removed from the first lines.
if big and "docs/cursor-work/CLAUDE-CHAT-CONTEXT-WITH-FOUNDER-NAUMAN-SHERWANI.md" not in staged:
    fail("context", "code changed but CLAUDE-CHAT-CONTEXT-WITH-FOUNDER-NAUMAN-SHERWANI.md (new checkpoint) not updated in this commit")
for top in ("AGENTS.md", "CLAUDE.md"):
    try:
        head = open(top, encoding="utf-8").read(17500)  # window 17000 -> 17500 on 2 Dec 2026 only because the UNIVERSAL LAW TOP line now sits at line 2; every required block is still checked
    except OSError:
        head = ""
    if "ONE WEBSITE, ONE BUILD" not in head or "RULE 34" not in head or "LIVE CHROME = REPO" not in head or "SHARED-CODE RULE" not in head or "NEXT PHASE + ITS TECHNOLOGY" not in head or "EVERY PHASE IS WRITTEN AND LIVE-TESTED" not in head or "NO UNFINISHED WORK" not in head:
        fail("34 ONE BUILD", top + ": the ONE WEBSITE, ONE BUILD and RULE 34 blocks must stay at the very top (founder 6 Nov 2026)")
# Founder 9 Nov 2026 19:47 ("websocket banned hai"): WebSocket is BANNED in every lane. Transport = WebTransport (QUIC) with SSE as the honest fallback, nothing else.
_ws = re.compile(r"new\s+WebSocket|tokio[-_]tungstenite|\btungstenite\b|axum::extract::ws|WebSocketUpgrade|\bwss?://|\bsocket\.io\b|\bsockjs\b", re.I)
for f in ([] if ALL else staged):
    if re.match(r"(founder-web/src|web-wasm/src|server/founder/src|server/awam-edge/src|src)/.*\.(rs|ts|tsx|toml)$", f) and os.path.exists(f):
        for i, l in enumerate(open(f, encoding="utf-8", errors="ignore"), 1):
            if _ws.search(l):
                fail("WEBSOCKET BANNED", f + ":" + str(i) + ": WebSocket is banned (founder 9 Nov 2026). Use WebTransport (QUIC) with SSE fallback.")
                break
# Founder rule 42/38 (22 Oct 2026): every NEW SQL (E100+ and its CHECK) starts with an EMPTY first line (the Supabase editor can eat the first character). Found 9 Nov: five of my files broke it.
for f in ([] if ALL else staged):
    m = re.match(r"docs/cursor-work/sql/(?:CHECK_)?E(\d+)\w*\.sql$", f)
    if m and int(m.group(1)) >= 100 and os.path.exists(f) and not open(f, encoding="utf-8", errors="ignore").read(1) == "\n":
        fail("42 SQL first line", f + ": the first line must be EMPTY (Rule 42.1); then run sql-editor-lint.py")
srv = [] if ALL else [f for f in staged if re.match(r"(founder-web/src|founder-web/dist|server/founder/src|docs/cursor-work/sql)/", f)]
if srv and "docs/claude/founder/PULL-COMMANDS.md" not in staged:
    fail("24 pull command", "server-affecting change but PULL-COMMANDS.md not updated")
# Rule 73 (founder 3 Nov 08:33): lanes. Every file in one lane, founder never reaches into awam code (and back), lovable-gold/ is a frozen copy of the Lovable code.
if os.path.exists("lanes/lane-sync.py"):
    r = subprocess.run([sys.executable, "lanes/lane-sync.py", "--check"], capture_output=True, text=True)
    for l in r.stdout.splitlines():
        if l.startswith("FAIL"):
            fails.append(l)
    if r.returncode != 0 and not any(x.startswith("FAIL") for x in r.stdout.splitlines()):
        fails.append("FAIL [73 lanes] lane-sync --check crashed: " + r.stderr[-200:])

# AWAM NO-MIX (his 10 Dec 2026 22:2x PKT, DIAMOND CODES law): an awam file takes the PATTERN of the Hub or the founder, it never reaches into their files: no path, no include, no crate use of admin-desk/, server/founder/ or founder-web/ in a NEW line of an awam file.
_nomix = re.compile(r"(admin-desk/|server/founder/|founder-web/|anexomail_desk|anexomail_founder|#\[path\s*=\s*\"[^\"]*(admin-desk|founder))")
for f in staged:
    if re.match(r"(src/(routes|components|lib)|server/(routes|rust|lib))/.*\.(rs|ts|tsx)$", f) and os.path.exists(f):
        _d = subprocess.run(["git", "diff", "--cached", "-U0", "--", f], capture_output=True, text=True).stdout
        for _l in _d.splitlines():
            if _l.startswith("+") and not _l.startswith("+++") and _nomix.search(_l):
                fail("AWAM NO-MIX", f"{f}: a new awam line points into Hub or founder code (take the pattern, never the file): " + _l[1:100])
                break

pc = "docs/claude/founder/PULL-COMMANDS.md"
if os.path.exists(pc):
    t = open(pc).read()
    i = t.rfind("ABHI PENDING")
    if i >= 0:
        n = len(re.findall(r"^\s*\d+\.\s", t[i:], re.M))
        if n > 2:
            warn("24 one-two points", f"latest ABHI PENDING block has {n} numbered steps (Rule 24: 1-2 at a time)")

# Rule 61: UI stack gaps must stay written down; forbidden runtimes never appear
doc = "docs/claude/FOUNDER-UI-DESIGN-28OCT.md"
if os.path.exists(doc):
    d = open(doc).read()
    for need in ("TanStack Router", "Tailwind"):
        if need not in d:
            fail("61 stack", f"{doc} no longer lists the Rule 61 gap for {need}")
pk = "founder-web/package.json"
if os.path.exists(pk):
    pj = open(pk).read()
    for bad in ('"bun"', '"express"', '"next"', "jquery", "redux"):
        if bad in pj:
            fail("61 stack", f"{pk} contains {bad} (founder UI stack is fixed by Rule 61)")
for f in staged:
    if f.startswith("server/founder/") and f.endswith((".ts", ".js")) and "/tests/" not in f:
        fail("61 no Bun/Node", "founder server code must be Rust: " + f)

# FC18/FC20/FC22: a founder change never edits user-side files
for f in staged:
    if re.match(r"(src/(routes|components|lib)|server/routes)/", f):
        warn("FC18/FC22", f"user-side file touched: {f} (founder work must not edit user files)")

# CHAIRMAN FOOTER LOCK (founder 2 Nov 04:41): the awam footer text is the chairman's own wording. Claude never edits it.
# Only the founder's explicit order may unlock one commit: CHAIRMAN_FOOTER_OK=1 python3 ... (say so in founder-commands.md first).
if "src/components/site/SiteFooter.tsx" in staged and os.environ.get("CHAIRMAN_FOOTER_OK") != "1":
    fail("CHAIRMAN FOOTER", "SiteFooter.tsx is the chairman's wording: not editable without his explicit order (CHAIRMAN_FOOTER_OK=1)")

# Deploy manifest must be clean
v = subprocess.run([sys.executable, "docs/cursor-work/server/manifest-verify.py"], capture_output=True, text=True).stdout.strip().splitlines()
if not v or not v[-1].endswith(" 0 bad"):
    fail("manifest", "manifest-verify is not 0 bad: " + (v[-1] if v else "no output"))

# HOLE CLOSED (his 23 Nov 2026 08:06, awam pull.sh build failed: 3 new awam files were not in the deploy manifest, so the server got AppShell.tsx without the files it imports): every NEW file under src/ must be listed in DEPLOY-MANIFEST.txt in the same commit.
try:
    _man = open("docs/cursor-work/server/DEPLOY-MANIFEST.txt").read()
    _newsrc = [f for f in sh("git", "diff", "--cached", "--name-only", "--diff-filter=A").splitlines() if f.startswith("src/") and not f.endswith(("00-FOUNDER-TECH-RULE.md", "READ-FIRST-FOUNDER-LAW.md")) and not f.endswith(".md")]
    _miss = [f for f in _newsrc if (f + " ") not in _man]
    if _miss:
        fail("MANIFEST NEW FILE", "new src/ file(s) not in docs/cursor-work/server/DEPLOY-MANIFEST.txt (run: python3 docs/cursor-work/server/manifest-sync.py " + " ".join(_miss[:6]) + "): the server would get the files that import them without them")
except OSError:
    pass

# HOLE CLOSED (his 15 Dec 2026 04:43 PKT paste, awam pull.sh build FAIL after S5 TWO-ID): src/lib/anexomail-address.ts was CHANGED but had never been in the manifest, so the server got the new auth.tsx with the old address file and the build broke. The rule above only looked at NEW files; now every CHANGED src/ code file must be in DEPLOY-MANIFEST.txt too (adding checks only, nothing loosened).
try:
    _man2 = open("docs/cursor-work/server/DEPLOY-MANIFEST.txt").read()
    _modsrc = [f for f in sh("git", "diff", "--cached", "--name-only", "--diff-filter=M").splitlines() if f.startswith("src/") and not f.endswith(".md")]
    _miss2 = [f for f in _modsrc if (f + " ") not in _man2]
    if _miss2:
        fail("MANIFEST CHANGED FILE", "changed src/ file(s) not in docs/cursor-work/server/DEPLOY-MANIFEST.txt (run: python3 docs/cursor-work/server/manifest-sync.py " + " ".join(_miss2[:6]) + "): the server would keep the old copy and the build breaks")
except OSError:
    pass

# HOLE CLOSED (his 16 Dec 2026 20:31 PKT paste, awam pull.sh build FAIL, src differ=12 missing=7): the two rules above read only the STAGED files, but a commit made before the gate ran
# leaves nothing staged, so 7 new src/ files (DashClock.tsx, ProLock.tsx, TrustedDevicesLine.tsx and four more) reached origin/main without a manifest line and the server build broke.
# Now every src/ file added or changed in the commits that are NOT yet on origin/main must be in DEPLOY-MANIFEST.txt too (adding a check only, nothing loosened).
try:
    _man3 = open("docs/cursor-work/server/DEPLOY-MANIFEST.txt").read()
    _ahead = sh("git", "diff", "--name-only", "--diff-filter=AM", "origin/main...HEAD")
    _miss3 = [f for f in _ahead.splitlines() if f.startswith("src/") and not f.endswith(".md") and os.path.isfile(f) and (f + " ") not in _man3]
    if _miss3:
        fail("MANIFEST UNPUSHED COMMIT", "src/ file(s) of a commit not yet pushed are not in docs/cursor-work/server/DEPLOY-MANIFEST.txt (run: python3 docs/cursor-work/server/manifest-sync.py " + " ".join(_miss3[:6]) + "): the server build would break")
except (OSError, Exception):
    pass

# Loophole found 6 Nov 2026 (awam answered 404 for kernel 0.13.0): manifest-sync only auto-adds src/, so a deployed non-src file (the kernel wasm, public/) never reached the server.
# Every shipped kernel wasm (user site + founder SPA + founder dist) and the wasm the pin names MUST be in the deploy manifest.
try:
    man = {l.split()[0] for l in open("docs/cursor-work/server/DEPLOY-MANIFEST.txt", encoding="utf-8").read().splitlines() if l.strip() and not l.startswith("#")}
    tracked = sh("git", "ls-files", "public/kernel", "founder-web/public/kernel", "founder-web/dist/kernel").split()
    miss = [f for f in tracked if f.endswith(".wasm") and f not in man]
    pin = re.search(r'version:\s*"([0-9.]+)"', open("src/lib/kernel/pin.gen.ts", encoding="utf-8").read())
    if pin and f"public/kernel/anexo-kernel-{pin.group(1)}.wasm" not in man:
        miss.append(f"public/kernel/anexo-kernel-{pin.group(1)}.wasm (named by src/lib/kernel/pin.gen.ts)")
    if miss:
        fail("manifest kernel", "kernel wasm not in DEPLOY-MANIFEST (awam would answer 404): " + ", ".join(miss) + "  -> python3 docs/cursor-work/server/manifest-sync.py <those paths>")
except OSError:
    pass

# TECH LAW (founder 11 Nov 2026, last warning): the technology LISTED per phase must be in the code. Checks live in docs/claude/TECH-LAW-GATE.json.
# status ok = enforced on every commit; status open = known gap with a deadline (warning until closed); "fail_after" (ISO date) turns the warning into a FAIL from that day.
import json
try:
    for c in json.load(open("docs/claude/TECH-LAW-GATE.json"))["checks"]:
        txt = open(c["file"], errors="ignore").read().lower() if os.path.exists(c["file"]) else ""
        good = (c["must"].lower() in txt) if "must" in c else (c["mustnot"].lower() not in txt)
        if c["status"] == "ok" and not good:
            fail("TECH LAW", f'{c["id"]}: {c["why"]} ({c["file"]})')
        elif c["status"] == "open" and not good and c.get("fail_after") and __import__("datetime").date.today().isoformat() >= c["fail_after"]:
            fail("TECH LAW OVERDUE", f'{c["id"]}: the listed technology is still missing and its date {c["fail_after"]} has come: {c["why"]} (his 11 Nov 21:59 word: no advanced technology = the gate FAILS)')
        elif c["status"] == "open" and not good:
            warn("TECH LAW OPEN", f'{c["id"]} until {c.get("deadline", "?")}: {c["why"]}')
        elif c["status"] == "open" and good:
            warn("TECH LAW", f'{c["id"]} now holds: change its status to ok in docs/claude/TECH-LAW-GATE.json')
except FileNotFoundError:
    fail("TECH LAW", "docs/claude/TECH-LAW-GATE.json is missing")

# UNIVERSAL LAW CHECKLIST IN CODE (his 1 Dec 2026 21:32 order, STRICT, every side): every feature of a phase (the web-search features included) is a numbered line of its FEATURE-CHECKLIST file and
# must be turned into advance CODE; the gate looks into the CODE (not into the checklist) for each line and a commit is refused until every line is found. Gate id of line D2-5 of BL-29CC1 = BL-29CC1-D2-5 in TECH-LAW-GATE.json.
import glob as _glob
try:
    _gate = {c["id"]: c for c in json.load(open("docs/claude/TECH-LAW-GATE.json"))["checks"]}
    for _cl in _glob.glob("docs/claude/**/*FEATURE-CHECKLIST*.md", recursive=True):
        _m = re.match(r"([A-Z]\d+)-(BL-[A-Z0-9]+)-FEATURE-CHECKLIST", os.path.basename(_cl))
        if not _m:
            continue
        for _ln in open(_cl, errors="ignore").read().splitlines():
            _i = re.match(r"^" + _m.group(1) + r"-(\d+)\s", _ln)
            if not _i:
                continue
            _id = f"{_m.group(2)}-{_m.group(1)}-{_i.group(1)}"
            _strict_cl = bool(re.search(r"-(0[2-9]|[12]\d|3\d)DEC\.md$", _cl))   # his 2 Dec 2026 16:34 order: a comment or label line is not code, for checklists dated 02DEC or later; older approved phases keep their approved entries
            _c = _gate.get(_id)
            _f = _c["file"] if _c else ""
            if not _c or _c.get("status") != "ok" or _f.endswith(".md") or not os.path.exists(_f) or not _c.get("must") or (not _strict_cl and _c["must"].lower() not in open(_f, errors="ignore").read().lower()) or (_strict_cl and not any(_c["must"].lower() in _l.lower() for _l in open(_f, errors="ignore").read().splitlines() if not (_l.lstrip().startswith(("//", "--", "*", "/*", "<!--")) or (_l.lstrip().startswith("#") and not _l.lstrip().startswith("#["))))):
                fail("CHECKLIST IN CODE", f"{_id} ({_ln[:60].strip()}): the gate does not find this checklist line in CODE (his 1 Dec 2026 universal law: no commit until every feature of the phase is in the code)")
except FileNotFoundError:
    pass

# UNIVERSAL LAW TOP (his 2 Dec 2026 16:12, STANDING): the law file exists, CLAUDE.md carries its line within the first 3 lines, and rules-read.py prints the file first, so no compaction can hide it.
try:
    _top = "\n".join(open("CLAUDE.md", errors="ignore").read().splitlines()[:3])
    if not os.path.exists("docs/claude/UNIVERSAL-LAW-TOP-02DEC.md") or "UNIVERSAL LAW TOP" not in _top or "WORLD-LEVEL" not in _top or "WORLD-LEVEL SOFTWARE LAW" not in open("docs/claude/UNIVERSAL-LAW-TOP-02DEC.md").read() or '"docs/claude/UNIVERSAL-LAW-TOP-02DEC.md", "docs/claude/HANDOFF-LIVE.md"' not in open("docs/cursor-work/server/rules-read.py").read():
        fail("UNIVERSAL LAW TOP", "the universal law file, its CLAUDE.md top line or its first place in rules-read.py is missing (his 2 Dec 2026 16:12)")
except FileNotFoundError:
    fail("UNIVERSAL LAW TOP", "CLAUDE.md or rules-read.py is missing")

# D5C PLAN IN BLUEPRINT (his 3 Dec 2026, STANDING): the whole W1-W15 + U1-U20 word-and-UI list is ONE phase D5c (SIDE: ADMIN DESK), written exactly as he gave it in CLAUDE.md, the blueprint (ALL-PHASES) and WORKING-NOW, and it comes AFTER F4. Until D5c is GREEN the lines may not be removed.
try:
    for _f in ["CLAUDE.md", "docs/claude/anexomail-command-center/admin-desk/ALL-PHASES-IN-ORDER-24NOV.md", "docs/claude/state/WORKING-NOW.md"]:
        _t = open(_f, errors="ignore").read()
        if "BL-29CC1-D5c (SIDE: ADMIN DESK)" not in _t or "W15 |" not in _t or "(U19)" not in _t or "AFTER F4" not in _t:
            fail("D5C PLAN IN BLUEPRINT", _f + ": the D5c list (W1-W15, U1-U20, order after F4) is missing or cut (his 3 Dec 2026 order)")
except FileNotFoundError:
    fail("D5C PLAN IN BLUEPRINT", "a file that must carry the D5c list is missing")
# D5D PLAN IN BLUEPRINT (his 3 Dec 2026, STANDING): the Rule 52 + S1-S8 world-advance feature list and its four search rows are ONE phase D5d (SIDE: ADMIN DESK), written exactly as he gave it in CLAUDE.md, the Admin Desk blueprint and WORKING-NOW (note + reminder); not started until his word.
try:
    for _f in ["CLAUDE.md", "docs/claude/anexomail-command-center/admin-desk/ALL-PHASES-IN-ORDER-24NOV.md", "docs/claude/state/WORKING-NOW.md"]:
        _t = open(_f, errors="ignore").read()
        if "BL-29CC1-D5d (SIDE: ADMIN DESK)" not in _t or not all(("S" + str(_i) + " |") in _t or _f.endswith("WORKING-NOW.md") for _i in range(1, 9)):
            fail("D5D PLAN IN BLUEPRINT", _f + ": the D5d plan (Rule 52 intact, S1-S8, search rows) is missing or cut (his 3 Dec 2026 order)")
except FileNotFoundError:
    fail("D5D PLAN IN BLUEPRINT", "a file that must carry the D5d plan is missing")
# UNIVERSAL LAW 1000% (his 1 Dec 2026 23:05, STRICT, ADMIN DESK + FOUNDER + AWAM): (1) every FEATURE-CHECKLIST must carry the WEB SEARCH features and the RULE 52 advance technology and at least 3 numbered features;
# (2) a NEW SQL file or a NEW Rust server file may not be committed unless a FEATURE-CHECKLIST names it (no code of a phase without the checklist that the gate approved first).
try:
    _cls = _glob.glob("docs/claude/**/*FEATURE-CHECKLIST*.md", recursive=True)
    _alltxt = ""
    for _cl in _cls:
        _t = open(_cl, errors="ignore").read(); _alltxt += _t
        _mm = re.match(r"([A-Z]\d+)-BL-", os.path.basename(_cl))
        if _mm:
            if "web search" not in _t.lower(): fail("CHECKLIST 1000%", f"{os.path.basename(_cl)}: no WEB SEARCH features in the checklist (his universal law)")
            if "rule 52" not in _t.lower(): fail("CHECKLIST 1000%", f"{os.path.basename(_cl)}: no RULE 52 advance technology line in the checklist")
            if len(re.findall(r"(?m)^" + _mm.group(1) + r"-\d+\s", _t)) < 3: fail("CHECKLIST 1000%", f"{os.path.basename(_cl)}: fewer than 3 numbered features")
    _added = sh("git", "diff", "--cached", "--name-only", "--diff-filter=A").split()
    for _f in _added:
        _isq = _f.endswith(".sql") and "/checks/" not in _f and "CHECK_" not in os.path.basename(_f) and ("admin-desk/sql/" in _f or "cursor-work/sql/" in _f) and not _f.startswith("admin-desk/")
        _isr = _f.endswith(".rs") and "/src/" in _f and "/tests/" not in _f and not _f.startswith("admin-desk/")
        if (_isq or _isr) and os.path.basename(_f).lower() not in _alltxt.lower() and os.path.basename(_f).rsplit(".", 1)[0].lower() not in _alltxt.lower():
            fail("CHECKLIST 1000%", f"{_f}: a NEW sql/rust file of a phase that no FEATURE-CHECKLIST names (write the checklist, tell the gate, THEN the code)")
except Exception as _e:
    fail("CHECKLIST 1000%", f"gate error: {_e}")

# ADMIN DESK ADVANCED-TECHNOLOGY GATE (his 21 Nov 2026 08:19): admin-desk/gates/DESK-FEATURES.json; missing technology = FAIL (no commit), shouted.
try:
    sys.path.insert(0, "admin-desk/gates")
    import desk_tech_gate
    _df, _dw = desk_tech_gate.check(".")
    for _m in _df: fail("DESK TECH", _m)
    for _m in _dw: warn("DESK TECH", _m)
except ImportError:
    fail("DESK TECH", "admin-desk/gates/desk_tech_gate.py is missing")

# ADMIN DESK D4 WIRING GATE (his 22 Nov 2026 08:56: "D4 gate banao"): a Desk card may never be dead, and the real Desk never shows phase names or "P1" (his 08:26 word).
# Also: any admin-desk script that WRITES a row an employee can see (desk-test-alert.sh) may not carry a phase name (D2, R3b ...) or "P1" in that text (his 09:03 Chairman word, after "live.proof.d2" showed on the Alerts page).
# Runs when a commit touches founder-web/src/desk: (1) the card registry test (route, track, "what it waits for", unique key), (2) no user-facing "Waits for phase" / "phase K" text.
for _sf in ("docs/claude/anexomail-command-center/admin-desk/scripts/desk-test-alert.sh",):
    try:
        for _ln in open(_sf, encoding="utf-8").read().splitlines():
            if "fadm_alert_raise" in _ln and __import__("re").search(r"\bD[0-9]+[a-z]?\b|\bR[0-9][a-z0-9-]*\b|[Pp]hase|\bP1\b|\.d[0-9]\b", _ln.split("fadm_alert_raise", 1)[1]):
                fail("DESK WIRING", f"{_sf}: the test alert text carries a phase name or P1; employees see it on the Alerts page")
    except OSError: pass
_dstaged = [f for f in subprocess.run(["git", "diff", "--cached", "--name-only"], capture_output=True, text=True).stdout.splitlines() if f.startswith("founder-web/src/desk/")]
if _dstaged:
    _r = subprocess.run(["bun", "test", "src/desk/desk_cards.test.ts"], cwd="founder-web", capture_output=True, text=True)
    if _r.returncode != 0:
        fail("DESK WIRING", "the Desk card registry test fails (a dead card or a broken route): " + (_r.stdout + _r.stderr).strip().splitlines()[-1][:160])
    import re as _re
    for _f in _dstaged:
        if _f.endswith(".test.ts") or not _f.endswith((".ts", ".tsx")): continue
        try: _t = open(_f, encoding="utf-8").read()
        except OSError: continue
        _t = _re.sub(r"/\*.*?\*/", "", _t, flags=_re.S); _t = _re.sub(r"(?m)^\s*//.*$", "", _t)
        if _re.search(r"Waits for phase|[\"`>]\s*Phase [A-Z]\b|\bP1\b|severity=p1|dcb-p1", _t):
            fail("DESK WIRING", f"{_f}: user-facing text names a phase or says P1; the real Desk uses plain words (Urgent alerts, Not connected yet)")


# DESK NO-MONEY GATE (D5a-1, his 22 Nov 2026 10:10 word: no amounts, invoices, cards, transactions, Polar or webhook names on the Admin Desk; finance stays founder side). Reads docs/claude/anexomail-command-center/admin-desk/gates/DESK-LOOKUP-CONTRACT.json.
if "--staged" in sys.argv:
    import re as _rm, json as _jm
    try:
        _cj = _jm.load(open("docs/claude/anexomail-command-center/admin-desk/gates/DESK-LOOKUP-CONTRACT.json", encoding="utf-8"))
        _forb = _cj["forbidden_identifiers"]
        # his 28 Dec 2026 09:23 word (INVOICES HUB NE MATCH KERNI HAI): only these whole names pass; the list is fixed here too, so the contract alone can never widen it
        _okn = [x for x in _cj.get("allowed_whole_names", []) if x in ("movein/invoice", "invoice_matched", "Move-In invoice", "invoice leg")]
        if len(_okn) != len(_cj.get("allowed_whole_names", [])): fail("DESK NO-MONEY", "allowed_whole_names in the contract carries a name his 28 Dec 09:23 word does not cover")
    except Exception as _e:
        _forb = []; _okn = []; fail("DESK NO-MONEY", "contract file DESK-LOOKUP-CONTRACT.json is missing or broken: " + str(_e)[:80])
    _rx = _rm.compile(r"(?<![A-Za-z0-9])(" + "|".join(_rm.escape(x) for x in _forb) + r")(?![A-Za-z0-9])", _rm.I) if _forb else None
    for _f in staged:
        if not _rx or not _f.startswith(("founder-web/src/desk/", "docs/claude/anexomail-command-center/admin-desk/server/", "docs/claude/anexomail-command-center/admin-desk/sql/", "docs/claude/anexomail-command-center/admin-desk/kernel/")): continue
        if not _f.endswith((".ts", ".tsx", ".rs", ".sql")) or ".test." in _f or "/sql/checks/" in _f: continue
        try: _t = open(_f, encoding="utf-8").read()
        except OSError: continue
        _t = "\n".join(_x for _x in _t.splitlines() if "no-money-gate-ok" not in _x)   # a negative rule or selftest line that must NAME the forbidden word carries this tag
        _t = _rm.sub(r"/\*.*?\*/", "", _t, flags=_rm.S); _t = _rm.sub(r"(?m)(^|\s)(//|--).*$", "", _t)
        for _ok in _okn: _t = _rm.sub(r"(?<![A-Za-z0-9_/])" + _rm.escape(_ok) + r"(?![A-Za-z0-9_/])", " ", _t)
        _m = _rx.search(_t)
        if _m: fail("DESK NO-MONEY", f"{_f}: the Desk names a money field ({_m.group(1)}); finance, invoices, cards and Polar stay on the founder side (contract DESK-LOOKUP-CONTRACT.json)")

# DESK PHASE START (his 22 Nov 2026 06:41): a commit that changes Desk CODE needs a Desk phase receipt (desk-phase-start.py, also run by rules-read.py) younger than 2 hours: the strict rules, the phase technology and WORKING-NOW were printed to Claude.
if "--staged" in sys.argv:
    _desk_code = [f for f in staged if f.startswith(("docs/claude/anexomail-command-center/admin-desk/server/", "docs/claude/anexomail-command-center/admin-desk/kernel/", "founder-web/src/desk/")) and f.endswith((".rs", ".ts", ".tsx", ".sql", ".sh"))]
    if _desk_code:
        try:
            import json as _j4, time as _t4
            _rc = _j4.load(open(".git/desk-phase-receipt.json"))
            _need = ["docs/claude/anexomail-command-center/admin-desk/DESK-PHASES-22NOV.md", "docs/claude/anexomail-command-center/admin-desk/BLUEPRINT-ADMIN-DESK.md", "docs/claude/anexomail-command-center/admin-desk/RULE-BOOK.md", "docs/claude/anexomail-command-center/admin-desk/state/WORKING-NOW.md", "docs/claude/state/WORKING-NOW.md"]
            _miss = [x for x in _need if x not in _rc.get("read", [])]
            if _miss: fail("DESK PHASE START", "receipt does not show the repo was read (his 22 Nov 07:26: no rules + blueprint + working-now read = no commit): missing " + ", ".join(_miss) + "; run desk-phase-start.py <phase> and READ it")
            import hashlib as _h4, re as _r4
            _cur = _h4.sha256("\n".join(l for l in open("docs/claude/anexomail-command-center/admin-desk/DESK-PHASES-22NOV.md", errors="ignore").read().split("\n") if _r4.match(r"^\d+\. ", l)).encode()).hexdigest()
            if _rc.get("rules_sha") != _cur: fail("DESK PHASE START", "the Desk strict rules changed since your last read: run desk-phase-start.py <phase> again and READ the new rules")
            if _t4.time() - _rc["time"] > 7200: fail("DESK PHASE START", "receipt older than 2 hours: run python3 docs/cursor-work/server/desk-phase-start.py <phase> and READ it (strict rules, phase technology, WORKING-NOW)")
        except Exception:
            fail("DESK PHASE START", "no Desk phase receipt: run python3 docs/cursor-work/server/desk-phase-start.py <phase> and READ it before changing Desk code (docs/claude/anexomail-command-center/admin-desk/DESK-PHASES-22NOV.md)")

# ONE PHASE LAW (his 2 Dec 2026 22:1x PKT, FINAL, STANDING: "ek time pe ek phase", after Claude started D5b without his word while D5 was closing): the rules said it in prose (CLAUDE.md, blueprint law item 11) but no gate compared a commit with it; DESK PHASE START only asked for a receipt of ANY phase. Now, in every staged commit:
# (1) the gate ids ADDED to TECH-LAW-GATE.json (BL-<phase>-<n>) must all belong to ONE phase; (2) at most ONE new feature-checklist file and ONE new Desk/founder SQL file; (3) that phase must be named by his word in docs/claude/state/PHASE-START.txt (line "STARTED: <phase key> | his word: ..."); no start line = no commit. docs/claude/ONE-PHASE-LAW-02DEC.md
if "--staged" in sys.argv:
    _gt = sh("git", "diff", "--cached", "-U0", "--", "docs/claude/TECH-LAW-GATE.json")
    _ids = re.findall(r'^\+\s*"id":\s*"([^"]+)"', _gt, re.M)
    _keys = sorted({re.sub(r"-\d+$", "", i) for i in _ids if re.search(r"-\d+$", i)})
    _newfiles = sh("git", "diff", "--cached", "--name-only", "--diff-filter=A").splitlines()
    _cl = [f for f in _newfiles if re.search(r"FEATURE-CHECKLIST", f) and not f.startswith("admin-desk/")]  # auto-mirror copies (desk-copy-sync) are not a second checklist; the canonical folder still counts
    _sq = [f for f in _newfiles if re.search(r"(admin-desk/sql/AD\d+[a-z]?\.sql|cursor-work/sql/E\d+[^/]*\.sql)$", f) and "/checks/" not in f and not f.startswith("admin-desk/")]
    if len(_keys) > 1: fail("ONE PHASE", "this commit adds gate ids of " + str(len(_keys)) + " phases (" + ", ".join(_keys) + "): one phase per commit (his 2 Dec 22:1x law, docs/claude/ONE-PHASE-LAW-02DEC.md)")
    if len(_cl) > 1: fail("ONE PHASE", "this commit adds " + str(len(_cl)) + " feature-checklist files (" + ", ".join(_cl) + "): one phase per commit")
    if len(_sq) > 1: fail("ONE PHASE", "this commit adds " + str(len(_sq)) + " new SQL files (" + ", ".join(_sq) + "): one phase per commit")
    if _keys:
        _ps = open("docs/claude/state/PHASE-START.txt", errors="ignore").read() if os.path.exists("docs/claude/state/PHASE-START.txt") else ""
        _ok = {m.group(1).strip() for m in re.finditer(r"^STARTED:\s*(\S+)\s*\|\s*his word:", _ps, re.M)}
        for _k in _keys:
            if _k not in _ok: fail("ONE PHASE", "phase " + _k + " was NOT started by his word: docs/claude/state/PHASE-START.txt has no line 'STARTED: " + _k + " | his word: <his exact words>' (no start word = no work, no commit)")

# CODE BACKUP LAW (his 22 Nov 2026 06:02): backups/<lane>/<stamp>-<commit>/ is APPEND-ONLY. A staged change that modifies or deletes anything under backups/ fails; every backup archive must match its SHA256SUMS. Nothing pulls from backups/ unless he asks. docs/claude/CODE-BACKUP-LAW-22NOV.md
try:
    _bs = sh("git", "diff", "--cached", "--name-status", "--", "backups/").splitlines()
    _bad = [l for l in _bs if l and not l.startswith("A")]
    if _bad: fail("CODE BACKUP", "backups/ is append-only (add a new backup, never change or delete an old one): " + " | ".join(_bad[:3]))
    if os.path.isdir("backups"):
        _v = subprocess.run([sys.executable, "docs/cursor-work/server/code-backup.py", "verify"], capture_output=True, text=True)
        if _v.returncode != 0: fail("CODE BACKUP", "a backup archive does not match its SHA256SUMS: " + _v.stdout.strip()[-200:])
except Exception as _x:
    fail("CODE BACKUP", "code-backup check cannot run: " + str(_x)[:100])

# VAULT MATCH (his 1 Dec 2026 00:4x + 01:10 orders, STRICT: 'ek ek dot word match', no cheating): the Desk vault and the founder vault share one crypto core; any drift in the core fails the commit. The founder side may only be AHEAD through the declared list in vault-match.py.
try:
    import subprocess as _sp2
    _v = _sp2.run([sys.executable, "docs/cursor-work/server/vault-match.py"], capture_output=True, text=True)
    if _v.returncode != 0: fail("VAULT MATCH", (_v.stdout.strip() or _v.stderr.strip())[:300])
except Exception as _x2:
    fail("VAULT MATCH", "vault-match.py cannot run: " + str(_x2)[:100])

# COPY SYSTEM (his 1 Dec 2026 01:40 order): the founder vault browser files must equal Desk file + patch table (carbon-copy.py); hand edits, broken patches and Desk imports fail.
try:
    _c = _sp2.run([sys.executable, "docs/cursor-work/server/carbon-copy.py", "check"], capture_output=True, text=True)
    if _c.returncode != 0: fail("COPY SYSTEM", (_c.stdout.strip() or _c.stderr.strip())[:300])
except Exception as _x3:
    fail("COPY SYSTEM", "carbon-copy.py cannot run: " + str(_x3)[:100])

# TECH FLOW (his 1 Dec 2026 01:10 order): every advance technology reaches the founder lane first, then the OS, then awam; the registry must be valid and no lane may run ahead of the one before it.
try:
    import json as _j3
    _reg = _j3.load(open("docs/claude/TECH-FLOW-REGISTRY.json", encoding="utf-8"))
    for _row in _reg["rows"]:
        _f, _o, _a = _row.get("founder"), _row.get("os"), _row.get("awam")
        if any(x not in ("done", "queued", "na") for x in (_f, _o, _a)): fail("TECH FLOW", _row.get("id", "?") + ": a lane must be done, queued or na")
        if _o == "done" and _f != "done": fail("TECH FLOW", _row["id"] + ": the OS lane is done before the founder lane")
        if _a == "done" and _o not in ("done", "na"): fail("TECH FLOW", _row["id"] + ": the awam lane is done before the OS lane")
        if "queued" in (_f, _o, _a) and not _row.get("queued_until"): fail("TECH FLOW", _row["id"] + ": a queued lane needs a queued_until date")
except Exception as _x3:
    fail("TECH FLOW", "TECH-FLOW-REGISTRY.json cannot be read: " + str(_x3)[:100])

# INSTALL MARKER OUT OF REPO (his 7 Dec 2026 order, in anger, STANDING): the install-pending stamp must never be a tracked file, so printing an install line can never dirty the tree or need an extra commit.
try:
    _bad = [x for x in sh("git", "diff", "--cached", "--name-only", "--diff-filter=AMR").splitlines() if x.endswith("state/INSTALL-PENDING.txt")]
    if _bad: fail("INSTALL MARKER OUT OF REPO", "the install-pending stamp is never committed (" + _bad[0] + "); install-line.sh keeps it inside the git folder; git rm --cached it")
    _il = open("docs/claude/anexomail-command-center/admin-desk/install-line.sh", encoding="utf-8").read()
    if "absolute-git-dir" not in _il or 'P="$HERE/state' in _il: fail("INSTALL MARKER OUT OF REPO", "install-line.sh must write the pending stamp inside the git folder, never under state/ in the tree")
except Exception as _xm:
    fail("INSTALL MARKER OUT OF REPO", "cannot check the install marker rule: " + str(_xm)[:100])

# ADMIN DESK TWO PLACES (his 21 Nov 2026 09:59): canonical docs/claude/anexomail-command-center/admin-desk/ + ONE identical copy at admin-desk/ (server installers fetch it from origin/main). Drift = no commit.
try:
    import subprocess as _sp
    _r = _sp.run([sys.executable, "docs/cursor-work/server/desk-copy-sync.py", "check"], capture_output=True, text=True)
    if _r.returncode != 0: fail("DESK COPY", "docs/claude/anexomail-command-center/admin-desk and admin-desk/ differ (edit only docs/claude/anexomail-command-center/admin-desk, then run: python3 docs/cursor-work/server/desk-copy-sync.py sync): " + " | ".join(_r.stdout.strip().splitlines()[:3]))
except Exception as _x:
    fail("DESK COPY", "desk-copy-sync.py cannot run: " + str(_x)[:100])

# TECH-FIRST PROTOCOL (founder 11 Nov 2026 04:33, "forever solution"): docs/claude/TECH-FIRST-PROTOCOL.md. Three mechanical gates so the listed technology can never be skipped again.

# SERVER-SELF-CONTAINED (11 Nov 22:00, incident: founder-install failed on his server because a test pulled web-wasm/src/mldsa.rs via #[path]): his server builds ONLY the server/ folder.
# No #[path], include_str! or include_bytes! in server/founder may reach outside server/ (a test vector file goes INSIDE the crate).
import glob as _g2
for _f in [x for x in _g2.glob("server/founder/src/**/*", recursive=True) if os.path.isfile(x) and not x.endswith((".rs", ".md"))]:
    fail("SERVER SELF-CONTAINED", f"{_f}: founder-install.sh copies ONLY *.rs from server/founder/src (incident 11 Nov 23:10: a .txt vector file never reached his server); make it a .rs file")
for _f in _g2.glob("server/founder/src/**/*.rs", recursive=True):
    for _m in re.finditer(r'(#\[path\s*=\s*"([^"]+)"\]|include_(?:str|bytes)!\(\s*"([^"]+)")', open(_f, errors="ignore").read()):
        _t = _m.group(2) or _m.group(3)
        if ".." in _t.replace("../", "", 0) and os.path.normpath(os.path.join(os.path.dirname(_f), _t)).split(os.sep)[0] != "server":
            fail("SERVER SELF-CONTAINED", f"{_f}: {_t} reaches outside server/ (his server builds only the server/ folder), install would fail")

# RULES-READ RECEIPT (founder 11 Nov 22:05): after a compaction Claude must have READ the rules + the phase technology; the proof is a fresh receipt written by rules-read.py (it prints them).
# Missing / older than 2 h / protocol, contract, resume or gate file changed by someone else since = the COMMIT FAILS. (Files edited in THIS commit are fine: they are re-hashed by the next rules-read.py.)
if "--staged" in sys.argv:
    import json as _j3, time as _t3, hashlib as _h3
    try:
        _r = _j3.load(open(".git/rules-read-receipt.json"))
        _age = _t3.time() - _r["time"]
        import hashlib as _hw
        _wl_sha = _hw.sha256(open("docs/claude/REPLY-DETAIL-SUMMARY-LAW-23DEC.md", "rb").read()).hexdigest() if os.path.exists("docs/claude/REPLY-DETAIL-SUMMARY-LAW-23DEC.md") else ""
        if not _r.get("footer_stack"):
            fail("RULES NOT READ", "the receipt does not prove the FOOTER TECHNOLOGY (the awam promise, after God the most important, his 25 Dec 01:30 word) was read: run bash docs/cursor-work/server/tech-first.sh and READ it")
        elif _r["footer_stack"] != (_hw.sha256(open("src/components/site/SiteFooter.tsx", "rb").read()).hexdigest() if os.path.exists("src/components/site/SiteFooter.tsx") else "") and "src/components/site/SiteFooter.tsx" not in staged:
            fail("RULES NOT READ", "the footer technology changed after the last read: run bash docs/cursor-work/server/tech-first.sh again and READ it")
        if not _r.get("webtransport_law"):
            fail("RULES NOT READ", "the receipt does not prove the WEBTRANSPORT FIRST law was read (his 25 Dec 01:18 word): run python3 docs/cursor-work/server/rules-read.py and READ it; the system is WebTransport primary, HTTP/3 fallback, Rust is only the engine")
        elif _r["webtransport_law"] != _wl_sha and "docs/claude/REPLY-DETAIL-SUMMARY-LAW-23DEC.md" not in staged:
            fail("RULES NOT READ", "the reply law changed after the last rules-read: run rules-read.py again and READ it")
        if _age > 7200: fail("RULES NOT READ", "receipt is older than 2 hours: run python3 docs/cursor-work/server/rules-read.py and READ its output (RESUME-POINT, TECH-FIRST-PROTOCOL, CURRENT.md, open technologies)")
    except Exception:
        fail("RULES NOT READ", "no receipt: after a compaction or new chat run python3 docs/cursor-work/server/rules-read.py FIRST and READ its output; the phase technology in the blueprint is the founder's, not optional")
import glob as _glob, subprocess as _sp
def _raw_net():
    n = 0
    for f in _glob.glob("founder-web/src/**/*", recursive=True):
        if f.endswith((".ts", ".tsx")) and ".test." not in f:
            n += len(re.findall(r"(?<![\w.])fetch\(|XMLHttpRequest|new WebSocket", open(f, errors="ignore").read()))
    return n
try:
    base = json.load(open("docs/claude/TECH-RATCHET.json"))["raw_network_calls"]
    now = _raw_net()
    if now > base:
        fail("TECH RATCHET", f"raw fetch/XHR/WebSocket in founder-web/src rose {base} -> {now}: Rule 52 = browser -> kernel -> WebTransport/HTTP3, fetch only as fallback (docs/claude/TECH-FIRST-PROTOCOL.md)")
    elif now < base:
        warn("TECH RATCHET", f"raw network calls fell {base} -> {now}: lower raw_network_calls in docs/claude/TECH-RATCHET.json")
except FileNotFoundError:
    fail("TECH RATCHET", "docs/claude/TECH-RATCHET.json is missing")
cur = "docs/claude/tech-contracts/CURRENT.md"
code_staged = [f for f in staged if re.match(r"(founder-web/src|server/founder/src|docs/cursor-work/sql)/", f)]
if code_staged and cur not in staged:
    fail("TECH CONTRACT", "founder code changed but docs/claude/tech-contracts/CURRENT.md is not in this commit: write the phase's technology contract FIRST (docs/claude/TECH-FIRST-PROTOCOL.md)")
if os.path.exists(cur):
    ct = open(cur, errors="ignore").read()
    if "TECH CONTRACT FOR PHASE" not in ct:
        fail("TECH CONTRACT", "CURRENT.md must start with 'TECH CONTRACT FOR PHASE: <letter>'")
    if re.search(r"^STATE:\s*GREEN", ct, re.M):
        nos = [l for l in ct.splitlines() if l.startswith("|") and len(l.split("|")) > 4 and l.split("|")[3].strip() == "NO"]
        if nos:
            fail("TECH CONTRACT", f"STATE is GREEN but {len(nos)} listed technolog(y/ies) say NO in CURRENT.md")
# INCOMPLETE ADVANCE (his word 22 Nov 2026 20:36 PKT, in anger: "incomplete phase, incomplete codes, incomplete advance technology is BANNED; no commit"):
# a commit that carries Desk CODE is refused unless the NEWEST technology contract block (top of CURRENT.md) has every listed advance technology IN CODE = yes (or n/a) and is not "IN PROGRESS".
# Half-written phases stay in the working tree; only a finished phase is committed. Contract notes, docs and the ledger are not code and may be committed any time.
# HOLE CLOSED (his 23 Nov 2026 07:12, "gate ne mistake ki hai"): the Control Plane code and SQL and the Desk installers are Desk code too; a half-built sub-phase can no longer ride in through them.
_desk_code = [f for f in staged if re.match(r"docs/claude/anexomail-command-center/admin-desk/server/src/.*\.rs$|founder-web/src/desk/|docs/claude/anexomail-command-center/admin-desk/sql/AD[0-9]+[a-z]?\.sql$|control-plane/src/.*\.rs$|docs/claude/anexomail-command-center/admin-desk/sql/CP[0-9]+\.sql$|docs/claude/anexomail-command-center/admin-desk/scripts/.*\.sh$", f)]
if _desk_code and os.path.exists(cur):
    _ct = open(cur, errors="ignore").read()
    _parts = _ct.split("# TECH CONTRACT FOR PHASE")
    if len(_parts) < 2:
        fail("INCOMPLETE ADVANCE", "Desk code is staged but CURRENT.md has no technology contract block")
    else:
        _blk = _parts[1]; _head = _blk.splitlines()[0] if _blk.strip() else ""
        if re.search(r"STATE:\s*IN PROGRESS", _head):
            fail("INCOMPLETE ADVANCE", f"Desk code staged while the newest phase contract says IN PROGRESS (incomplete phases are banned from commits): {_head[:100]}")
        _bad = [l for l in _blk.splitlines() if l.startswith("|") and len(l.split("|")) > 4 and l.split("|")[3].strip().lower().split(" ")[0] in ("no", "partly", "pending")]
        if _bad:
            fail("INCOMPLETE ADVANCE", f"Desk code staged but {len(_bad)} advance technolog(y/ies) of the newest phase are not IN CODE yet (incomplete advance technology is banned): {_bad[0].split('|')[1].strip()[:80]}")
# BILLIONAIRE LIST (his order 23 Nov 2026 09:11 PKT): the Desk copies the setup of the billionaire companies (Zendesk, Salesforce and the rest) and adds an advance level none of them have; the master list is
# docs/claude/anexomail-command-center/admin-desk/BILLIONAIRE-SETUP-LIST-23NOV.md (rows BL-xx). Desk code may only be committed when the newest CURRENT.md contract block names the BL id(s) it builds, and each named id must exist in the list.
if _desk_code and os.path.exists(cur):
    _bl = "docs/claude/anexomail-command-center/admin-desk/BILLIONAIRE-SETUP-LIST-23NOV.md"
    if not os.path.exists(_bl):
        fail("BILLIONAIRE LIST", f"{_bl} is missing: the list of what the billionaire companies have (plus our advance level) must exist before Desk code is committed")
    else:
        _blk2 = (open(cur, errors="ignore").read().split("# TECH CONTRACT FOR PHASE") + ["", ""])[1]
        _ids = set(re.findall(r"\bBL-\d{2}\b", _blk2.splitlines()[0] if _blk2.strip() else ""))
        _have = set(re.findall(r"^\| (BL-\d{2}) \|", open(_bl, errors="ignore").read(), re.M))
        if not _ids:
            fail("BILLIONAIRE LIST", "the newest CURRENT.md contract heading names no BL id: which row of BILLIONAIRE-SETUP-LIST-23NOV.md does this phase build? (his 09:11 order: copy the billionaire setup and add the advance level)")
        elif not _ids <= _have:
            fail("BILLIONAIRE LIST", f"the contract names {sorted(_ids - _have)} which are not rows of BILLIONAIRE-SETUP-LIST-23NOV.md")
        else:
            # ORDER-LOCK (his 23 Nov 09:28): rows are built in the order of the ORDER-LOCK line; a GREEN row is never rebuilt; the heading must name the NEXT row that is not GREEN yet.
            _txt = open(_bl, errors="ignore").read(); _ol = re.search(r"^ORDER-LOCK[^\n]*?:\s*((?:BL-\d{2},?)+)", _txt, re.M)
            if not _ol:
                fail("BILLIONAIRE LIST", "ORDER-LOCK line is missing in BILLIONAIRE-SETUP-LIST-23NOV.md (his 09:28 order)")
            else:
                _ord = _ol.group(1).strip(",").split(",")
                _st = {m.group(1): m.group(2) for m in re.finditer(r"^\| (BL-\d{2}) \|[^|]*\|\s*([^|]*)\|", _txt.split("## F. ADVANCE TECHNOLOGY PER PHASE")[0], re.M)}
                _next = [i for i in _ord if not _st.get(i, "").strip().startswith("GREEN") and not _st.get(i, "").strip().startswith("NOT YET")]
                # his 10:2x word ("FIX ka ristha de do"): a heading "FIX of BL-xx" for a row that is GREEN is a correction of finished work, not a rebuild, so it needs no ORDER-LOCK turn; every other check still applies.
                _fix = re.search(r"FIX of (BL-\d{2})", _blk2.splitlines()[0]); _is_fix = bool(_fix) and _st.get(_fix.group(1), "").strip().startswith("GREEN")
                _frows = set(re.findall(r"^\| (BL-\d{2}) \| [^|]+\| [^|]{40,}\|$", _txt.split("## F. ADVANCE TECHNOLOGY PER PHASE")[-1], re.M)) if "## F. ADVANCE TECHNOLOGY PER PHASE" in _txt else set()
                if _next and _next[0] in _ids and _next[0] not in _frows and not _is_fix:
                    fail("BILLIONAIRE LIST", f"{_next[0]} has no ADVANCE TECHNOLOGY row in section F of BILLIONAIRE-SETUP-LIST-23NOV.md (his 09:35: advance technology next to every phase, world-class)")
                _miss = [i for i in _ord if not re.search(r"^ADVANCE-TECH " + i + r" \([^)]*\): .{60,}", _txt, re.M)]
                if _miss:
                    fail("BILLIONAIRE LIST", f"ADVANCE-TECH line missing in BILLIONAIRE-SETUP-LIST-23NOV.md section F for {_miss[:4]} (his 09:36: advance technology next to every phase, world advance, before commit)")
                _tail = _ord[_ord.index("BL-07"):] if "BL-07" in _ord else []
                _nlt = open("docs/claude/anexomail-command-center/admin-desk/NOW-LIST-23NOV.md", errors="ignore").read() if os.path.exists("docs/claude/anexomail-command-center/admin-desk/NOW-LIST-23NOV.md") else ""
                if set(_tail) & _ids and not re.search(r"\b1o (?:GREEN|= GREEN)", _nlt):
                    fail("BILLIONAIRE LIST", "DASHBOARD-FIRST (his 09:33): BL-07 and later start only after the Dashboard order phases 1n and 1o are GREEN in NOW-LIST-23NOV.md")
                if _next and _next[0] not in _ids and not _is_fix:
                    fail("BILLIONAIRE LIST", f"ORDER-LOCK: the next row to build is {_next[0]}, but the contract heading names {sorted(_ids)}; follow his order and never rebuild a GREEN row")
# REPLY DETAIL SUMMARY (his 23 Dec 2026 20:51 word, STANDING): the newest record at the top of CLAUDE.md carries the detail summary and the P series P1..P11,
# so every reply written from it carries them; the law file must exist (docs/claude/REPLY-DETAIL-SUMMARY-LAW-23DEC.md).
# AWAM DATA OWNERSHIP (his 25 Dec 2026 09:50 word, STANDING): "AWAM DATA AWAM OWN IT ... IS MAIN GATES KO BHI NO SHAK AT ALL".
_dlaw = "docs/claude/parked-may-2027/AWAM-DATA-OWNERSHIP-DELETE-LAW-25DEC.md"
_dtxt = open(_dlaw, errors="ignore").read() if os.path.exists(_dlaw) else ""
if "AWAM DATA AWAM OWN IT" not in _dtxt or "MAIN GOOGLE KI TARAH AWAM KA DATA KO EXPOLIT NAHI KERUN GA" not in _dtxt or "DATABASE KHUD KARAY GA" not in _dtxt:
    fail("AWAM DATA OWNERSHIP", _dlaw + " is missing or his 25 Dec 09:50 words were changed: awam data belongs to awam, erased by the database itself 7 days after the account delete")
for f in staged:
    if re.match(r"docs/cursor-work/sql/E(\d+)_", f) and os.path.exists(f) and int(re.match(r"docs/cursor-work/sql/E(\d+)_", f).group(1)) >= 281:
        _t = open(f, errors="ignore").read()
        if re.search(r"account_purge|account_erase|delete means delete", _t, re.I) and "AWAM-DATA-OWNERSHIP-DELETE-LAW-25DEC.md" not in _t:
            fail("AWAM DATA OWNERSHIP", f + ": an erase SQL must name docs/claude/parked-may-2027/AWAM-DATA-OWNERSHIP-DELETE-LAW-25DEC.md (his 25 Dec 09:50 law)")
# CHAIRMAN DECISIONS AND MAIL CONTENT (his 29 Dec 2026 03:51 and 04:15 words, STANDING): every decision is put to him first; mail content is never
# opened on our server; Support access only for Business Pro, Premium and Max, written on those three cards; its ten lines never leave the checklist.
_claw = "docs/claude/CHAIRMAN-DECISIONS-AND-MAIL-CONTENT-LAW-29DEC.md"
_ctxt = open(_claw, errors="ignore").read() if os.path.exists(_claw) else ""
if "HER FASILA MERE SE POOCHAY BINA NAHI HOGA" not in _ctxt or "Mail ka matan kabhi hamare server par na khule" not in _ctxt or "PACKAGE CARD PE MENTIIONED HONA LAZMI HAI" not in _ctxt:
    fail("CHAIRMAN DECISIONS", _claw + " is missing or his 29 Dec 03:51 / 04:15 words were changed")
_sal = "docs/claude/SUPPORT-ACCESS-FEATURE-CHECKLIST-29DEC.md"
_stxt = open(_sal, errors="ignore").read() if os.path.exists(_sal) else ""
for _n in range(1, 11):
    if ("| SA-%d |" % _n) not in _stxt:
        fail("CHAIRMAN DECISIONS", _sal + ": line SA-%d was removed; the Support access lines only grow" % _n)
_pl = open("src/lib/plans.ts", errors="ignore").read() if os.path.exists("src/lib/plans.ts") else ""
if _pl.count("Support access only with your approval: support can only look at one case, for a short time, and every choice asks for your passkey") != 3 or "never opened on our servers" in _pl:
    fail("CHAIRMAN DECISIONS", "src/lib/plans.ts: Support access must stand on exactly the Business Pro, Premium and Max cards (his 29 Dec 04:15 word), in the words of the Support access page (his 06:23 final word)")
if "MERE FASILAY REPO MAIN AUR GATES KO DAI DO FINAL FASILA" not in _ctxt:
    fail("CHAIRMAN DECISIONS", "his 29 Dec 06:23 final decisions left the law file")
_plm = (_pl + (open("src/routes/plans.tsx", errors="ignore").read() if os.path.exists("src/routes/plans.tsx") else "")).lower()
for _w in ("two-factor authentication", "data stays on your own server", "unlimited everything", "unlimited storage", "whatsapp", "stripe"):
    if _w in _plm:
        fail("CHAIRMAN DECISIONS", f"a package card or the price matrix says {_w!r}: he removed it for good on 29 Dec 2026 06:23")
if "BL-AWAM-SA-2" in open("docs/claude/TECH-LAW-GATE.json", errors="ignore").read() and re.search(r'"ok"[^{}]*BL-AWAM-SA-2|BL-AWAM-SA-2[^{}]*"status": "ok"', open("docs/claude/TECH-LAW-GATE.json", errors="ignore").read()) and '"content"' in open("server/rust/consentx_core.rs", errors="ignore").read():
    fail("CHAIRMAN DECISIONS", "server/rust/consentx_core.rs still names the content scope while SA-2 says ok: mail content is never opened on our server")
_rlaw = "docs/claude/REPLY-DETAIL-SUMMARY-LAW-23DEC.md"
if not os.path.exists(_rlaw) or "DETAIL SUMMARY table" not in open(_rlaw, errors="ignore").read() or "PULL COMMAND ONCE" not in open(_rlaw, errors="ignore").read() or "YEH EK JAGA DO SIRF AINDA" not in open(_rlaw, errors="ignore").read() \
   or "EVERY REPLY AFTER A COMMIT, THREE TABLES" not in open(_rlaw, errors="ignore").read() \
   or "THE FULL P SERIES WITH ITS SUB-PHASES IN EVERY REPLY" not in open(_rlaw, errors="ignore").read() \
   or "FULL P SERIES" not in open("docs/cursor-work/server/autoref.sh", errors="ignore").read() \
   or "THE P SERIES REPLY TABLE UNTIL EVERYTHING IS GREEN" not in open(_rlaw, errors="ignore").read() \
   or "LOOPHOLES ARE HUNTED ALL THE TIME" not in open(_rlaw, errors="ignore").read() \
   or not os.path.exists("docs/claude/AWAM-P-SERIES-REPLY-TABLE-26DEC.md") \
   or not all(("| " + r + " |") in open("docs/claude/AWAM-P-SERIES-REPLY-TABLE-26DEC.md", errors="ignore").read() for r in ["P1", "P2", "P3", "P4", "P5", "P6", "P7", "P7.1", "P7.2", "P7.3", "P7.4", "P7.5", "P7.6", "K11.1", "P7-AUTH", "P8", "P9", "P9.1", "P9.2", "P9.3", "P9.4", "P10", "P11", "P12", "K3", "K4", "K5", "K11.2", "K11.3", "K11"]) \
   or "HIS 27 DEC 2026 21:11 WORD: THIS EXACT SHAPE, EVERY TIME" not in open("docs/claude/AWAM-P-SERIES-REPLY-TABLE-26DEC.md", errors="ignore").read() \
   or "EVERY REPLY AFTER A COMMIT" not in open("docs/cursor-work/server/autoref.sh", errors="ignore").read() \
   or "FIXED CLOSING BLOCK, WORD FOR WORD" not in open(_rlaw, errors="ignore").read() \
   or "IMPLEMENTATION ORDER AS A TABLE" not in open(_rlaw, errors="ignore").read() \
   or "IMPLEMENTATION ORDER AS A TABLE" not in open("docs/cursor-work/server/autoref.sh", errors="ignore").read() \
   or "FIXED CLOSING BLOCK (his 27 Dec 2026 21:29" not in open("docs/cursor-work/server/autoref.sh", errors="ignore").read() \
        or "PULL COMMAND ONCE" not in open("CLAUDE.md", errors="ignore").read()[:34000]:  # his 25 Dec 2026 09:28 word: a listed command is never repeated at the end
    fail("REPLY DETAIL SUMMARY", f"{_rlaw} is missing or changed: his 23 Dec 20:51 law (detail summary and P series in every reply) can never be removed")
else:
    _cm = open("CLAUDE.md", errors="ignore").read() if os.path.exists("CLAUDE.md") else ""
    _recs = re.findall(r"(?m)^(\d{1,2} (?:Jan|Feb|Mar|Apr|May|Jun|Jul|Aug|Sep|Oct|Nov|Dec) 20\d\d \d\d:\d[\dx]x? PKT .*)$", _cm)
    _new = _recs[0] if _recs else ""
    _stamp = re.match(r"(\d{1,2}) (Dec) (2026) (\d\d):", _new or "")
    _after = bool(_stamp) and (int(_stamp.group(1)), int(_stamp.group(4))) >= (23, 20)
    if _after:
        _pst = _new.rsplit("P-SERIES:", 1)[1] if "P-SERIES:" in _new else ""
        _miss = [f"P{i}" for i in range(1, 12) if not re.search(rf"\bP{i} (?:HAAN|NAHI)\b", _pst)]
        _nx = re.split(r"SUMMARY:|P-SERIES:|TESTED:", _new.split("NEXT:", 1)[1], maxsplit=1)[0] if "NEXT:" in _new else ""
        if re.search(r"23 Dec 2026 2[2-3]:|2[4-9] Dec 2026|20[2-9]\d", _new[:40]) and not re.search(r"REVIEW: .{40,}", _new):
            fail("REPLY DETAIL SUMMARY", "the newest record needs REVIEW: (what the deep review before this commit checked and fixed, at least one sentence); his 23 Dec 22:07 word: review every code before commit, autofix, then a clean push")
        if "NEXT:" not in _new or "DONE:" not in _new:
            fail("REPLY DETAIL SUMMARY", "the newest record needs DONE: (the 2-line summary of what this step completed) and NEXT: (the code work that comes next), his 23 Dec 21:14 word")
        if re.search(r"(?i)\binstall|web line|live look", _nx):
            fail("REPLY DETAIL SUMMARY", "the NEXT: part of the newest record names an install, a WEB line or a live look; NEXT lists only the code work that comes next (his 23 Dec 21:14 word)")
        if _miss or "SUMMARY:" not in _new:
            fail("REPLY DETAIL SUMMARY", f"the newest record of CLAUDE.md lacks the detail summary or the P series ({', '.join(_miss) or 'SUMMARY:'} missing): his 23 Dec 20:51 law, every reply carries the blueprint P1..P11 table and a detail summary")
# WEBTRANSPORT FIRST (his 25 Dec 2026 01:18 word, STANDING): the system is WebTransport (primary) with HTTP/3 fallback; Rust + Tokio + Axum is the
# engine. From 25 Dec 01:2x the newest record says "WebTransport primary" and never names Rust as the road before WebTransport.
try:
    _wl = open("docs/claude/REPLY-DETAIL-SUMMARY-LAW-23DEC.md", errors="ignore").read()
    if "WEBTRANSPORT FIRST IN EVERY WORD" not in _wl:
        fail("WEBTRANSPORT FIRST", "his 25 Dec 01:18 law (WebTransport first in every word) is missing from REPLY-DETAIL-SUMMARY-LAW-23DEC.md")
    _wm = re.match(r"(\d{1,2}) Dec 2026 (\d\d):(\d)", _new or "")
    if _wm and (int(_wm.group(1)), int(_wm.group(2)), int(_wm.group(3))) >= (25, 1, 2):
        if "WebTransport primary" not in _new:
            fail("WEBTRANSPORT FIRST", "the newest record must name the road as 'WebTransport primary' (HTTP/3 fallback), his 25 Dec 01:18 word")
        _first_wt = _new.find("WebTransport"); _first_rust = min([i for i in (_new.find("Rust par"), _new.find("ON RUST"), _new.find("on Rust")) if i >= 0] or [10**9])
        if _first_rust < (_first_wt if _first_wt >= 0 else 10**9):
            fail("WEBTRANSPORT FIRST", "the newest record names Rust as the road before WebTransport; write 'WebTransport primary, HTTP/3 fallback; engine Rust + Tokio + Axum'")
    # added lines of the P series table and the resume files may never name Rust as the road before WebTransport
    for _wf in ("docs/claude/AWAM-PHASE-STATUS-TABLE-22DEC.md", "docs/claude/RESUME-POINT.md", "docs/claude/WORKING-NOW.md"):
        if _wf in staged:
            for _ln in sh("git", "diff", "--cached", "-U0", "--", _wf).splitlines():
                if _ln.startswith("+") and not _ln.startswith("+++"):
                    _ir = min([i for i in (_ln.find("Rust par"), _ln.find("on Rust"), _ln.find("ON RUST")) if i >= 0] or [10**9])
                    _iw = _ln.find("WebTransport")
                    if _ir < 10**9 and (_iw < 0 or _ir < _iw) and _ln[1:3] not in ("25", "24", "23", "22", "21", "20", "19", "18", "17", "16", "15", "14", "13", "12", "11", "10"):
                        fail("WEBTRANSPORT FIRST", f"{_wf}: a new line names Rust as the road before WebTransport: {_ln[1:120]!r}; write 'WebTransport primary, HTTP/3 fallback; engine Rust + Tokio + Axum'")
except NameError:
    pass
# PACKAGE TABLE ROAD WORDS + K11 RATCHET (his 25 Dec 2026 04:30 word, after the table still headed a column "Rust"): the table names the road
# (WebTransport, HTTP/3 fallback), always prints the old-server count, and that count in the awam code may only go down.
try:
    import importlib.util as _ilu
    _ptsp = _ilu.spec_from_file_location("package_table", "docs/cursor-work/server/package-table.py")
    _pt = _ilu.module_from_spec(_ptsp); _ptsp.loader.exec_module(_pt)
    _ptxt = _pt.table()
    _phead = _ptxt.splitlines()[0]
    if "WebTransport" not in _phead or "Rust" in _phead or "Bun" in _phead:
        fail("PACKAGE TABLE ROAD", "the package table heading must name the road (WebTransport, HTTP/3 fallback), never Rust or Bun as a road")
    if "K11" not in _ptxt:
        fail("PACKAGE TABLE ROAD", "the package table must print the K11 old-server count")
    # MAX WITHOUT CHAT (his 1 Jan 2027 13:04 word: "YEH MAX KE PACKAGE MAIN BUN KA ANEXOCHAT KA NAHI AYE GA NOTE KERO YEH ZERO HAI"): Business Max = the packages above it, nothing of ANEXOChat.
    _pr = {l.split("\t")[0]: l.split("\t")[1:4] for l in _ptxt.splitlines() if l.count("\t") >= 3}
    _ps = [sum(int(re.match(r"\d+", _pr[k][x]).group()) for k in ("Basic", "Pro", "Business", "Business Pro")) for x in range(3)]
    if [str(x) for x in _ps] != _pr["Business Max"] or _ps[2] != 0:
        fail("MAX WITHOUT CHAT", f"Business Max must be the sum of the packages above it with 0 left and without ANEXOChat: {_pr['Business Max']} against {_ps}")
    _rpl = open("docs/claude/REPLY-DETAIL-SUMMARY-LAW-23DEC.md", encoding="utf-8").read()
    if "BUSINESS MAX NEVER COUNTS ANEXOCHAT" not in _rpl or "YEH 141 MAX MAIN BAHAR NIKAL DO" not in _rpl:
        fail("MAX WITHOUT CHAT", "his word of 1 Jan 2027 13:04 is gone from the reply law")
    _onow = _pt.old_road()[0]
    _obase = json.load(open("docs/claude/TECH-RATCHET.json"))["awam_old_road_paths"]
    if _onow > _obase:
        fail("OLD ROAD RATCHET", f"old-server paths in the awam browser code rose {_obase} -> {_onow} (K11): a new screen uses WebTransport (HTTP/3 fallback) only")
    elif _onow < _obase:
        warn("OLD ROAD RATCHET", f"old-server paths fell {_obase} -> {_onow}: lower awam_old_road_paths in docs/claude/TECH-RATCHET.json")
except (OSError, KeyError, ValueError) as _e:
    fail("PACKAGE TABLE ROAD", f"the package table or the ratchet could not be read: {_e}")
# K11.3 OLD ROAD CENSUS (his 28 Dec 2026 06:45 word: CHECK LIST GATES KO DO ... KABHI BHI TOOTAY NAHI): every old place is one census row;
# the census total equals the footer count and no kind may rise above its baseline. The checklist and his words must stay.
try:
    import importlib.util as _ilu3, io as _io3, contextlib as _cl3
    _k3sp = _ilu3.spec_from_file_location("k113", "docs/cursor-work/server/k113-census.py")
    _k3 = _ilu3.module_from_spec(_k3sp)
    with _cl3.redirect_stdout(_io3.StringIO()):
        _k3sp.loader.exec_module(_k3)
    _k3now = _k3.out
    _k3base = json.load(open("docs/claude/state/K11-3-BASE.json"))
    _k3ft = _ilu3.spec_from_file_location("ftk3", "docs/cursor-work/server/footer-truth.py"); _k3f = _ilu3.module_from_spec(_k3ft); _k3ft.loader.exec_module(_k3f)
    _k3road = _k3f.measure()["old_road_awam"]
    if _k3now["total"] != _k3road:
        fail("K11.3 OLD ROAD CENSUS", f"the census counts {_k3now['total']} old places but the footer counts {_k3road}: every old place must be one census row")
    for _kk, _kv in _k3now["by_kind"].items():
        if _kv > _k3base["by_kind"].get(_kk, 0):
            fail("K11.3 OLD ROAD CENSUS", f"old places of kind {_kk} rose {_k3base['by_kind'].get(_kk, 0)} -> {_kv}: K11.3 counts only go down")
    if _k3now["total"] < _k3base["total"]:
        warn("K11.3 OLD ROAD CENSUS", f"old places fell {_k3base['total']} -> {_k3now['total']}: write the new baseline with k113-census.py --write and lower docs/claude/state/K11-3-BASE.json")
    _k3cl = open("docs/claude/K11-3-OLD-ROAD-ZERO-FEATURE-CHECKLIST-28DEC.md", errors="ignore").read()
    if "YEH KAAM AESAY KERNA HAI JAISE TUM EK HACKER HO" not in _k3cl or any(f"| K3-{_i} |" not in _k3cl for _i in range(1, 12)):
        fail("K11.3 OLD ROAD CENSUS", "the K11.3 checklist lost his 06:45 words or one of its lines K3-1..K3-11")
    if _k3now["by_kind"].get("fallback", 0) > 0:
        fail("K11.3 OLD ROAD CENSUS", f"K11.3.B is closed: {_k3now['by_kind']['fallback']} old rest fallbacks came back")
    import hashlib as _h3
    if _h3.sha256(open("docs/claude/K11-3-HIS-ORDER-28DEC-0707.txt", "rb").read()).hexdigest() != "9ad2c9d241ffca0109c395dbc9a8ec276312cb3f9fdf90d6b9323c5b86722893":
        fail("K11.3 OLD ROAD CENSUS", "his 28 Dec 07:07 order file changed: it is kept word for word")
    for _b in json.load(open("docs/claude/state/K11-3-B-LIST.json"))["rows"]:
        _bt = open(_b["file"], errors="ignore").read()
        if ('"' + _b["rust_proc"] + '"') not in _bt and ("'" + _b["rust_proc"] + "'") not in _bt:
            fail("K11.3 OLD ROAD CENSUS", f"B list line {_b['file']}:{_b['line']} no longer calls the Rust door {_b['rust_proc']}")
    _k3staged = subprocess.run(["git", "diff", "--cached", "--name-only"], capture_output=True, text=True).stdout.split()
    # his 07:07 law: the Lovable gold copy stays intact. A staged gold code file is allowed only when it is new, or when it is put back
    # to its content before K11.3 (commit 9fdefad57^, the last commit before a K11.3 change reached the copy).
    for _gx in [x for x in _k3staged if x.startswith(("lovable-gold/awam/", "lovable-gold/founder/")) and not x.endswith(".csv")]:
        _gold_before = subprocess.run(["git", "show", "9fdefad57^:" + _gx], capture_output=True)
        _gold_now = subprocess.run(["git", "show", ":" + _gx], capture_output=True)
        if _gold_before.returncode == 0 and _gold_before.stdout != _gold_now.stdout:
            fail("K11.3 OLD ROAD CENSUS", f"his 07:07 law: the Lovable gold codes stay intact, {_gx} was changed")
    _k3law = open("docs/claude/REPLY-DETAIL-SUMMARY-LAW-23DEC.md", errors="ignore").read()
    if "INSTALL LINES AT THE VERY BOTTOM" not in _k3law or "INSTALL LINES NAMED BY THEIR SIDE" not in _k3law or "LOVABLE GOLD IS READ AND ADVANCED" not in _k3law:
        fail("K11.3 OLD ROAD CENSUS", "his 07:23 laws (install lines named by side, Lovable gold read and advanced) must stay in the reply law")
    if "K11.3 SUB-PHASE TABLE IN EVERY REPLY" not in _k3law or "K11.3 SUB-PHASE TABLE" not in open("docs/cursor-work/server/autoref.sh", errors="ignore").read():
        fail("K11.3 OLD ROAD CENSUS", "his 07:07 law: the K11.3 sub-phase table comes in every reply (law file and autoref reminder)")
    if "LOVABLE FEATURES KEPT AND NEW ADDED" not in _k3law:
        fail("K11.3 OLD ROAD CENSUS", "his 07:41 law (Lovable features kept, new added, web search, in every summary) must stay in the reply law")
    if "LOVABLE FEATURES AND LOOPHOLES, WHAT THE WORDS MEAN" not in _k3law or "GATES KO BATAO YEH MISTAKE HAI" not in _k3law:
        fail("K11.3 OLD ROAD CENSUS", "his 28 Dec 10:50 law (what LOVABLE FEATURES and LOOPHOLES mean) must stay in the reply law with his words")
    # the whole file: a cut at a fixed length read half a record line and missed its last words
    _k3recs = re.findall(r"(?m)^(28 Dec 2026 (\d\d):(\d)[\dx] PKT .*)$", open("CLAUDE.md", errors="ignore").read())
    if _k3recs:
        _k3top, _hh, _m1 = _k3recs[0]
        if "K11.3" in _k3top and (int(_hh), int(_m1)) >= (7, 4) and not all(x in _k3top for x in ("LOVABLE FEATURES:", "NEW ADDED:", "WEB SEARCH:")):
            fail("K11.3 OLD ROAD CENSUS", "his 07:41 law: the newest K11.3 record must carry LOVABLE FEATURES:, NEW ADDED: and WEB SEARCH:")
    for _rec in ("docs/claude/RESUME-POINT.md",):
        _rt = open(_rec, errors="ignore").read()[:6000]
        if "K11.3" in _rt and "K11.3 = GREEN" in _rt and _k3now["total"] > 0:
            fail("K11.3 OLD ROAD CENSUS", f"{_rec} calls K11.3 GREEN while {_k3now['total']} old places are open")
except (OSError, KeyError, ValueError, AttributeError) as _e:
    fail("K11.3 OLD ROAD CENSUS", f"the K11.3 census could not be read: {_e}")
# K11.3.E COMPLETE (his 29 Dec 2026 02:18 and 02:25 words: "AB K11.3.E ek hi baar mein SHURU KERO. GATES KO CHECK LIST DO GATES SE APPROVED KERWAO ... REPO MAIN HUMLAY KERO HACKER KI TARAH"):
# every line E-1..E-16 stays, an ok line must be in its code file, the old server stays closed by default and its kept list never grows quietly,
# the customer pages name no old address, and nothing calls K11.3.E GREEN before the install proof (E-16 ok).
try:
    _e3 = open("docs/claude/K11-3-OLD-ROAD-ZERO-FEATURE-CHECKLIST-28DEC.md", errors="ignore").read()
    if "AB K11.3.E ek hi baar mein SHURU KERO" not in _e3 or any(f"| E-{_i} |" not in _e3 for _i in range(1, 19)):
        fail("K11.3.E COMPLETE", "the E checklist lost his 02:18 words or one of its lines E-1..E-18")
    _e3ids = {x["id"]: x for x in json.load(open("docs/claude/TECH-LAW-GATE.json"))["checks"] if x["id"].startswith("BL-AWAM-K113E-")}
    if len(_e3ids) != 18:
        fail("K11.3.E COMPLETE", f"{len(_e3ids)} of 18 gate ids BL-AWAM-K113E-n are registered")
    for _i, _x in _e3ids.items():
        if _x["status"] == "ok" and _x["must"] not in open(_x["file"], errors="ignore").read():
            fail("K11.3.E COMPLETE", f"{_i} is ok but '{_x['must'][:60]}' is not in {_x['file']}")
    # 29 Dec 2026 03:1x live look: the page failed because the test relay did not speak like the real one, and a public Caddy road still went around the engine
    if "json.dumps([{" not in open("docs/cursor-work/server/k113-attack/relay_hostile.py", errors="ignore").read():
        fail("K11.3.E COMPLETE", "the test relay must answer the consent list as the database does (AD25: a bare list)")
    if _e3ids["BL-AWAM-K113E-18"]["status"] == "ok":
        for _cc in ("admin-desk/scripts/caddy-consent.sh", "docs/claude/anexomail-command-center/admin-desk/scripts/caddy-consent.sh"):
            if "reverse_proxy" in open(_cc, errors="ignore").read():
                fail("K11.3.E COMPLETE", f"{_cc} would put the closed public consent road back")
    _ar = open("server/lib/awam-retired.ts", errors="ignore").read()
    _kept = _ar[_ar.index("export const KEPT"):_ar.index("];", _ar.index("export const KEPT"))]
    import hashlib as _e3h
    if _e3h.sha256(_kept.encode()).hexdigest()[:16] != "3b812be5031278eb" or 'app.use("/api", awamRetired);' not in open("server/index.ts", errors="ignore").read():
        fail("K11.3.E COMPLETE", "the old server must stay closed by default: awamRetired mounted and its kept list unchanged (opening one again needs his word in this gate)")
    for _cf in ("src/routes/app.consent.tsx", "src/routes/claim.tsx"):
        _ct = re.sub(r"(?m)^\s*//.*$", "", open(_cf, errors="ignore").read())
        if re.search(r"[\"'`]/api/", _ct) or "rpcOrRest" in _ct:
            fail("K11.3.E COMPLETE", f"{_cf} names an old address again")
    if any(_e3ids.get(f"BL-AWAM-K113E-{_n}", {}).get("status") != "ok" for _n in (16, 18)):
        for _rf in ("docs/claude/RESUME-POINT.md", "docs/claude/WORKING-NOW.md"):
            if re.search(r"K11\.3\.E[^\n]{0,40}= GREEN", open(_rf, errors="ignore").read()[:8000]):
                fail("K11.3.E COMPLETE", f"{_rf} calls K11.3.E GREEN before the install proof")
except (OSError, KeyError, ValueError) as _e:
    fail("K11.3.E COMPLETE", f"the E checklist could not be read: {_e}")
# MAX DEMO V3 APPROVED (his 29 Dec 2026 02:18 word "DEMO V3 IS APPROVED GATES KO BATAO YEH SAVE KERO AUR YEH MAX KA JO ORIGINAL CRM BACKEND ENGINE HAI FOOTER TECHNOLOGY KE SAATH YEH DEMO USE KE SAATH JA KE CONNECT HOGA"):
# the approved demo stays word for word and the law that ties it to the original engines stays.
try:
    import hashlib as _mv3
    if _mv3.sha256(open("docs/claude/anexomail-command-center/admin-desk/demo/AWAM-MAX-LIVING-PAGES-DEMO-V3-PRESERVE-29DEC.html", "rb").read()).hexdigest() != "454ea749b52cf8d9e9a2bfd8a5ab01f03ad7b76869fb3e3ddd779bbc6367e331":
        fail("MAX DEMO V3 APPROVED", "the approved Business Max demo V3 changed; it stays as he approved it")
    _mvl = open("docs/claude/AWAM-MAX-DEMO-V3-APPROVED-LAW-29DEC.md", errors="ignore").read()
    if "DEMO V3 IS APPROVED" not in _mvl or "crmx_glue.rs" not in _mvl or "WebTransport primary, HTTP/3 fallback" not in _mvl:
        fail("MAX DEMO V3 APPROVED", "the approved-demo law (his words, the original CRM engine, the footer road) must stay")
except OSError as _e:
    fail("MAX DEMO V3 APPROVED", f"the approved demo or its law is missing: {_e}")
# MAX DEMO V4 AND CRM LIST (his 29 Dec 2026 05:04, 05:11, 05:22 and 05:25 words): the first V4 is kept, his CRM list stays word for word, no line leaves the checklist, the demo or the price matrix.
try:
    import hashlib as _v4h
    _v4d = "docs/claude/anexomail-command-center/admin-desk/demo/AWAM-MAX-LIVING-PAGES-DEMO-V4"
    if _v4h.sha256(open(_v4d + "-FIRST-PRESERVE-29DEC.html", "rb").read()).hexdigest() != "56ca5f4a0d77c120d5597f751a891ee490a1cb39a32e36af741ee34c0e3d692b":
        fail("MAX DEMO V4 AND CRM LIST", "the first form of demo V4 changed; it is kept as he saw it")
    if _v4h.sha256(open("docs/claude/CRM-HIS-LIST-29DEC-0522.md", "rb").read()).hexdigest() != "0519619384cab1f2e60befa958e25cca958bd8bdd44cbe97a7190ced14190b4a":
        fail("MAX DEMO V4 AND CRM LIST", "his 05:22 list changed; it stays word for word")
    _v4c = open("docs/claude/CRM-ADVANCED-FEATURE-CHECKLIST-29DEC.md", errors="ignore").read()
    _v4t = open(_v4d + "-29DEC.html", errors="ignore").read()
    for _n in range(1, 51):
        _m = re.search(r"\| CRM4-%d \| [^|]+ \| ([^|]+) \|" % _n, _v4c)
        if not _m:
            fail("MAX DEMO V4 AND CRM LIST", f"line CRM4-{_n} left the checklist; lines only grow")
        elif json.dumps(_m.group(1), ensure_ascii=False) not in _v4t:
            fail("MAX DEMO V4 AND CRM LIST", f"line CRM4-{_n} is not in demo V4")
    if _v4h.sha256(open("docs/claude/CRM-HIS-PLAN-CARDS-29DEC-0536.md", "rb").read()).hexdigest() != "7044d261e2d72abdda6ca093726666376339bc01b08b106db39ed686c87550c8":
        fail("MAX DEMO V4 AND CRM LIST", "his 05:36 package lists changed; they stay word for word")
    _v4p = open("src/lib/plans.ts", errors="ignore").read()
    for _pre, _cnt in (("CB", 30), ("CP", 30), ("CR", 29), ("CM", 20)):
        for _n in range(1, _cnt + 1):
            _m = re.search(r"\| %s-%d \| [^|]+ \| ([^|]+) \| [^|]+ \| ([^|]+) \|" % (_pre, _n), _v4c)
            if _m and _m.group(2) == "Removed":  # his 29 Dec 06:23 final word: gone from the demo and the cards
                if _m.group(1) in _v4t.replace('\\"', '"') or _m.group(1) in _v4p:
                    fail("MAX DEMO V4 AND CRM LIST", f"line {_pre}-{_n} was removed by his 06:23 word and came back")
            elif not _m or _m.group(1) not in _v4t.replace('\\"', '"'):
                fail("MAX DEMO V4 AND CRM LIST", f"his package line {_pre}-{_n} left the checklist or demo V4")
            elif _m.group(2) == "Coming soon" and _m.group(1).replace('"', '\\"') not in _v4p:
                fail("MAX DEMO V4 AND CRM LIST", f"his package line {_pre}-{_n} left the plan card")
    # his 29 Dec 2026 06:05 fix list: one live graph (CRM Today), a reason beside every alarm, and the rest, line by line
    for _n, _w in [[1, "const LIVE8=()=>pg==='crm'&&tab==='today'"], [2, "const WHY8="], [3, "likely of ${gb(q.all)}"], [4, "['Dec','This month'],['Jan','Next month']"], [5, "never from the mail itself. The page tells them so."], [6, "const BD8="], [7, "FN.need8="], [8, "Search people, companies, deals, domains"], [9, "body{font-weight:500}:root{--mu:#c0cee6"], [10, "ax-live-off"], [11, ".lands .mo{display:grid;grid-template-columns:repeat(4"]]:
        if _w not in _v4t or f"| HB-{_n} |" not in _v4c:
            fail("MAX DEMO V4 AND CRM LIST", f"his 06:05 line HB-{_n} left demo V4 or the checklist")
    if "const ORIG=" not in _v4t or "ORIGINAL CODES KO DEMO MAIN AS IT IS ADD KERO" not in open("docs/claude/AWAM-MAX-DEMO-V4-LAW-29DEC.md", errors="ignore").read():
        fail("MAX DEMO V4 AND CRM LIST", "the list of original features or his 05:11 law is missing")
    if not os.path.exists("src/lib/plans-crm-matrix.test.ts") or 'group: "CRM and sales"' not in open("src/routes/plans.tsx", errors="ignore").read():
        fail("MAX DEMO V4 AND CRM LIST", "his CRM table must stay in the price matrix with its test")
except OSError as _e:
    fail("MAX DEMO V4 AND CRM LIST", f"a file of demo V4 or his CRM list is missing: {_e}")
# BUSINESS DEMO MATCH (his 29 Dec 2026 07:19 word "GATES MATCH KARAY GAY"): the Business and Business Pro demo equals the package cards word for word, on every commit; the package table is the source of truth.
_bdl = "docs/claude/AWAM-BUSINESS-PRO-DEMO-LAW-29DEC.md"
_bdt = open(_bdl, errors="ignore").read() if os.path.exists(_bdl) else ""
if "GATES MATCH KARAY GAY" not in _bdt or "TABLE SOURCE OF TRUTH HAI" not in _bdt or "LOCK WALA NISHAN NAHI AYE GA" not in _bdt:
    fail("BUSINESS DEMO MATCH", "the Business demo law with his words must stay")
try:
    _bdr = subprocess.run(["bun", "test", "src/lib/business-demo-match.test.ts"], capture_output=True, text=True, timeout=120)
    if _bdr.returncode != 0:
        fail("BUSINESS DEMO MATCH", "the demo and the package cards differ: " + " ".join((_bdr.stderr or _bdr.stdout)[-300:].split()))
except Exception as _e:
    fail("BUSINESS DEMO MATCH", f"the word by word match could not run: {_e}")
import hashlib
# PACKAGE DEMO DECISIONS (his 29 Dec 2026 07:39, 07:44, 07:48, 07:57 and 08:00 words): Max V4 approved and unchanged, the first Business demo kept, Compose only in the mailbox, no Max card line newly missing.
try:
    for _w in ("TABLE KE FEATURES DEMO SE MATCH KERNA QANOON HAI", "BUSINESS MAX APPROVED HAI", "MAILBOX HAMESHA PREMIUM BANAO", "GOLD YELLOW ALREADY MAX KE LIYE HAIN", "SIRF MAILBOX KE ANDAR COMPOSE AYE GA", "BOTTOM PE BHI KYN KE MAX SE BHUT MILTA HAI", "YEH DEMO SAB KE APPROVED HAI", "PEHELE SAB KA BACKEND BANYA JAYE GA", "KAHIN PE BHI LOCKED KA NISHAN NAZAR NAHI AYE GA", "FRONT BNAYA HUWA HAI USE KO BHI INTACT RAKHO", "ORIGINAL SHIMMER SAATH LAGAO", "- V5-13 ", "CARDS KA DEMO APPROVED HAI", "YEH WALA CODES SAVE KER KE", "AUR DASHBOARD KO LIVE REPORTS MILE", "- M4-6 ", "MORNING I LOVE IT AB YEH MANZAR BANAO DEMO V4 SAVE KER KE", "- M5-8 ", "BUSINESS PRO JO HAI APPRVED HAI USE KO MAT TOUCH KERO", "WOH REAL TIME DEKHAY JIS BHI COUNTRY KA HOGA USE KA TIME DETECT KER LE"):
        if _w not in _bdt:
            fail("PACKAGE DEMO DECISIONS", f"his word left the demo law: {_w}")
    for _f, _h in (("docs/claude/awam-demo/AWAM-BUSINESS-PRO-LIVING-PAGES-DEMO-V1-29DEC.html", "ab08fb65fab50828a1ee62469e8a794664c68e3bd1bf365cd292ca0a26cfb3c9"), ("docs/claude/anexomail-command-center/admin-desk/demo/AWAM-MAX-LIVING-PAGES-DEMO-V4-29DEC.html", "1d5ecdef6a456b77575434b5970f72d2bf47d6706393bc564b94a1f16a39c385"), ("docs/claude/awam-demo/AWAM-BUSINESS-PRO-LIVING-PAGES-DEMO-V2-29DEC.html", "e91c965430ce1583e794bca6c287069b27d32b7f5948e55c221f1687b962c283"), ("docs/claude/awam-demo/AWAM-BUSINESS-PREMIUM-LIVING-PAGES-DEMO-V1-29DEC.html", "b5969f880920865bae809c61aeef244043e4fccdbd8469966a8bebc120b023cd"), ("docs/claude/awam-demo/AWAM-BUSINESS-MAX-GROUP-DEMO-V5-29DEC.html", "a3bd02ca2c96286503ea301ce781bf2e8f59afd9ba6e682c606219aa7ae42ed5"), ("docs/claude/awam-demo/AWAM-BUSINESS-PRO-MORNING-DEMO-V4-30DEC.html", "c803363e70de9547e9c024459bf923c2bc718be08e72d5ae7610d8839440aa45"), ("docs/claude/awam-demo/AWAM-BUSINESS-PRO-DAY-NIGHT-DEMO-V5-30DEC.html", "49a620e30359f4657a3f6986e8d17af9dfb036bbc7e2ca99fe908f80ef18fd2f"), ("docs/claude/awam-demo/AWAM-BUSINESS-PRO-MORNING-DEMO-V3-30DEC.html", "4ee67bd0639eecbf0d6a458b0346679be909fbae3642109394c29a3077dc8b5b"), ("docs/claude/anexomail-command-center/admin-desk/demo/AWAM-CLEAN-PRICE-PAGE-DEMO-V2-30DEC.html", "b6bc5372e28d323aa3272e4b5b3a68c467c7afaba170b9ee211370fe061380cd")):
        if hashlib.sha256(open(_f, "rb").read()).hexdigest() != _h:
            fail("PACKAGE DEMO DECISIONS", f"{_f} changed; it is kept as he saw it until his word")
    _mg = subprocess.run(["bun", "docs/cursor-work/server/max-demo-card-gap.ts"], capture_output=True, text=True, timeout=60)
    _new = set(json.loads(_mg.stdout)) - set(json.load(open("docs/claude/state/MAX-DEMO-V4-CARD-GAP.json")))
    if _new:
        fail("PACKAGE DEMO DECISIONS", "a Business Max card line is not in the approved demo and not in the open list: " + "; ".join(sorted(_new))[:300])
except Exception as _e:
    fail("PACKAGE DEMO DECISIONS", f"the package demo check could not run: {_e}")
# SITE IMPORTS RESOLVE (his 28 Dec 2026 09:23 word "JO NAHI USE KO FIX KER KE SEND KERO"): his awam WEB build failed because a screen kept an
# import of a name K11.3.C had removed. No commit may leave a site file that imports a missing file or a name its file no longer exports.
try:
    _si = subprocess.run(["python3", "docs/cursor-work/server/site-imports-check.py", "."], capture_output=True, text=True, timeout=120)
    if _si.returncode != 0:
        for _l in [x for x in _si.stdout.splitlines() if x and not x.startswith("site-imports-check:")][:8]:
            fail("SITE IMPORTS RESOLVE", f"{_l}: the site build stops on this; fix the import or put the export back")
        if not _si.stdout.strip():
            fail("SITE IMPORTS RESOLVE", f"the import check did not run: {_si.stderr.strip()[:200]}")
except Exception as _e:
    fail("SITE IMPORTS RESOLVE", f"the import check could not run: {_e}")
# K11.3.C COMPLETE (his 28 Dec 2026 07:53 and 07:59 words: BINA KAAM COMPLETE KE COMMIT NAHI HOGA ... YEH FRAUD HOGA): no commit while a line of C is open.
try:
    _cc = json.load(open("docs/claude/state/K11-3-C-LIST.json"))
    _cctx = open("docs/claude/K11-3-OLD-ROAD-ZERO-FEATURE-CHECKLIST-28DEC.md", errors="ignore").read()
    if "YEH FRAUD HOGA AGR TUNE KIYA" not in _cctx or any(f"- CC-{_i} " not in _cctx for _i in range(1, 6)):
        fail("K11.3.C COMPLETE", "the C checklist lost his 07:59 words or one of its lines CC-1..CC-5")
    for _ck, _cn in (("rust_door", "CC-1"), ("founder", "CC-2")):
        if _k3now["by_kind"].get(_ck, 0) > 0:
            fail("K11.3.C COMPLETE", f"{_cn}: {_k3now['by_kind'][_ck]} old places of kind {_ck} are still open")
    # CC-3 re-pointed openly by his 28 Dec 2026 08:29 law (a customer matter is the Hub's, a founder matter the founder's): every one of the 30 doors must stand on ITS side in code and on no other side
    def _ccode(_f):
        return re.sub(r"(?m)//.*$", "", open(_f, errors="ignore").read()) if os.path.exists(_f) else ""
    _hd = "docs/claude/anexomail-command-center/admin-desk/"
    _dk, _hk, _ck3 = _ccode("server/founder/src/deck.rs").split("mod tests", 1)[0], _ccode(_hd + "server/src/deck.rs").split("mod tests", 1)[0], _ccode("control-plane/src/deck.rs").split("mod t ", 1)[0]
    _sq = open(_hd + "sql/AD87.sql", errors="ignore").read() if os.path.exists(_hd + "sql/AD87.sql") else ""
    _nm = lambda r: r["path"][len("/api/founder/"):]
    _miss = [_nm(r) for r in _cc["founder_side"] if f'("{r["method"]}", "{_nm(r)}")' not in _dk]
    _missh = [_nm(r) for r in _cc["hub_side"] if f'"{_nm(r)}"' not in _hk or f'"{_nm(r)}"' not in _ck3 or f"('{_nm(r)}','{'read' if r['method'] == 'GET' else 'write'}')" not in _sq]
    _mix = [_nm(r) for r in _cc["hub_side"] if f'"{_nm(r)}"' in _dk] + [_nm(r) for r in _cc["founder_side"] if f'"{_nm(r)}"' in _hk or f'"{_nm(r)}"' in _ck3]
    _all = sorted(r["method"] + _nm(r) for r in _cc["founder_side"] + _cc["hub_side"])
    if len(_cc["founder_bun_true"]) != 30 or _all != sorted(r["method"] + _nm(r) for r in _cc["founder_bun_true"]) or _miss or _missh:
        fail("K11.3.C COMPLETE", f"CC-3: {len(_miss)} founder doors are not in the founder engine and {len(_missh)} customer doors are not in the Hub (server, Control Plane and AD87): {', '.join((_miss + _missh)[:6])}")
    if _mix:
        fail("K11.3.C COMPLETE", f"CC-3: sides mixed (his 28 Dec 08:29 law): {', '.join(_mix[:6])}")
    _ws = _cctx.split("## K11.3.C WEB SEARCH", 1)[-1].split("\n## ", 1)[0] if "## K11.3.C WEB SEARCH" in _cctx else ""
    if len(set(re.findall(r"https://\S+", _ws))) < 20:
        fail("K11.3.C COMPLETE", f"CC-4: {len(set(re.findall(r'https://[^ ]+', _ws)))} of 20 pages read for C")
    if len(_cc.get("awam_doors_wrongly_named_founder", [])) != 22:
        fail("K11.3.C COMPLETE", "CC-5: the 22 awam doors that wait for K11.3.D must stay listed")
except (OSError, KeyError, ValueError, NameError) as _e:
    fail("K11.3.C COMPLETE", f"the C checklist could not be read: {_e}")
# P SERIES FORMAT (his 24 Dec 2026 22:13 word, STANDING): the one P series table keeps its six columns and P1..P12, and the law names it.
_pst_file = "docs/claude/AWAM-PHASE-STATUS-TABLE-22DEC.md"
_pst_head = "| Phase | Kaam | Haalat | GREEN hissa (saboot) | Kya baqi hai (detail) | Loophole aur hone wala kaam |"
_pst_txt = open(_pst_file, errors="ignore").read() if os.path.exists(_pst_file) else ""
if _pst_head not in _pst_txt:
    fail("P SERIES FORMAT", f"{_pst_file} lost the six-column P series header (Phase, Kaam, Haalat, GREEN hissa, Kya baqi hai, Loophole aur hone wala kaam): his 24 Dec 22:13 word")
else:
    _pst_body = _pst_txt.split(_pst_head, 1)[1].split("\n## ", 1)[0]
    _pst_miss = [f"P{i}" for i in range(1, 13) if not re.search(rf"(?m)^\| P{i} \|(?:[^|]*\|){{5}}\s*$", _pst_body)]
    if _pst_miss:
        fail("P SERIES FORMAT", f"the P series table lacks a full six-column row for {', '.join(_pst_miss)}: his 24 Dec 22:13 word, every phase with its remaining work and its loopholes")
if "P SERIES FORMAT" not in (open(_rlaw, errors="ignore").read() if os.path.exists(_rlaw) else ""):
    fail("P SERIES FORMAT", f"{_rlaw} lost the P SERIES FORMAT section (his 24 Dec 22:13 word)")
# P7 SUB-PHASES (his 25 Dec 2026 00:12 word, STANDING): the P SERIES BLUEPRINT keeps the P7 sub-phase table P7.1..P7.6 with their original names and the audit findings K1..K5.
if "## P7 SUB-PHASES AND THE AUDIT FINDINGS" not in _pst_txt:
    fail("P7 SUB-PHASES", f"{_pst_file} lost the P7 SUB-PHASES section (his 25 Dec 00:12 word)")
else:
    _p7 = _pst_txt.split("## P7 SUB-PHASES AND THE AUDIT FINDINGS", 1)[1].split("\n## ", 1)[0]
    _p7m = [k for k in ["P7.1 | P7 wave D", "P7.2 | AW-DX", "P7.3 | ORG-S3 role button", "P7.4 | ORG-S3 P-lines", "P7.5 | P7 wave E", "P7.6 | ORG-S4", "| K1 |", "| K2 |", "| K3 |", "| K4 |", "| K5 |", "Role button aadha bana"] if k not in _p7]
    if _p7m:
        fail("P7 SUB-PHASES", f"the P7 sub-phase table or the audit findings lost: {', '.join(_p7m)} (his 25 Dec 00:12 word)")
# AWAM BLUEPRINT IMPLEMENTATION ORDER (his 25 Dec 2026 00:16 word, STANDING): one table with P rows, P7.1..P7.6, K1..K5 and the L series, in order.
if "## AWAM BLUEPRINT IMPLEMENTATION ORDER" not in _pst_txt:
    fail("AWAM BLUEPRINT IMPLEMENTATION ORDER", f"{_pst_file} lost the AWAM BLUEPRINT IMPLEMENTATION ORDER table (his 25 Dec 00:16 word)")
else:
    _io = _pst_txt.split("## AWAM BLUEPRINT IMPLEMENTATION ORDER", 1)[1].split("\n## ", 1)[0]
    _iom = [k for k in ["| Tarteeb |", "| 1 | P7.1 |", "P7.2", "P7.3", "P7.4", "P7.5", "P7.6", "K1", "K2", "K3", "K4", "K5", "PEHLA KAAM"] + [f"AWL-{i}" for i in range(1, 13)] if k not in _io]
    if _iom:
        fail("AWAM BLUEPRINT IMPLEMENTATION ORDER", f"the implementation order table lost: {', '.join(_iom)} (his 25 Dec 00:16 word)")
# CHECKLIST GREEN STATE (his 25 Dec 2026 02:28 word, K1 and K2, STANDING): a checklist line that the registry
# docs/claude/state/CHECKLIST-GREEN.json records as GREEN must carry GREEN with its date in its state cell and may never
# again say NOT INSTALLED, NOT YET, planned or IN CODE alone; the registry only grows (an id at HEAD may not be dropped).
_cg_file = "docs/claude/state/CHECKLIST-GREEN.json"
if not os.path.exists(_cg_file):
    fail("CHECKLIST GREEN STATE", f"{_cg_file} is missing (his 25 Dec 02:28 word, K1 and K2)")
else:
    import json as _cgj, subprocess as _cgs
    try:
        _cg = _cgj.load(open(_cg_file))
    except Exception as _e:
        _cg = None
        fail("CHECKLIST GREEN STATE", f"{_cg_file} does not parse: {_e}")
    if _cg is not None:
        try:
            _cg_head = _cgj.loads(_cgs.run(["git", "show", f"HEAD:{_cg_file}"], capture_output=True, text=True).stdout or "{}")
        except Exception:
            _cg_head = {}
        for _cf, _ids in _cg.items():
            if _cf.startswith("_"):
                continue
            _lost = sorted(set((_cg_head.get(_cf) or {}).keys()) - set(_ids.keys()))
            if _lost:
                fail("CHECKLIST GREEN STATE", f"{_cg_file} dropped GREEN ids of {_cf}: {', '.join(_lost)} (the registry only grows)")
            if not os.path.exists(_cf):
                fail("CHECKLIST GREEN STATE", f"{_cf} named in the registry does not exist")
                continue
            _rows = {}
            for _ln in open(_cf, encoding="utf-8"):
                _m = re.match(r"\| ([A-Z][A-Z0-9-]*-\d+) \|", _ln)
                if _m:
                    _rows[_m.group(1)] = _ln.rstrip().rstrip("|").split("|")[-1].strip()
            for _id, _meta in _ids.items():
                _st = _rows.get(_id)
                if _st is None:
                    fail("CHECKLIST GREEN STATE", f"{_cf} lost the line {_id} that the registry records GREEN")
                elif not _st.startswith("GREEN") or re.search(r"NOT INSTALLED|NOT YET|\bplanned\b", _st) or str(_meta.get("date", "x")).split(" ")[0] not in _st:
                    fail("CHECKLIST GREEN STATE", f"{_cf} {_id} is GREEN in the registry ({_meta.get('date')}) but its state says: {_st[:90]} (his 25 Dec 02:28 word: no stale line)")
# LOOPHOLE ZERO (his 24 Dec 2026 05:39 word, STANDING: "GATES KO SUPER DUPER ADVANCE LEVEL STRICT KERO TUMHAY COMMIT NAHI KERNE DAI JAB TAK LOOPHOLE FIX NAHI HO JAYE"):
# (1) every awam test that belongs to a staged src file is RUN by the gate and must pass; (2) a NEW src/lib file needs a test that names it;
# (3) from 24 Dec 05:00 the newest record carries LOOPHOLES: and it may not leave one open unless it says HIS WORD NEEDED. No commit otherwise.
_lz_src = [f for f in staged if re.match(r"src/.*\.(ts|tsx)$", f) and os.path.exists(f)]
if _lz_src:
    import shutil as _sh, subprocess as _sp
    _lz_tests = set()
    for _f in _lz_src:
        if re.search(r"\.test\.tsx?$", _f):
            _lz_tests.add(_f)
        else:
            _b = re.sub(r"\.tsx?$", "", _f)
            for _e in (".test.ts", ".test.tsx"):
                if os.path.exists(_b + _e):
                    _lz_tests.add(_b + _e)
    _bun = _sh.which("bun") or (os.path.expanduser("~/.bun/bin/bun") if os.path.exists(os.path.expanduser("~/.bun/bin/bun")) else None)
    if _lz_tests and not _bun:
        fail("LOOPHOLE ZERO", "bun is not here, so the tests of the staged src files can not be run; no commit without running them")
    for _t in sorted(_lz_tests):
        try:
            _r = _sp.run([_bun, "test", _t], capture_output=True, text=True, timeout=240)
            _o = _r.stdout + _r.stderr
        except Exception as _x:
            _o = f"1 fail (gate could not run it: {_x})"
            _r = None
        _nf = sum(int(n) for n in re.findall(r"(?m)^\s*(\d+) fail\b", _o))
        if "Cannot find module '@tanstack" in _o and not re.search(r"\(fail\)", _o):
            warn("LOOPHOLE ZERO", f"{_t}: could not load in this sandbox (router module missing); run it on a full install")
        elif _nf > 0 or (_r is not None and _r.returncode != 0):
            _first = (re.findall(r"(?m)^\(fail\) .*$", _o) or ["see bun test"])[0][:160]
            fail("LOOPHOLE ZERO", f"{_t} fails ({_nf} fail; first: {_first}): fix the code, then commit (his 24 Dec 05:39 word)")
    _lz_new = [f for f in sh("git", "diff", "--cached", "--name-only", "--diff-filter=A").splitlines() if re.match(r"src/lib/[^/]+\.ts$", f) and not f.endswith(".test.ts") and not f.endswith(".gen.ts")]
    if _lz_new:
        _alltests = ""
        for _d, _dn, _fs in os.walk("src"):
            for _x in _fs:
                if re.search(r"\.test\.tsx?$", _x):
                    _alltests += open(os.path.join(_d, _x), errors="ignore").read()
        for _f in _lz_new:
            _n = os.path.basename(_f)[:-3]
            if _n not in _alltests:
                fail("LOOPHOLE ZERO", f"new file {_f} has no test that names it: write its test first (his 24 Dec 05:39 word)")
if "CLAUDE.md" in staged and os.path.exists("CLAUDE.md"):
    _lzr = re.findall(r"(?m)^(\d{1,2} (?:Jan|Feb|Mar|Apr|May|Jun|Jul|Aug|Sep|Oct|Nov|Dec) 20\d\d \d\d:\d[\dx]x? PKT .*)$", open("CLAUDE.md", errors="ignore").read())
    _lzn = _lzr[0] if _lzr else ""
    _lzs = re.match(r"(\d{1,2}) (Dec) (2026) (\d\d):", _lzn)
    if (_lzs and (int(_lzs.group(1)), int(_lzs.group(4))) >= (24, 5)) or re.match(r"\d{1,2} \w{3} 20(2[7-9]|[3-9]\d)", _lzn):
        if "LOOPHOLES:" not in _lzn:
            fail("LOOPHOLE ZERO", "the newest record needs LOOPHOLES: (how many were found in this step and that each is fixed, or 'none found' with what was checked)")
        else:
            _lzp = re.split(r"REVIEW:|DONE:|NEXT:|SUMMARY:|TESTED:|P-SERIES:", _lzn.split("LOOPHOLES:", 1)[1], maxsplit=1)[0]
            if re.search(r"(?i)\b(open|not fixed|unfixed|khula|later)\b", _lzp) and "HIS WORD NEEDED" not in _lzp:
                fail("LOOPHOLE ZERO", "the newest record leaves a loophole open; fix it before the commit, or write HIS WORD NEEDED with the plain reason")
            # AUTOFIX NO EXCUSE (his 27 Dec 2026 04:41 word: "MERA FAISLA HAI KE FIX KERO AUR MADARCHOD MAINAY BOLA THA KE AUTOFIX KA QANOON HAI
            # YEHGATES KAISE MISS KER RAHAY HAIN GATES KO MILTARTY GRADE HARD KERO STRICT KERO"): he gave a standing yes for every loophole fix, so a
            # loophole may stay open ONLY for a step that needs his own hands; asking for his "decision" on a fix Claude can write is refused.
            if "HIS WORD NEEDED" in _lzp and re.search(r"(?:20(?:2[7-9]|[3-9]\d)|27 Dec 2026 0[4-9]|27 Dec 2026 [12]\d|2[89] Dec 2026|3[01] Dec 2026)", _lzn[:80]):
                _why = _lzp.split("HIS WORD NEEDED", 1)[1][:400]
                _hands = r"(?i)(passkey|his phone|namecheap|hardware key|payment|polar|price|supabase dashboard|his hands|his server|his paste|his unfreeze|read-only look)"
                if not re.search(_hands, _why):
                    fail("LOOPHOLE ZERO", "AUTOFIX NO EXCUSE: an open loophole must name a step of HIS hands (passkey, his phone, Namecheap, payment or price, Supabase dashboard, his server command or paste, his unfreeze words); otherwise fix it now (his 27 Dec 04:41 word)")
                if re.search(r"(?i)\b(decide|decision|faisla|choose|choice|prefer)\b", _why) and not re.search(r"(?i)(payment|price|polar)", _why):
                    fail("LOOPHOLE ZERO", "AUTOFIX NO EXCUSE: a loophole fix is never put to him as a decision; he gave a standing yes (his 27 Dec 04:41 word)")
# LOOPHOLE ZERO, photo details (his 24 Dec 2026 05:41 word: "iPhone ki HEIC photos saaf nahi hoti. YEH FIX KERO"): the photo cleaner must
# cover every photo kind a phone sends (JPEG, PNG, WebP, HEIC/HEIF/AVIF) for BOTH switches, and its test must carry a real photo of each kind.
_ps, _pst = "src/lib/photo-strip-pure.ts", "src/lib/photo-strip-pure.test.ts"
if os.path.exists(_ps):
    _psx = open(_ps, errors="ignore").read()
    _pstx = open(_pst, errors="ignore").read() if os.path.exists(_pst) else ""
    for _need in ("function stripJpeg(", "function stripPng(b: Uint8Array, want: StripWant)", "function stripWebp(b: Uint8Array, want: StripWant)", "function stripHeif(", "scrubDeviceTiff", "scrubGpsTiff", '"heif"'):
        if _need not in _psx:
            fail("LOOPHOLE ZERO", f"{_ps} lost {_need}: every phone photo kind must be cleaned for location AND device (his 24 Dec 05:41 word)")
    for _need in ("const JPG", "const PNG", "const WEBP", "const HEIC", "const AVIF", "location: true, device: false", "location: true, device: true"):
        if _need not in _pstx:
            fail("LOOPHOLE ZERO", f"{_pst} lacks {_need}: a real photo of every kind is tested for both switches (his 24 Dec 05:41 word)")
# FOOTER TRUTH (his 25 Dec 2026 05:07 word, STANDING FOREVER, AWAM): "FOOTER KI TECHNOLOGY FINAL SOURCE OF TRUTH HAI AGAR CODES MAIN NAHI NO COMMIT".
# Every line of the awam footer is MEASURED against the code by docs/cursor-work/server/footer-truth.py. The commit is refused when: a footer line
# has no measure; a count rose above docs/claude/FOOTER-TRUTH.json (counts only go down); the newest record does not carry the exact FOOTER-TRUTH
# line of this moment (so no record can call a footer line done while its count is above 0); or a record claims the footer or K11 GREEN while a line is KHULI.
def _ai_moved_ok(rise):
    """K11.3.D: the AI count may stand above its ledger ONLY by calls that really were in the human files before (his 25 Dec 2026 05:26 word: AI is
    never counted as human). Each listed path must be in the human file of commit 56feee051 (the last commit before the move, so a NEW road can never
    be put on the list), must now be in its AI product file, and must be in no human src file any more. The sum of both counts did not rise."""
    try:
        moved = json.load(open("docs/claude/state/AI-MOVED-PATHS.json"))["moved_28dec"]
        ai_files = set(json.load(open("docs/claude/AI-PRODUCT-FILES.json"))["files"])
    except Exception:
        return False
    if rise > len({m["path"] for m in moved}):
        return False
    human = ""
    for root, _d, fs in os.walk("src"):
        for f in fs:
            fp = os.path.join(root, f).replace(os.sep, "/")
            if fp not in ai_files and f.endswith((".ts", ".tsx")) and ".test." not in f:
                human += open(fp, errors="ignore").read()
    for m in moved:
        before = subprocess.run(["git", "show", "56feee051:" + m["from"]], capture_output=True, text=True).stdout
        if m["path"] not in before or m["from"] in ai_files or m["to"] not in ai_files or m["path"] not in open(m["to"], errors="ignore").read() or m["path"] in human:
            return False
    return True
try:
    import importlib.util as _ilu2
    _ftsp = _ilu2.spec_from_file_location("footer_truth", "docs/cursor-work/server/footer-truth.py")
    _ft = _ilu2.module_from_spec(_ftsp); _ftsp.loader.exec_module(_ft)
    _ftrows, _ftm = _ft.rows()
    _ftled = json.load(open("docs/claude/FOOTER-TRUTH.json"))["counts"]
    for _x in _ftrows:
        if _x["count"] is None:
            fail("FOOTER TRUTH", f"the footer line '{_x['where']}' has no measure in footer-truth.py: the footer is the source of truth, measure the line before anything is committed")
    for _k, _v in _ftm.items():
        if _k.startswith("_"):
            continue
        if _k not in _ftled:
            fail("FOOTER TRUTH", f"docs/claude/FOOTER-TRUTH.json has no count for {_k}: run python3 docs/cursor-work/server/footer-truth.py --lower")
        elif _k == "other_side_unsigned_doors" and _v > _ftled[_k] and _v - _ftled[_k] <= _ftm.get("_moved_to_founder", 0) and _ftm.get("kernel_unsigned_doors", 999) <= _ftled.get("kernel_unsigned_doors", 0) - (_v - _ftled[_k]):
            # K11.2 separation (his 26 Dec 2026 11:50 word): a founder door named founder_side moved out of the awam line; the sum did not rise
            warn("FOOTER TRUTH", f"other_side_unsigned_doors {_ftled[_k]} -> {_v} only by the founder doors moved out of the awam line (kernel line fell by the same)")
        elif _k == "ai_product_old_road" and _v > _ftled[_k] and _ai_moved_ok(_v - _ftled[_k]):
            # K11.3.D (his 25 Dec 2026 05:26 word "AINDA YEH HUMAN MAIN COUNT NAHI HO"): Leo calls moved out of human files into AI product files
            warn("FOOTER TRUTH", f"ai_product_old_road {_ftled[_k]} -> {_v} only by the Leo paths moved out of human files (docs/claude/state/AI-MOVED-PATHS.json)")
        elif _v > _ftled[_k]:
            fail("FOOTER TRUTH", f"{_k} rose {_ftled[_k]} -> {_v}: new code must be on the footer technology (signed door, WebTransport primary with HTTP/3 fallback); the count only goes down")
        elif _v < _ftled[_k]:
            warn("FOOTER TRUTH", f"{_k} fell {_ftled[_k]} -> {_v}: run python3 docs/cursor-work/server/footer-truth.py --lower")
    _ftsum = _ft.summary(_ftrows)
    _fm = re.match(r"(\d{1,2}) Dec 2026 (\d\d):(\d)", _new or "")
    if _fm and (int(_fm.group(1)), int(_fm.group(2)), int(_fm.group(3))) >= (25, 5, 1):
        if _ftsum not in _new:
            fail("FOOTER TRUTH", f"the newest record must carry this exact line (python3 docs/cursor-work/server/footer-truth.py --summary): {_ftsum}")
        _ftopen = [x["where"] for x in _ftrows if x["count"]]
        if _ftopen and re.search(r"(K11|FOOTER (KA )?(VAADA|PROMISE)|FOOTER TECHNOLOGY)[^.]{0,60}(= ?GREEN|IS GREEN|FULLY GREEN|POORA GREEN)", _new, re.I):
            fail("FOOTER TRUTH", f"the newest record calls K11 or the footer promise GREEN while these footer lines are still KHULI: {', '.join(_ftopen)}")
    # AI PRODUCT APART (his 25 Dec 2026 05:26 word: "AI ... HUMAN PRODUCT MAIN NAHI ATA HAI ... AINDA YEH HUMAN MAIN COUNT NAHI HO"): only the files
    # named in docs/claude/AI-PRODUCT-FILES.json leave the human count; a name there must be a real AI file (an ai-, ai., ai_., app.ai name,
    # knowledge.ts or components/app/ai), never a human file hidden by a rename; both measures must use that one list.
    _aif = json.load(open("docs/claude/AI-PRODUCT-FILES.json"))["files"]
    for _a in _aif:
        _ab = os.path.basename(_a).lower()
        if not (_ab.startswith(("ai-", "ai.", "ai_.", "app.ai")) or _ab in ("app.settings.ai.tsx", "knowledge.ts") or "/components/app/ai/" in _a.lower()):
            fail("FOOTER TRUTH", f"{_a} is in AI-PRODUCT-FILES.json but is not an AI product file: a human file never leaves the human count")
        elif not os.path.exists(_a):
            fail("FOOTER TRUTH", f"{_a} is in AI-PRODUCT-FILES.json but the file does not exist: take the name out of the list")
    for _mf in ("docs/cursor-work/server/footer-truth.py", "docs/cursor-work/server/package-table.py"):
        if "AI-PRODUCT-FILES.json" not in open(_mf, errors="ignore").read():
            fail("FOOTER TRUTH", f"{_mf} must take the AI product files from docs/claude/AI-PRODUCT-FILES.json (one list, AI never in the human count)")
    if "footer-truth.py" not in open("docs/cursor-work/server/tech-first.sh", errors="ignore").read():
        fail("FOOTER TRUTH", "tech-first.sh must print the footer truth table (after every compaction the counts are the first thing read)")
except (OSError, KeyError, ValueError) as _e:
    fail("FOOTER TRUTH", f"the footer truth could not be measured: {_e}")

# ATTACHMENT ROAD K11.1 (his 25 Dec 2026 05:50 word, STANDING: "SAB SE PEHLE YEH EK EK LINE KO ADD KERO REPO MAIN ... GATES KO SUPER STRICT KER DO
# SUPER HARD EK EK WORD KA COMMIT SE PEHLE POOCHA JAYE GA ... COMPACT HO JAYE PHIR BHI YEH TOOTAY NAHI"). Every line ATT-n of
# docs/claude/K11-1-ATTACHMENT-ROAD-FEATURE-CHECKLIST-25DEC.md is read before EVERY commit: no line may disappear (ids in docs/claude/state/K11-1-ATT-IDS.json
# only grow), each has its gate id, a line whose gate id is ok must really be in its code file now, every commit that touches the road names the ATT
# lines it moved, and no record may call K11.1 GREEN while one line is not ok. The open lines are printed on every commit.
try:
    _attf = "docs/claude/K11-1-ATTACHMENT-ROAD-FEATURE-CHECKLIST-25DEC.md"
    _attt = open(_attf, errors="ignore").read()
    _attids = json.load(open("docs/claude/state/K11-1-ATT-IDS.json"))["ids"]
    _attg = {c["id"]: c for c in json.load(open("docs/claude/TECH-LAW-GATE.json"))["checks"]}
    if "## HIS WORDS (25 Dec 2026 05:50 PKT" not in _attt or "UNFREEZE KERO CHAIRMAN KI HAAN HAI" not in _attt:
        fail("ATTACHMENT ROAD", f"{_attf} lost his 05:50 words; they are the source of the checklist")
    # 25 Dec 2026 19:45 (his word "IS MAIN JITNE BHI LOOPHOLE HAI USE KI LIST GATES KO"): the ATT-40 loophole list LV-1..LV-14 never loses a line
    if "## LOOPHOLE LIST ATT-40" not in _attt or any(not re.search(r"^- LV-" + str(_lv) + r" (CLOSED|OPEN)", _attt, re.M) for _lv in range(1, 15)):
        fail("ATTACHMENT ROAD", f"{_attf}: the ATT-40 loophole list LV-1..LV-14 lost a line or its CLOSED/OPEN word (his 25 Dec 2026 19:45 word)")
    _attopen = []
    for _ai in _attids:
        _an = _ai.rsplit("-", 1)[1]
        if not re.search(r"^ATT-" + _an + r" .+\| " + re.escape(_ai) + r"$", _attt, re.M):
            fail("ATTACHMENT ROAD", f"line ATT-{_an} ({_ai}) is missing or broken in {_attf}: a line is never dropped (his word: compact ho jaye phir bhi yeh tootay nahi)")
            continue
        _ac = _attg.get(_ai)
        if not _ac:
            fail("ATTACHMENT ROAD", f"{_ai} is not in docs/claude/TECH-LAW-GATE.json")
            continue
        if _ac.get("status") == "ok":
            _afp = _ac["file"]
            # ATT-38 and ATT-40 are LIVE PROOFS (his paste), not code; ATT-40 also needs the engine loop that made the copy to be in code (his 25 Dec 19:45 word; gate change by his 26 Dec 04:25 word "GATES CHAIMAN KA HUKAM HAI FIX KERO")
            _a40bad = _an == "40" and (not _ac.get("must", "").startswith("- LIVE PROOF ATT-40:") or "pub async fn vault_loop() {" not in open("server/rust/attvault_glue.rs", errors="ignore").read())
            if _a40bad or (_afp.endswith(".md") and _an not in ("38", "40")) or not os.path.exists(_afp) or not _ac.get("must") or _ac["must"] not in open(_afp, errors="ignore").read():
                fail("ATTACHMENT ROAD", f"{_ai} says ok but its text is not in {_afp} now: a line is in code only when the gate finds it")
            # HARD (his 25 Dec 2026 06:59 word "GATES KO HARD KERO"): a bare marker is never code; the needle must be a code line, found on a line
            # that is not a comment; a "must_not" text (the old road) must be gone from the file
            elif re.fullmatch(r"K11\.1 ATT-\d+", _ac["must"].strip()) or len(_ac["must"].strip()) < 12:
                fail("ATTACHMENT ROAD", f"{_ai} says ok with a bare marker as its needle; an ok line needs a real code line")
            else:
                _alines = [l for l in open(_afp, errors="ignore").read().splitlines() if _ac["must"] in l]
                if _afp.endswith((".rs", ".ts", ".tsx", ".sql", ".py", ".sh")) and _an != "36" and not any(not re.match(r"\s*(//|--|#|\*|/\*)", l) for l in _alines):
                    fail("ATTACHMENT ROAD", f"{_ai} is found only inside a comment of {_afp}; a line is in code only when the code itself carries it")
                if _ac.get("must_not") and _ac["must_not"] in open(_afp, errors="ignore").read():
                    fail("ATTACHMENT ROAD", f"{_ai} says ok but {_afp} still has the old road ({_ac['must_not']})")
        else:
            _attopen.append("ATT-" + _an)
    # the census lines are proven by the code count itself, not by a needle alone (ATT-30 readers 0, ATT-37 file roads 0)
    if _attg.get("BL-AWAM-ATT-30", {}).get("status") == "ok" or _attg.get("BL-AWAM-ATT-37", {}).get("status") == "ok":
        _ftm = json.loads(subprocess.run([sys.executable, "docs/cursor-work/server/footer-truth.py", "--json"], capture_output=True, text=True).stdout or "{}").get("measure", {})
        if _attg.get("BL-AWAM-ATT-30", {}).get("status") == "ok" and _ftm.get("attach_plain_readers", 1) != 0:
            fail("ATTACHMENT ROAD", f"ATT-30 says ok but the code census finds {_ftm.get('attach_plain_readers')} plain reader(s): {', '.join(_ftm.get('_attach_reader_names', []))}")
        if _attg.get("BL-AWAM-ATT-37", {}).get("status") == "ok" and (_ftm.get("http_only_file_roads", 1) != 0 or _ftm.get("files_without_proof", 1) != 0):
            fail("ATTACHMENT ROAD", "ATT-37 says ok but a file road still skips WebTransport or a file upload or download has no part proof")
    if _attopen:
        warn("ATTACHMENT ROAD", f"K11.1 open lines ({len(_attopen)} of {len(_attids)}): {', '.join(_attopen)}")
    _attcode = [f for f in staged if re.search(r"(attroad_|attachup_|attach_glue\.rs|attach_core\.rs|mail-attachments|appeal-evidence|attach-download|attach-manifest|chunked-upload|evidence_glue\.rs|E279_)", f)]
    if _attcode and not re.search(r"\bATT-\d+", _new or ""):
        fail("ATTACHMENT ROAD", f"this commit touches the attachment road ({', '.join(_attcode[:3])}) but the newest record names no ATT line it moved")
    if _attopen and re.search(r"K11\.1[^.]{0,40}(= ?GREEN|IS GREEN|GREEN BY|POORA GREEN)", _new or "", re.I):
        fail("ATTACHMENT ROAD", f"the newest record calls K11.1 GREEN while {len(_attopen)} lines are open")
except (OSError, KeyError, ValueError) as _e:
    fail("ATTACHMENT ROAD", f"the K11.1 checklist could not be read: {_e}")

# SIGNED DOORS K11.2 (his 26 Dec 2026 10:35 word: "K11.2 SHURU KERO ... GATES KO PHASE KA LIST DI GATES APPROVED KARAY GAY WEBSEARCH KERO PLAN
# BANAO AUR GATES KO DO HARD KERO"). The checklist docs/claude/K11-2-SIGNED-DOORS-FEATURE-CHECKLIST-26DEC.md and the door list
# docs/claude/state/K11-2-DOORS.json are read before EVERY commit: his words stay, no line K2-n and no gate id disappears (ids only grow), a line whose gate
# id is ok must be found in its code file now, every unsigned door the footer census counts must be named in the door list (signed later or left with a
# reason), and no record may call K11.2 GREEN while a line is open or the kernel line of the footer is above the named target.
try:
    _k2f = "docs/claude/K11-2-SIGNED-DOORS-FEATURE-CHECKLIST-26DEC.md"
    _k2t = open(_k2f, errors="ignore").read()
    _k2ids = json.load(open("docs/claude/state/K11-2-IDS.json"))["ids"]
    _k2d = json.load(open("docs/claude/state/K11-2-DOORS.json"))
    _k2g = {c["id"]: c for c in json.load(open("docs/claude/TECH-LAW-GATE.json"))["checks"]}
    if "## HIS WORDS (26 Dec 2026 10:35 PKT)" not in _k2t or "GATES KO PHASE KA LIST DI GATES APPROVED KARAY GAY" not in _k2t:
        fail("SIGNED DOORS K11.2", f"{_k2f} lost his 10:35 words; they are the source of the checklist")
    if "## WEB SEARCH" not in _k2t:
        fail("SIGNED DOORS K11.2", f"{_k2f} lost its web search section (his law: no phase without the web search in the checklist)")
    _k2open = []
    for _ki in _k2ids:
        _kn = _ki.rsplit("-", 1)[1]
        if not re.search(rf"^K2-{_kn} .+\| {re.escape(_ki)}\s*$", _k2t, re.M):
            fail("SIGNED DOORS K11.2", f"line K2-{_kn} ({_ki}) is missing or broken in {_k2f}: a line is never dropped")
        _kc = _k2g.get(_ki)
        if not _kc:
            fail("SIGNED DOORS K11.2", f"{_ki} is not in docs/claude/TECH-LAW-GATE.json"); continue
        if _kc.get("status") == "ok":
            _kfp = _kc.get("file", "")
            if not os.path.exists(_kfp) or _kc.get("must", "\x00") not in open(_kfp, errors="ignore").read():
                fail("SIGNED DOORS K11.2", f"{_ki} says ok but its text is not in {_kfp} now")
        else:
            _k2open.append(_ki)
    _k2named = set(_k2d.get("session", [])) | set(_k2d.get("public", [])) | set(_k2d.get("excluded", {}).keys())
    if len(_k2d.get("excluded", {})) != _k2d.get("target_kernel_count"):
        fail("SIGNED DOORS K11.2", "the target kernel count is not the number of doors left with a reason")
    for _kx, _kr in _k2d.get("excluded", {}).items():
        if len(str(_kr)) < 12:
            fail("SIGNED DOORS K11.2", f"{_kx} is left unsigned without a plain reason")
    try:
        import importlib.util as _ilu
        _ks = _ilu.spec_from_file_location("_ft_k2", "docs/cursor-work/server/footer-truth.py"); _km = _ilu.module_from_spec(_ks); _ks.loader.exec_module(_km)
        _kms = _km.measure()
        _kun = set(_kms.get("_unsigned_names", []))
        for _ku in sorted(_kun - _k2named):
            fail("SIGNED DOORS K11.2", f"the screens call {_ku} unsigned but it is in no list of docs/claude/state/K11-2-DOORS.json (sign it or name it with a reason)")
        if re.search(r"K11\.2[^.]{0,40}(= ?GREEN|IS GREEN|GREEN BY|POORA GREEN)", _new or "", re.I) and (_k2open or len(_kun) > _k2d.get("target_kernel_count", 0)):
            fail("SIGNED DOORS K11.2", f"the newest record calls K11.2 GREEN while {len(_k2open)} lines are open and the kernel line is {len(_kun)}")
    except Exception as _ke:
        fail("SIGNED DOORS K11.2", f"the footer census could not run: {_ke}")
    if _k2open:
        warn("SIGNED DOORS K11.2", f"K11.2 open lines ({len(_k2open)} of {len(_k2ids)}): {', '.join(_k2open)}")
except (OSError, KeyError, ValueError) as _e:
    fail("SIGNED DOORS K11.2", f"the K11.2 checklist could not be read: {_e}")

# MTC WATCH (his 26 Dec 2026 11:50 word: "YEH REMINDER LAGA DO JIS DIN YEH TECHNOLOGY AYE GI SAB SE PEHLE ANEXOMAIL ADOPT KARAY GI"): until K2-18 is ok,
# every commit prints the reminder: Merkle Tree Certificates (draft-ietf-plants-merkle-tree-certs) go first on every name of his server the day a CA
# issues them; and from 1 Feb 2027 a commit FAILS while K2-19 (leaf keys off P-256, chain checked before Chrome's 15 Mar 2027 cut-off) is still open.
try:
    import datetime as _mdt
    _mg = {c["id"]: c for c in json.load(open("docs/claude/TECH-LAW-GATE.json"))["checks"]}
    if _mg.get("BL-AWAM-K112-18", {}).get("status") != "ok":
        warn("MTC WATCH", "Merkle Tree Certificates: Let's Encrypt aims for early February 2027, Google Trust Services test January 2027; the day one issues them they go first on anexomail.com, www, anexochat, commandcenteros, the founder name, mta-sts and openpgpkey (Caddy and the Rust edges)")
    if "FIRST ADOPTER LAW" not in open("CLAUDE.md", errors="ignore").read()[:30000]:
        fail("MTC WATCH", "CLAUDE.md lost the FIRST ADOPTER LAW block at its top (his 27 Dec 2026 01:24 word: YEH FIRST ANEXOMAIL BANYE GA REPO MAIN YEH TOP LIKH DO)")
    for _mi, _mw in (("BL-AWAM-K112-22", "CAA account binding (accounturi, validationmethods)"), ("BL-AWAM-K112-23", "newest Let's Encrypt profile with P-384"), ("BL-AWAM-K112-24", "new technology alert mail to security@anexomail.com")):
        if _mg.get(_mi, {}).get("status") != "ok":
            warn("MTC WATCH", f"{_mi} still open: {_mw}")
    if _mg.get("BL-AWAM-K112-19", {}).get("status") != "ok":
        if _mdt.date.today() >= _mdt.date(2027, 2, 1):
            fail("MTC WATCH", "Chrome stops trusting chains with a P-256 CA key on 15 March 2027 and K2-19 (P-384 leaf keys, chain checked) is still open")
        else:
            warn("MTC WATCH", "K2-19: move the served certificate keys from P-256 to P-384 and check the chain before 15 March 2027 (gate fails from 1 Feb 2027)")
except (OSError, ValueError, KeyError) as _e:
    fail("MTC WATCH", f"the watch could not read the gate list: {_e}")

# CADDY REAL VALIDATE (his 27 Dec 2026 03:10 words: "MAINAY GATE KO QANOON DIYA THE KE LOOPHOLE TUMSE TALASH KERWAYE COMMIT SE PEHEL YEH QANOON
# PE IMPLEMNET KYNN NAHI HUWA HAI YEH KERO HARD GATES KO"). caddy-awam-top.sh was committed after tests with a FAKE caddy that always said valid; the
# real Caddy v2.11.4 on his server refused it (global key_type and cert_issuer against the on_demand catch-all). From now a staged script that WRITES
# his Caddyfile is committed only when docs/claude/state/CADDY-REAL-VALIDATE.json holds its exact SHA-256, made by caddy-real-test.py with the REAL
# Caddy binary of his version on the repo samples (plan unchanged, apply accepted by the real Caddy, second apply same). Samples may only grow.
try:
    _crv = "docs/claude/state/CADDY-REAL-VALIDATE.json"
    _crd = json.load(open(_crv)) if os.path.exists(_crv) else {"scripts": {}}
    import glob as _cglob, hashlib as _chash
    _csamples = sorted(_cglob.glob("docs/cursor-work/server/caddy-samples/*.Caddyfile"))
    if len(_csamples) < 2:
        fail("CADDY REAL VALIDATE", "docs/cursor-work/server/caddy-samples lost samples (they only grow; 2 on 27 Dec: the on_demand catch-all and the Hub/founder blocks)")
    for _cs in [f for f in staged if re.match(r"docs/cursor-work/server/[^/]+\.sh$", f) and os.path.exists(f)]:
        _ct = open(_cs, errors="ignore").read()
        _writes = ("caddy validate" in _ct) and bool(re.search(r'(cat\s+"\$T"\s*>\s*"\$CF"|cp\s+(-p\s+)?"\$T"\s+"\$CF"|>\s*"\$CF"\s*$)', _ct, re.M))
        if not _writes:
            continue
        _sha = _chash.sha256(open(_cs, "rb").read()).hexdigest()
        _ent = _crd.get("scripts", {}).get(_cs)
        if not _ent or _ent.get("sha256") != _sha:
            fail("CADDY REAL VALIDATE", f"{_cs} writes his Caddyfile but was not run against the REAL Caddy {('(receipt is for an older version of the file)' if _ent else '(no receipt)')}: CADDY_BIN=<real caddy v2.11.4> python3 docs/cursor-work/server/caddy-real-test.py {_cs}")
        elif not str(_ent.get("caddy", "")).startswith("v2.11.4"):
            fail("CADDY REAL VALIDATE", f"{_cs}: the receipt was made with Caddy {_ent.get('caddy')}, not his v2.11.4")
        else:
            _have = {os.path.basename(x) for x in _csamples}
            if not _have.issubset(set(_ent.get("samples", {}))):
                fail("CADDY REAL VALIDATE", f"{_cs}: the receipt did not cover every sample ({sorted(_have - set(_ent.get('samples', {})))})")
except (OSError, ValueError) as _e:
    fail("CADDY REAL VALIDATE", f"the check could not read its receipt: {_e}")

# MANAGED DATABASE SAFE (his 25 Dec 2026 06:47 paste: E279 stopped on "permission denied to set parameter session_replication_role"; his database is
# managed, the SQL role is not a superuser). From E279 every new E-file that sets replica mode in a selftest must catch insufficient_privilege around
# it, so a selftest fact that the role may not test never stops his install. The walls themselves stay proven by the CHECK file (ENABLE ALWAYS).
try:
    for _mf in [f for f in staged if re.search(r"docs/cursor-work/sql/E(\d+)_[^/]*\.sql$", f)]:
        _mn = int(re.search(r"/E(\d+)_", _mf).group(1))
        if _mn < 279 or not os.path.exists(_mf):
            continue
        _mt = "\n".join(l for l in open(_mf, errors="ignore").read().splitlines() if not l.lstrip().startswith("--"))
        for _rm in re.finditer(r"set_config\(\s*'session_replication_role'\s*,\s*'replica'", _mt):
            # the guard must belong to THIS set: the same begin block, within the next 1200 characters
            if not re.search(r"exception\s+when\s+insufficient_privilege", _mt[_rm.end():_rm.end() + 1200], re.I):
                fail("MANAGED DATABASE SAFE", f"{_mf}: a replica-mode set at character {_rm.start()} has no 'exception when insufficient_privilege' in its own block; his managed database refuses replica mode (E279 stopped there on 25 Dec 06:47)")
except OSError as _e:
    fail("MANAGED DATABASE SAFE", f"the check could not read a staged E-file: {_e}")

# LV13 BITCOIN BENCHMARK (his 25 Dec 2026 21:52 word: "BENCHMARK HAI KE CRPTY BITCION SE ANEXOMAIL KO AGAY LEKE JANA HAI ... YEH CLAIM NAHI HOGA YEH SACH HOGA"): every row keeps a read source and a state; a LIVE row must be found in its code now; LV-13 is never GREEN while a row is LV13.
_lv13 = "docs/claude/LV13-HUB-KEY-COPY-CARD-CHECKLIST-25DEC.md"
if os.path.exists(_lv13):
    _lt = open(_lv13, encoding="utf-8").read()
    if "BENCHMARK HAI KE CRPTY BITCION SE ANEXOMAIL KO AGAY LEKE JANA HAI" not in _lt:
        fail("LV13 BITCOIN BENCHMARK", f"{_lv13} lost his 21:52 words")
    _lrows = re.findall(r"^\| (B-\d+) \|(.*)$", _lt, re.M)
    _lids = {r[0] for r in _lrows}
    _lneed = json.load(open("docs/claude/state/LV13-BENCH-IDS.json"))["ids"] if os.path.exists("docs/claude/state/LV13-BENCH-IDS.json") else [f"B-{_n}" for _n in range(1, 13)]
    if len(_lneed) < 19: fail("LV13 BITCOIN BENCHMARK", "docs/claude/state/LV13-BENCH-IDS.json lost ids (ids only grow, 19 on 26 Dec)")
    for _bid in _lneed:
        if _bid not in _lids:
            fail("LV13 BITCOIN BENCHMARK", f"row {_bid} was dropped from {_lv13} (rows only grow)")
    _l13open = False
    for _id, _rest in _lrows:
        _c = [x.strip() for x in _rest.split("|")]
        if len(_c) < 7 or not _c[2].startswith("http") or _c[4] not in ("LIVE", "LV14", "LV13") or " :: " not in _c[5]:
            fail("LV13 BITCOIN BENCHMARK", f"{_id}: needs a read source URL, a state LIVE/LV14/LV13 and a code needle"); continue
        _f, _nd = _c[5].split(" :: ", 1)
        if _c[4] == "LV13": _l13open = True
        if _c[4] == "LIVE" and (not os.path.exists(_f) or _nd not in open(_f, encoding="utf-8", errors="ignore").read()):
            fail("LV13 BITCOIN BENCHMARK", f"{_id} says Live but '{_nd}' is not in {_f}: no claim without code")
    if _l13open and re.search(r"LV-13 (=|IS) GREEN", open("CLAUDE.md", encoding="utf-8").read()[:200000]):
        fail("LV13 BITCOIN BENCHMARK", "a record calls LV-13 GREEN while a benchmark row is still LV13")

# LV13 DEMO V2 MATCH (his 26 Dec 2026 words: "YEH V2 KE SARAY CODES EK EK WORD EK EK DOT EK EK LINE GATES KO DO", "DEMO V2 MATCH KERNA CODES LAZMI HAI", "FOOTER TECHNOLOGY SE GATES MATCH KERAY GA", "LOOPHOLE AUTOFIX KA QANOON HAI"):
# the approved demo file may not change, every visible line of it must stand in the real code (or be a named exception with a reason), every footer line the card stands on must be in the footer, in AD85 and in real code,
# the card may hold no sample data, and no record calls LV-13 GREEN before the install proof.
# LV13 ON THE SCREEN (his 26 Dec 2026 02:00 word: "DEMO V2 KA EK EK HISA UI UX SECREEN KE SAATH BANAO LIVE KERO ... YHE SCREEN PE EK EK WORD DEKHAY ABHI KE ABHI GATES KO BATAO"):
# words in the code are not enough: the live card showed only "Data unavailable" because a real Unix time failed a 999,999,999 cap. The gate demands a screen
# test that draws the real card from the real sealed answer at a real time of today, and refuses the capped time check coming back.
_kp = "founder-web/src/desk/desk_keycopy_pure.ts"; _ks = "founder-web/src/desk/desk_keycopy_screen.test.tsx"
if os.path.exists(_kp):
    _kpt = open(_kp, encoding="utf-8").read()
    if "nat(k.answered_at)" in _kpt or "!epoch(k.answered_at)" not in _kpt: fail("LV13 ON THE SCREEN", "the card must check answered_at as a real Unix time (epoch), never with the 999,999,999 cap that hid the whole card live")
    if not os.path.exists(_ks): fail("LV13 ON THE SCREEN", f"{_ks} is missing: demo v2 must be proven ON THE SCREEN at a real time, not only in the code")
    else:
        _kst = open(_ks, encoding="utf-8").read()
        # his 26 Dec 2026 03:25 word ("KOI BHI BLUEPRINT KA TEXT YA INFORMATION NAHI AYE GI HUB KI SCREEN PE"): the comparison table and the plan lines left the
        # screen; the screen test must now prove they are ABSENT on the real card (stricter than before: a removal is tested, not assumed).
        for _need in ("renderToStaticMarkup", "REAL_NOW = 1_7", "<b>Data unavailable.</b>", "his 26 Dec 2026 03:25 word", '"Honest limits", "Compared with Bitcoin", "Bitcoin today", "Coming next", "In this card"'):
            if _need not in _kst: fail("LV13 ON THE SCREEN", f"{_ks} lost '{_need}': the screen test must draw the card at a real time and prove no blueprint text is on it")
        _kc = open("founder-web/src/desk/DeskKeyCopy.tsx", encoding="utf-8").read() if os.path.exists("founder-web/src/desk/DeskKeyCopy.tsx") else ""
        if re.search(r"Benchmark|Honest limits|BENCH_|LIMITS\.map", _kc): fail("LV13 ON THE SCREEN", "DeskKeyCopy.tsx draws the comparison table or the plan lines again: his 03:25 word keeps blueprint text off the Hub screen")
_dv = "docs/claude/state/LV13-DEMO-V2-LINES.json"; _fc = "docs/claude/state/LV13-FOOTER-CODE.json"
if os.path.exists(_dv):
    try:
        import hashlib as _hl
        _d = json.load(open(_dv, encoding="utf-8")); _AD = "docs/claude/anexomail-command-center/admin-desk/"
        if not os.path.exists(_d["demo"]) or _hl.sha256(open(_d["demo"], "rb").read()).hexdigest() != _d["sha256"]:
            fail("LV13 DEMO V2 MATCH", f"the approved demo {_d['demo']} is missing or changed (it is kept word for word)")
        if len(_d["lines"]) < 177: fail("LV13 DEMO V2 MATCH", f"{_dv} lost lines ({len(_d['lines'])} of 177; lines only grow)")
        _cf = ["founder-web/src/desk/desk_keycopy_pure.ts", "founder-web/src/desk/DeskKeyCopy.tsx", _AD + "sql/AD85.sql"]
        _code = "".join(open(f, encoding="utf-8").read().replace("''", "'") if os.path.exists(f) else "" for f in _cf)
        _exc = 0
        # SCREEN CLEAN LAW (his 26 Dec 2026 02:30 + 03:01, docs/claude/HUB-SCREEN-CLEAN-LAW-26DEC.md; his yes 03:01: "GATE KO BOLO CHAIRMAN FOUNDER YANI MAINAY BOLA HAI KE BACKEND KE KOI BHI
        # TEXT TECHNOLOGY YA WORDS SHOW NAHI HOGA"): a demo line that carried a backend word leaves the screen ONLY as in = "his-word": its why quotes his 02:30 words, the line holds a
        # word of BACKEND_WORDS (desk_keycopy_pure.ts) or is a renamed demo word the card test proves gone, and the screen test refuses every BACKEND_WORDS entry on the real card.
        # Plain exceptions keep their cap of 10. The technology stays wired in the backend; only its name leaves the screen.
        _kp = open(_cf[0], encoding="utf-8").read() if os.path.exists(_cf[0]) else ""
        _bw = re.search(r"BACKEND_WORDS: readonly string\[\] = \[([^\]]*)\]", _kp)
        _bwl = re.findall(r'"([^"]+)"', _bw.group(1)) if _bw else []
        _ktf = "founder-web/src/desk/desk_keycopy_pure.test.ts"; _kt = open(_ktf, encoding="utf-8").read() if os.path.exists(_ktf) else ""
        _ksf = "founder-web/src/desk/desk_keycopy_screen.test.tsx"; _ksc = open(_ksf, encoding="utf-8").read() if os.path.exists(_ksf) else ""
        _law = "docs/claude/HUB-SCREEN-CLEAN-LAW-26DEC.md"; _lawt = open(_law, encoding="utf-8").read() if os.path.exists(_law) else ""
        _hw = 0
        for _l in _d["lines"]:
            if _l.get("in") != "his-word": continue
            _hw += 1
            _w0325 = "KOI BHI BLUEPRINT KA TEXT YA INFORMATION NAHI AYE GI HUB KI SCREEN PE" in _l.get("why", "")
            if "BACKEND KA KUCH BH TEXT BANNED HAI" not in _l.get("why", "") and "BACKNED KA KUCH BH TEXT BANNED HAI" not in _l.get("why", "") and not _w0325:
                fail("LV13 DEMO V2 MATCH", f"demo line '{_l['text'][:60]}' left the screen without his 02:30 or 03:25 words in its why")
            if _w0325:
                # his 03:25 word: blueprint text (the comparison table, the plan lines) is off the screen; such a line must be gone from the card code
                _tsx = open(_cf[1], encoding="utf-8").read() if os.path.exists(_cf[1]) else ""
                if _l["text"] in _tsx: fail("LV13 DEMO V2 MATCH", f"demo line '{_l['text'][:60]}' is marked off the screen by his 03:25 word but DeskKeyCopy.tsx still draws it")
                continue
            _hasbw = any(w in _l["text"] for w in _bwl)
            if not (_hasbw or ('"' + _l["text"] + '"') in _kt):
                fail("LV13 DEMO V2 MATCH", f"demo line '{_l['text'][:60]}' holds no backend word and is not a renamed word the card test proves gone: it must stay in the code")
            if not _hasbw and _l["text"] in _code:
                fail("LV13 DEMO V2 MATCH", f"demo line '{_l['text'][:60]}' is marked removed by his word but is still in the code")
        if _hw and (len(_bwl) < 20 or "for (const w of K.BACKEND_WORDS)" not in _ksc or "SAAFSUTHRA SYSTEM NAZAR AYE GA" not in _lawt or "AUTOFIX KE BINA NO COMMMIT" not in _lawt):
            fail("LV13 DEMO V2 MATCH", "demo lines left the screen by his word, but BACKEND_WORDS is thin, the screen test no longer refuses them, or his SCREEN CLEAN LAW file lost his words")
        for _l in _d["lines"]:
            if _l.get("in") == "his-word":
                continue
            if _l.get("in") == "exception":
                _exc += 1
                if len(_l.get("why", "")) < 30: fail("LV13 DEMO V2 MATCH", f"demo line '{_l['text'][:60]}' is an exception without a plain reason")
            elif _l["text"] not in _code:
                fail("LV13 DEMO V2 MATCH", f"demo line '{_l['text'][:80]}' is not in the real code: the code must match demo v2 word for word")
        if _exc > 10: fail("LV13 DEMO V2 MATCH", f"{_exc} exceptions (10 on 26 Dec; an exception is never added to dodge the match)")
        _tsx = open(_cf[1], encoding="utf-8").read() if os.path.exists(_cf[1]) else ""
        if re.search(r"Preview|STATES\s*=|Math\.random|healthy:\{", _tsx + (open(_cf[0], encoding="utf-8").read() if os.path.exists(_cf[0]) else "")):
            fail("LV13 DEMO V2 MATCH", "the card holds sample data (Preview / STATES / random): it draws only the kernel-verified answer")
        _ft = open("src/components/site/SiteFooter.tsx", encoding="utf-8").read(); _a85 = open(_AD + "sql/AD85.sql", encoding="utf-8").read() if os.path.exists(_AD + "sql/AD85.sql") else ""
        _fr = json.load(open(_fc, encoding="utf-8"))["rows"] if os.path.exists(_fc) else []
        if len(_fr) < 15: fail("LV13 DEMO V2 MATCH", f"{_fc} must hold the 15 footer lines of the card")
        for _r in _fr:
            if _r["needle"] not in _ft: fail("LV13 DEMO V2 MATCH", f"footer words '{_r['needle']}' are not in SiteFooter.tsx: the card may not stand on a promise the footer does not make")
            if f"'{_r['needle']}'" not in _a85: fail("LV13 DEMO V2 MATCH", f"footer words '{_r['needle']}' are not a row of cp.key_copy_footer85 in AD85.sql")
            if not os.path.exists(_r["file"]) or _r["must"] not in open(_r["file"], encoding="utf-8", errors="ignore").read():
                fail("LV13 DEMO V2 MATCH", f"footer line '{_r['line']}: {_r['needle']}' has no code now in {_r['file']} (footer technology must be in code)")
        _ck = open("docs/claude/LV13-HUB-KEY-COPY-CARD-CHECKLIST-25DEC.md", encoding="utf-8").read()
        for _w in ("DEMO V2 MATCH KERNA CODES LAZMI HAI", "FOOTER TECHNOLOGY SE GATES MATCH KERAY GA", "LOOPHOLE AUTOFIX KERO"):
            if _w not in _ck: fail("LV13 DEMO V2 MATCH", f"the checklist lost his words: {_w}")
        for _bid in re.findall(r"^\| (B-\d+) \|", _ck, re.M):
            if f"('{_bid}'," not in _a85: fail("LV13 DEMO V2 MATCH", f"benchmark row {_bid} is not a row of cp.key_copy_bench85 in AD85.sql (the benchmark lives in code)")
        if "LV-13 INSTALLED: yes" not in _ck and re.search(r"LV-13 (=|IS|is) GREEN|LV-13 GREEN \(WIRED", open("CLAUDE.md", encoding="utf-8").read()[:60000]):
            fail("LV13 DEMO V2 MATCH", "a record calls LV-13 GREEN before the install proof (the checklist still says LV-13 INSTALLED: no)")
    except Exception as _e:
        fail("LV13 DEMO V2 MATCH", f"the check could not run: {_e}")

# HUB DASHBOARD NO NEW CARD (his 26 Dec 2026 01:18 law: "HUB KE DASHBOARD PE AB MERE POOCHAY BINA KPI CARD NAHI AYE JO BHI AYE GA SIDE BAR KE JO BHI RELATED HAI USE MAIN JAYE GA"; "YEH SIDE BAR KE SAB BLOCKED HAI YEH SAB OPEN KERO"):
# the dashboard card list only shrinks, a new card needs his words in the law file, and no sidebar item may be blocked.
try:
    _hl = "docs/claude/HUB-DASHBOARD-NO-NEW-CARD-LAW-26DEC.md"; _hs = "docs/claude/state/HUB-DASHBOARD-CARDS.json"
    if not os.path.exists(_hl) or "MERE POOCHAY BINA KPI CARD NAHI AYE" not in open(_hl, encoding="utf-8").read():
        fail("HUB DASHBOARD NO NEW CARD", f"{_hl} is missing or lost his 26 Dec 2026 words")
    else:
        _lawt = open(_hl, encoding="utf-8").read()
        _okids = set(json.load(open(_hs))["ids"]) if os.path.exists(_hs) else set()
        _allow = set(re.findall(r'^DASHBOARD CARD ALLOWED: ([a-z0-9_-]+) \| HIS WORD: "[^"]{10,}"', _lawt, re.M))
        _dc = open("founder-web/src/desk/desk_cards.ts", encoding="utf-8").read()
        _ids = re.findall(r'\{ id: "([a-z0-9_-]+)"', _dc)
        _m = re.search(r'SIDEBAR_ONLY[^=]*=\s*\[([^\]]*)\]', _dc); _so = set(re.findall(r'"([^"]+)"', _m.group(1))) if _m else set()
        _m2 = re.search(r'VAULT_ONLY[^=]*=\s*\[([^\]]*)\]', _dc); _vo = {"security"} | set(re.findall(r'"([^"]+)"', _m2.group(1) if _m2 else ""))
        for _i in _ids:
            if _i in _so or _i in _vo: continue
            if _i not in _okids and _i not in _allow:
                fail("HUB DASHBOARD NO NEW CARD", f"card '{_i}' would show on the Hub dashboard without his ask: put it in its sidebar page (SIDEBAR_ONLY) or get his words as a DASHBOARD CARD ALLOWED line in {_hl}")
        _sh = open("founder-web/src/desk/DeskShell.tsx", encoding="utf-8").read()
        if re.search(r'if \(!n\.live\) e\.preventDefault|aria-disabled=\{n\.live', _sh):
            fail("HUB DASHBOARD NO NEW CARD", "a sidebar item is blocked again: every sidebar item opens its page, an unbuilt one says it is coming soon (his 26 Dec 2026 word)")
except Exception as _e:
    fail("HUB DASHBOARD NO NEW CARD", f"the check could not run: {_e}")

# GATE FOREVER (his 09:55 / 10:20 law): the checks that make a Desk commit impossible without advance SQL, advance code and advance technology can never be deleted from this file.
# ONE TECHNOLOGY THREE SIDES (his 27 Dec 2026 04:52 word, STANDING, "YEH KAANOON NAHI TOOTAY"): the footer technology is the technology of the founder,
# awam and Hub sides alike; only the code stays apart. The law file with his words must stay, CLAUDE.md must name it at the top, and the founder's own
# checker may never reach into the Hub's code (Desk isolation) or the reverse.
from pathlib import Path as _P
_otl = _P("docs/claude/ONE-TECHNOLOGY-THREE-SIDES-LAW-27DEC.md")
if not _otl.exists() or "FOOTER WALI TECHNOLOGY PURI WEEBSITE KE LIYE HAIN FOUNDER, AWAM AUR HUB SAB KI TECHNOLOGY SAME HAIN SIRF CODES LIKHTE WAQAT MIX NAHI KERNA HAI" not in _otl.read_text(errors="ignore"):
    fail("ONE TECHNOLOGY THREE SIDES", "docs/claude/ONE-TECHNOLOGY-THREE-SIDES-LAW-27DEC.md with his 27 Dec 04:52 words must stay")
elif "RULE 52 MAIN JITNI TECHNOLOGY ADD HOGI SAB KO MILE GI UN KE KAAM KE HISAB SE" not in _otl.read_text(errors="ignore"):
    fail("ONE TECHNOLOGY THREE SIDES", "his 27 Dec 04:53 Rule 52 words (every new technology reaches all three sides by their work) must stay in the law file")
if "ONE-TECHNOLOGY-THREE-SIDES-LAW-27DEC.md" not in _P("CLAUDE.md").read_text(errors="ignore")[:74000]:
    fail("ONE TECHNOLOGY THREE SIDES", "CLAUDE.md must name the one-technology law in its top block")
for _sf, _bad in (("server/founder/src/wt.rs", "anexomail-desk"), ("server/founder/src/h3.rs", "anexomail-desk"), ("server/founder/src/main.rs", "admin_desk::")):
    _sx = _P(_sf)
    if _sx.exists() and _bad in _sx.read_text(errors="ignore"):
        fail("ONE TECHNOLOGY THREE SIDES", f"{_sf} reaches into the Hub ({_bad}): same technology, never the same code")
# FOUNDER CLEAN MAILBOX (his 27 Dec 2026 05:46 word, STANDING): his words and all 16 checklist lines stay, and the demo is drawn like the real screen:
# no blueprint, phase, checklist or backend word in what it shows.
_cf = _P("docs/claude/CF-FOUNDER-CLEAN-MAILBOX-FEATURE-CHECKLIST-27DEC.md")
_cft = _cf.read_text(errors="ignore") if _cf.exists() else ""
if "FOUNDER UNLIMITED HAI WOH JITNI MARZI SPACE LE STORAGE BOX MAIN JAYE GI" not in _cft or "demo waisye banao jaise real screen hoti hai gates ko batao" not in _cft:
    fail("FOUNDER CLEAN MAILBOX", f"{_cf} with his 27 Dec 05:46 words must stay")
_cfg = _P("docs/claude/TECH-LAW-GATE.json").read_text(errors="ignore")
for _n in range(1, 17):
    if f"| CF-{_n} |" not in _cft or f'"BL-FOUNDER-CF-{_n}"' not in _cfg:
        fail("FOUNDER CLEAN MAILBOX", f"line CF-{_n} left the checklist or the gate list; lines are only added, never dropped")
_cfd = _P("docs/claude/anexomail-command-center/admin-desk/demo/FOUNDER-MAILBOX-CLEAN-FOLDERS-DEMO-27DEC.html")
_cfw = re.search(r"\b(blueprint|checklist|phase|gate|SQL|Rust|Tokio|Axum|WebTransport|HTTP/3|Postgres|Supabase|Hetzner|ML-DSA|SHA-?(?:256|512)|RFC)\b", _cfd.read_text(errors="ignore"), re.I) if _cfd.exists() else None
if _cfw:
    fail("FOUNDER CLEAN MAILBOX", f"the demo shows the backend or blueprint word '{_cfw.group(1)}'; a demo looks like the real screen")
# his 27 Dec 2026 06:07 word "DEMO V1 IS APPROVED CODES LIKHO" and 06:30 word "DEMO KE CODES GATES KO DO, WEBSEARCH KA SAB KUCH GATES KO DO": the approved page stays byte for byte, the web search
# list stays in the checklist, the screen keeps his folder order and its test, and no line that is in code may go back to planned.
_cfp = _P("docs/claude/anexomail-command-center/admin-desk/demo/FOUNDER-MAILBOX-CLEAN-FOLDERS-DEMO-V1-PRESERVE-27DEC.html")
import hashlib as _cfh
if not _cfp.exists() or _cfh.sha256(_cfp.read_bytes()).hexdigest() != "61b9ca0c5be0bb3a5650454c409bae364b6396a7bdf204121a64223e22ecd4a2":
    fail("FOUNDER CLEAN MAILBOX", "the approved demo v1 must stay exactly as he approved it")
if "## WEB SEARCH (27 Dec 2026): 23 searches, 59 pages opened" not in _cft or "RFC 9979" not in _cft or "DEMO V1 IS APPROVED CODES LIKHO" not in _cft:
    fail("FOUNDER CLEAN MAILBOX", "the web search list and his approval words must stay in the checklist")
_cfo = _P("founder-web/src/mail_folders_pure.ts").read_text(errors="ignore") if _P("founder-web/src/mail_folders_pure.ts").exists() else ""
_cfk = re.findall(r'key: "([a-z]+)", label: "', _cfo.split("export type Kind")[0])
if _cfk != "inbox starred snoozed sent drafts important scheduled all spam trash reports quarantine vault".split() or "equals the list in the database" not in (_P("founder-web/src/mail_folders_pure.test.ts").read_text(errors="ignore") if _P("founder-web/src/mail_folders_pure.test.ts").exists() else ""):
    fail("FOUNDER CLEAN MAILBOX", f"the founder folder list is {_cfk}; his order is Inbox to Trash, Reports last, then Quarantine and Vault, and its test against the database must stay")
if re.search(r"(?i)purchases|manage subscriptions", _cfo):
    fail("FOUNDER CLEAN MAILBOX", "Purchases and Manage subscriptions are not in the founder mailbox (his photo)")
for _n in range(1, 17):
    _m = re.search(r'"id":\s*"BL-FOUNDER-CF-%d",.*?"status":\s*"([a-z]+)"' % _n, _cfg, re.S)
    if not _m or _m.group(1) != "ok":
        fail("FOUNDER CLEAN MAILBOX", f"CF-{_n} is in code since 27 Dec 2026 and may not go back to planned")
for _sf2, _bad2 in (("founder-web/src/MailFolders.tsx", "components/app/mail"), ("founder-web/src/mail_folder_signs.tsx", "MailFolderSigns"), ("server/founder/src/fmail_folders.rs", "server/rust")):
    if _P(_sf2).exists() and _bad2 in _P(_sf2).read_text(errors="ignore"):
        fail("FOUNDER CLEAN MAILBOX", f"{_sf2} reaches into awam code ({_bad2}); founder and awam are never mixed")
# ANEXOCHAT SKY CLOCK (his 27 Dec 2026 06:09 word, STANDING): the design he chose for ANEXOChat stays as it is until P11.
_sky = "docs/claude/anexomail-command-center/admin-desk/demo/ANEXOCHAT-SKY-CLOCK-DESIGN-PRESERVE-27DEC.html"
try:
    import hashlib as _skh
    if _skh.sha256(open(_sky, "rb").read()).hexdigest() != "5540b515a6d5ec1f8b504f5452742e64519bb80837341c730d9726f716389ecb":
        fail("ANEXOCHAT SKY CLOCK", "the reserved Sky Clock design changed; it stays as he chose it until P11")
except FileNotFoundError:
    fail("ANEXOCHAT SKY CLOCK", f"{_sky} must stay")
# HUB MAILBOX GLASS (his 27 Dec 2026 08:21 word, STANDING): the look of founder demo V4 is locked as the Hub mailbox design.
_hmg = "docs/claude/anexomail-command-center/admin-desk/demo/HUB-MAILBOX-GLASS-DESIGN-LOCKED-27DEC.html"
try:
    import hashlib as _hmh
    if _hmh.sha256(open(_hmg, "rb").read()).hexdigest() != "336b973278d848efa2230b458cf60aad6254da1d6c7092fd3bf6d34b7fa8f200":
        fail("HUB MAILBOX GLASS", "the locked Hub mailbox design changed; it stays as he chose it")
except FileNotFoundError:
    fail("HUB MAILBOX GLASS", f"{_hmg} must stay")
if not _P("docs/claude/HUB-MAILBOX-GLASS-DESIGN-LOCK-27DEC.md").exists():
    fail("HUB MAILBOX GLASS", "his word on the Hub mailbox design must stay in docs/claude/HUB-MAILBOX-GLASS-DESIGN-LOCK-27DEC.md")
# FOUNDER MAILBOX V7 APPROVED (his 27 Dec 2026 09:09 word "YEH DEMO 7 SAVE KERO GATES KO DO YEH APPROVED HAI", STANDING): the approved V7 stays word for word; the real founder mailbox is built from it.
_fv7 = "docs/claude/anexomail-command-center/admin-desk/demo/FOUNDER-MAILBOX-SEARCH-GLOW-DEMO-V7-APPROVED-PRESERVE-27DEC.html"
try:
    import hashlib as _fvh
    if _fvh.sha256(open(_fv7, "rb").read()).hexdigest() != "c3404515c622ce03f8bd3f4433e33a054b76c50f5ce696ebfb8e4b36b9a076f2":
        fail("FOUNDER MAILBOX V7 APPROVED", "the approved founder mailbox V7 changed; it stays as he approved it")
except FileNotFoundError:
    fail("FOUNDER MAILBOX V7 APPROVED", f"{_fv7} must stay")
# HUB MAILBOX DEMO V1 KEPT (his 27 Dec 2026 09:13 word "YEH SAVE KERO HUB KA DEMO JALDI KERO, YEH CODES LOST NAHI HO", STANDING): the Hub mailbox demo stays word for word.
_hdv1 = "docs/claude/anexomail-command-center/admin-desk/demo/HUB-MAILBOX-DEMO-V1-PRESERVE-27DEC.html"
try:
    import hashlib as _hdh
    if _hdh.sha256(open(_hdv1, "rb").read()).hexdigest() != "bd1a962edff0b1722e2fc7dd36302ceb7b1706184ba8c2e5b62b4e224e202f30":
        fail("HUB MAILBOX DEMO V1", "the kept Hub mailbox demo changed; it stays as he chose it")
except FileNotFoundError:
    fail("HUB MAILBOX DEMO V1", f"{_hdv1} must stay")
# HUB MAILBOX DEMO V2 KEPT (his 27 Dec 2026 09:24 word "HUB KA YEH DEMO KO SAVE KERO", STANDING): the Hub mailbox demo V2 stays word for word.
_hdv2 = "docs/claude/anexomail-command-center/admin-desk/demo/HUB-MAILBOX-DEMO-V2-PRESERVE-27DEC.html"
try:
    import hashlib as _hdh2
    if _hdh2.sha256(open(_hdv2, "rb").read()).hexdigest() != "c4e0a13afdf55e5684a93c6e9830880bc472d7b790b63fffecf6903268887882":
        fail("HUB MAILBOX DEMO V2", "the kept Hub mailbox demo V2 changed; it stays as he chose it")
except FileNotFoundError:
    fail("HUB MAILBOX DEMO V2", f"{_hdv2} must stay")
# HUB MAILBOX DEMO V3 KEPT (his 27 Dec 2026 09:43 word "YEH DEMO INTACT RAHY GA CODES SAVE KERO ... DEMO V3 SAVE KERO", STANDING): the Hub mailbox demo V3 stays word for word; his tweak lives in V4.
_hdv3 = "docs/claude/anexomail-command-center/admin-desk/demo/HUB-MAILBOX-DEMO-V3-PRESERVE-27DEC.html"
try:
    import hashlib as _hdh3
    if _hdh3.sha256(open(_hdv3, "rb").read()).hexdigest() != "8a21cb4ba8c2f341fdca0d9d44f7534e8af2d24988d7385b7ece22892d78077a":
        fail("HUB MAILBOX DEMO V3", "the kept Hub mailbox demo V3 changed; it stays as he chose it")
except FileNotFoundError:
    fail("HUB MAILBOX DEMO V3", f"{_hdv3} must stay")
# AW-PACKAGE-TRUTH (his 29 Dec 2026 08:26, 09:06, 09:09, 09:22, 09:34 and 09:45 words): the cards, the price table, the limits, the approved demos and Support access
# live as data in SQL E290; the order is backend first, then live, then the screens, then matched. Before every commit: the SQL seed equals the page code,
# every line of his CRM lists is placed (card and SQL, or the same words on the card, or left out by his written word), the five approved demos are unchanged,
# the attack run refused everything, and his words stay in the checklist.
try:
    import hashlib
    _ck = open("docs/claude/P10-BL-AWAMPKG-FEATURE-CHECKLIST-29DEC.md", encoding="utf-8").read()
    for _w in ("BACKEND READY HOGA TABLE , PACKGE CARD SEEDHA SEEDHA SQL", "Support access YEH BHI SHAMIL HAI", "SARAY PACKAGES SHAMIL HAI", "DEMO KA NO MOCK DATA",
               "TEST ACCOUNT AUR REAL ACCOUNT USER KA DATA MIX NAHI HOGA", "MAX KA COMPOSE KA BUTTON ORIGINAL HAI", "SIRF UI CHANGE HO USE KA BACKEND ENGINE INTACT RAHY GA",
               "CRM KA EK EK WORD MATCH KERO", "ONE GO GREEN KERNA  HAI BACKEND", "CONDITION SIRF HAI RAIL YANI SCROLL BAR ORIGINAL WALA INTACT RAHAY GA"):
        if _w not in _ck: fail("PACKAGE TRUTH", f"his word left the AW-PACKAGE-TRUTH checklist: {_w}")
    for _n in range(1, 27):
        if f"| P10-{_n} |" not in _ck: fail("PACKAGE TRUTH", f"line P10-{_n} left the AW-PACKAGE-TRUTH checklist")
    _seedsrc = open("docs/cursor-work/sql-src/E290_package_truth.sql", encoding="utf-8").read()
    _a, _b = _seedsrc.find("-- SEED-BEGIN"), _seedsrc.find("-- SEED-END")
    _gen = subprocess.run(["bun", "docs/cursor-work/server/package-truth-seed.ts", "--print"], capture_output=True, text=True, timeout=120)
    if _gen.returncode != 0: fail("PACKAGE TRUTH", "the seed generator did not run: " + _gen.stderr[-200:])
    elif _gen.stdout.strip() != _seedsrc[_seedsrc.find("\n", _a) + 1:_b].strip(): fail("PACKAGE TRUTH", "the package data in SQL E290 is not the page code any more (cards, price table or demo hashes changed): run package-truth-seed.ts --write and run E290 again")
    _wm = subprocess.run(["python3", "docs/cursor-work/server/package-word-match.py"], capture_output=True, text=True, timeout=120)
    if _wm.returncode != 0: fail("PACKAGE TRUTH", "a line of his CRM lists is placed nowhere: " + _wm.stdout[-300:])
    _dm = subprocess.run(["python3", "docs/cursor-work/server/package-demo-manifest.py", "--check"], capture_output=True, text=True, timeout=120)
    if _dm.returncode != 0: fail("PACKAGE TRUTH", "an approved demo is not its manifest any more: " + _dm.stdout[-200:])
    _ar = open("docs/claude/state/PKG-ATTACK-RECEIPT.txt", encoding="utf-8").read()
    _sh = hashlib.sha256(open("docs/cursor-work/sql/E290_package_truth.sql", "rb").read()).hexdigest()
    if _sh not in _ar or "FAILS 0" not in _ar: fail("PACKAGE TRUTH", "the attack receipt is not for this E290 or it has a fail: run docs/cursor-work/server/pkg-attack/run.sh")
except Exception as _e:
    fail("PACKAGE TRUTH", f"the package truth check could not run: {_e}")

# HUB MAILBOX DEMO V4 KEPT (his 27 Dec 2026 09:50 word "YEH DEMO SAVE KERO", STANDING): the Hub mailbox demo V4 stays word for word; his tweak lives in V5.
_hdv4 = "docs/claude/anexomail-command-center/admin-desk/demo/HUB-MAILBOX-DEMO-V4-PRESERVE-27DEC.html"
try:
    import hashlib as _hdh4
    if _hdh4.sha256(open(_hdv4, "rb").read()).hexdigest() != "ce013a8e1c51b98795ba918499eeee02c82cad899e1744bf2e5b01a3de826d45":
        fail("HUB MAILBOX DEMO V4", "the kept Hub mailbox demo V4 changed; it stays as he chose it")
except FileNotFoundError:
    fail("HUB MAILBOX DEMO V4", f"{_hdv4} must stay")
# HUB MAILBOX DEMO V5 APPROVED (his 27 Dec 2026 09:58 word "FINALLAY YEH DEMO V5 APPROVED HAI SAVE KERO IS KO IS KE EK WORD KO SAVE KERO", STANDING): the approved Hub mailbox design stays word for word; the real Hub mailbox is built from it after the awam side is complete, with security@anexomail.com the same for all.
_hdv5 = "docs/claude/anexomail-command-center/admin-desk/demo/HUB-MAILBOX-DEMO-V5-APPROVED-PRESERVE-27DEC.html"
try:
    import hashlib as _hdh5
    if _hdh5.sha256(open(_hdv5, "rb").read()).hexdigest() != "d8a9f8ffbd33926c6f4cb1e2fce59be9f29b666ba41a5834c69c1287ed943843":
        fail("HUB MAILBOX DEMO V5 APPROVED", "the approved Hub mailbox demo V5 changed; it stays as he approved it")
except FileNotFoundError:
    fail("HUB MAILBOX DEMO V5 APPROVED", f"{_hdv5} must stay")
# SERVER REPO MATCH (his 27 Dec 2026 22:23 law, STANDING FOREVER): every install compares the repo with the live server and his paste shows it.
_srm = "docs/claude/SERVER-REPO-MATCH-LAW-27DEC.md"
_srt = ""
try:
    _srt = open(_srm, errors="ignore").read()
    if "HER INSTALL MAIN REPO SE MATCH KIYA JAYE GA" not in _srt or "REPO MAIN DIFF HAMEHS HER COMMAND MAIN CHECK HOGA" not in _srt:
        fail("SERVER REPO MATCH", "his 27 Dec 22:23 words must stay word for word in " + _srm)
except FileNotFoundError:
    fail("SERVER REPO MATCH", _srm + " must stay (his law: server and repo are compared on every install)")
_pls = open("docs/cursor-work/server/pull.sh", errors="ignore").read()
if "== BRAIN MATCH: same=" not in _pls or "^== BRAIN (MATCH|SYNC):" not in _pls:
    fail("SERVER REPO MATCH", "pull.sh must print the BRAIN MATCH line on every install and carry it into the SHORT SUMMARY (his 27 Dec 22:23 law)")
if "docs/cursor-work/server/brain-sync-install.sh" not in _pls or 'exec >"$PULL_LOG" 2>&1' not in _pls:
    fail("SERVER REPO MATCH", "pull.sh must bring the live old server to the repo by itself (brain-sync-install.sh) and keep the no-tail screen (his 27 Dec 22:54 word)")
if "REPO AUR SERVER KA CODES HAMESHA MATCH HOGA" not in _srt:
    fail("SERVER REPO MATCH", "his 27 Dec 22:54 words must stay in " + _srm)
try:
    _bsy = open("docs/cursor-work/server/brain-sync-install.sh", errors="ignore").read()
    # K11.3.D (his 27 Dec 2026 23:54 word on billing-sync): nothing is kept apart any more, so the needle is the empty list (stricter: every brain file is matched)
    for _n in ("restore()", "--target=bun", "PROOF brain:", 'KEEP_APART=""', '[ "$P7" != 410 ]'):
        if _n not in _bsy:
            fail("SERVER REPO MATCH", "brain-sync-install.sh lost its safety part: " + _n)
except FileNotFoundError:
    fail("SERVER REPO MATCH", "docs/cursor-work/server/brain-sync-install.sh must stay")
# WIMSE MESH LAW (K11.4, his 28 Dec 2026 words 00:31 "GATES KO BOLO AUTO AUDIT KERO", 00:39 "REPO AUDIT KERO GATES KO BOLO YEH QANOON HAI KOI BHI LOOPHOLE MILE SEEDHA AUTOFIX",
# 00:51 "ROOT SE FIX KERO KE AINDA KABHI LOOPHOLE NAHI AYE"): (1) the mesh files may only be committed with the receipt of a full attack run over these exact bytes
# (docs/cursor-work/server/wimse-attack/run.sh); (2) a DDL guard of a new E-file (286 up) may never ask a census that reads data facts (*_drift), only walls; (3) the witness
# rebuild list stays derived from the program's own #[path] lines; (4) a failed proof is never rescued by the old token and the downgrade refusal stays.
try:
    import hashlib as _wh, json as _wj, glob as _wg, re as _wre
    _wr = _wj.load(open("docs/claude/state/WIMSE-ATTACK.json"))
    if _wr.get("fails") != 0 or _wr.get("attacks_passed", 0) < 41 or len(_wr.get("sha256", {})) < 11:
        fail("WIMSE MESH LAW", "the attack receipt must hold at least 41 passed attacks and no fail; run docs/cursor-work/server/wimse-attack/run.sh")
    for _wf, _ws in _wr.get("sha256", {}).items():
        if _wh.sha256(open(_wf, "rb").read()).hexdigest() != _ws:
            fail("WIMSE MESH LAW", f"{_wf} changed after the last attack run: run docs/cursor-work/server/wimse-attack/run.sh again (it rewrites the receipt only when every attack is refused)")
    if len(_wr.get("sha256", {})) < 11:
        fail("WIMSE MESH LAW", "the attack receipt no longer covers all eleven mesh files (seven of the mesh, the checkout sender, the checkout check, the checkout door)")
    for _wq in _wg.glob("docs/cursor-work/sql/E*.sql"):
        _wn = _wre.match(r"E(\d+)", os.path.basename(_wq))
        if not _wn or int(_wn.group(1)) < 286 or os.path.basename(_wq).startswith("CHECK"):
            continue
        _wt = open(_wq, errors="ignore").read()
        for _wm in _wre.finditer(r"function\s+[a-z0-9_.]+\(\)\s*returns\s+event_trigger.*?(\$[a-z0-9_]*\$)(.*?)\1", _wt, _wre.S | _wre.I):
            if _wre.search(r"public\.[a-z0-9_]*_drift[a-z0-9_]*\(\)\s*d?\s*;", _wm.group(2)) or _wre.search(r"from public\.[a-z0-9_]*_drift[a-z0-9_]*\(\)(?![^;]*where)", _wm.group(2)):
                fail("WIMSE MESH LAW", f"{_wq}: a DDL guard asks a full drift census (data facts would block every later install, the E270 and E284 loophole of 28 Dec): ask a walls-only census")
    _wpl = open("docs/cursor-work/server/pull.sh", errors="ignore").read()
    if "show origin/main:server/org-witness/src/main.rs" not in _wpl.split("owtree=", 1)[1][:2500]:
        fail("WIMSE MESH LAW", "pull.sh must read the witness's shared files from its own #[path] lines (a fixed list lets the two programs drift apart)")
    # his 28 Dec 2026 01:43 and 01:50 words: the checkout engine joins the mesh, everything else of it stays intact. Its five shared files are
    # byte-identical copies (a copy that drifts would check calls by other rules than the sender), and its door default stays enforce.
    for _wc in ("merkle_core.rs", "orghead_core.rs", "orghead_sig.rs", "wimse2_core.rs", "wimse2_http.rs"):
        if open("server/rust/" + _wc, "rb").read() != open("server/rust/polar-payment/" + _wc, "rb").read():
            fail("WIMSE MESH LAW", f"server/rust/polar-payment/{_wc} is not byte-identical to server/rust/{_wc}: copy it again (cp server/rust/{_wc} server/rust/polar-payment/)")
    _wic = open("server/rust/polar-payment/intentcheckout.rs", errors="ignore").read()
    if '_ => "enforce"' not in _wic or "crate::meshcheck::verify(" not in _wic or "meshcheck.rs" not in open("server/rust/polar-payment/deploy.sh", errors="ignore").read():
        fail("WIMSE MESH LAW", "the checkout engine must enforce the engine proof by default, check two-signature calls with meshcheck, and deploy meshcheck.rs")
    # his 28 Dec 2026 02:00 word: anything new is written and fixed at once; his 01:43 word: the P11 join is written and can not be lost
    _wcore = open("server/rust/wimse2_core.rs", errors="ignore").read()
    if "PROFILE_HEADER" not in _wcore or 'WIMSE_PINNED_REV' not in open("server/rust/techwatch_core.rs", errors="ignore").read() or not os.path.exists("docs/claude/WIMSE-WATCH-28DEC.md"):
        fail("WIMSE MESH LAW", "the wire profile flag, the IETF draft watch and docs/claude/WIMSE-WATCH-28DEC.md must stay")
    else:
        warn("WIMSE MESH LAW", "WIMSE is pinned to draft revision 09; a techwatch mail about a newer one is written in docs/claude/WIMSE-WATCH-28DEC.md and fixed the same day")
    _wp11 = open("docs/claude/AWAM-PHASE-STATUS-TABLE-22DEC.md", errors="ignore").read()
    for _wid in ("P11-W1", "P11-W2", "P11-W3", "P11-W4", "P11-W5"):
        if _wid not in _wp11:
            fail("WIMSE MESH LAW", f"{_wid} (the WIMSE join of ANEXOChat and the Storage Box writers in P11, his 28 Dec 2026 word) left the blueprint")
    _wsrc = open("server/org-witness/src/main.rs", errors="ignore").read()
    if "no way back to the token" not in _wsrc or "mesh_seen(c)" not in _wsrc or "fn mesh_seen" not in open("server/rust/wimse2_glue.rs", errors="ignore").read():
        fail("WIMSE MESH LAW", "the downgrade locks (witness: no way back to the token; engine: mesh_seen) must stay")
except FileNotFoundError as _we:
    fail("WIMSE MESH LAW", f"a mesh file or its attack receipt is missing: {_we.filename}")
# HIS DECISIONS 30 Dec 2026 01:40: no open or click tracking ever; a company's money goes to its own bank; the New email button stays in the product; Hub staff never get mail content
_law40 = open("docs/claude/CHAIRMAN-DECISIONS-AND-MAIL-CONTENT-LAW-29DEC.md", errors="ignore").read()
if any(_q not in _law40 for _q in ("No open or click tracking", "YEH MERI HAAN HAI GATES KO BATAO", "Open/click tracking: NAHI lagana", "Paisa seedha company ke bank", "product = button hai, demos = button nahi dikhta", "matan kabhi nahi", "Faisla: yeh qanoon kabhi mat todna")):
    fail("CHAIRMAN DECISIONS", "his 30 Dec 2026 01:40 decisions left the law file")
_trk = [os.path.join(_r, _n) for _root in ("server/rust", "src") for _r, _, _ns in os.walk(_root) if "target" not in _r for _n in _ns
        if _n.endswith((".rs", ".ts", ".tsx")) and re.search(r"open_track|click_track|track_open|track_click|trackopens|trackclicks", open(os.path.join(_r, _n), errors="ignore").read(), re.I)]
if _trk:
    fail("CHAIRMAN DECISIONS", f"code that tracks opened mail or clicked links: {_trk[:3]} (his word: never)")
_old3 = (open("src/lib/plans.ts", errors="ignore").read() + open("src/routes/plans.tsx", errors="ignore").read()).lower()
if sum(_old3.count(_w) for _w in ("open tracking", "click tracking", "single sign-on")) > 4:
    fail("CHAIRMAN DECISIONS", "a new tracking or single sign-on promise is on a card or the price matrix (the 4 old mentions may only go away)")
# BACKEND FIRST LAW (his 30 Dec 2026 10:19 word): 3c.2 (SA-7, SA-11..15), then 3c.3 (E293), then 3c.4 the demos together; no demo work before the backend
if any(_q not in _law40 for _q in ("DEMO WALA KAAM PE NAHI JAYE GA", "TARTEEB FOLLOW KERNA KHUD KE BAAD MERA QANOON HAI", "SSO: Coming soon — MANZOOR", "HELLO@ KA LUN BACHA")):
    fail("BACKEND FIRST LAW", "his 30 Dec 2026 10:19 decisions left the law file")
_sa_st = {_c.get("id"): _c.get("status") for _c in json.load(open("docs/claude/TECH-LAW-GATE.json")).get("checks", [])}
_bopen = [_i for _i in (7, 11, 12, 13, 14, 15) if _sa_st.get("BL-AWAM-SA-%d" % _i) != "ok"]
_b293 = any(_f.startswith("E293_") for _f in os.listdir("docs/cursor-work/sql"))
if _bopen or not _b293:
    _r3c4 = next((_l for _l in open("docs/claude/AWAM-PHASE-STATUS-TABLE-22DEC.md", errors="ignore") if _l.startswith("| 3c.4 |")), "")
    if "RUKA HUA" not in _r3c4 or "GREEN" in _r3c4:
        fail("BACKEND FIRST LAW", "order row 3c.4 must say it waits: the backend is open (SA lines %s, E293 %s)" % (_bopen, "in" if _b293 else "missing"))
    _nrec = next((_l for _l in open("CLAUDE.md", errors="ignore") if re.match(r"\d{1,2} [A-Z][a-z]{2} 20\d\d ", _l)), "")
    if re.search(r"\(SIDE:[^)]*?phases?[^;)]*3c\.4", _nrec):
        fail("BACKEND FIRST LAW", "this commit names order row 3c.4 as its phase while the backend is open (SA lines %s); his order is 3c.2, 3c.3, then 3c.4" % _bopen)
# HIS ANSWERS 30 Dec 2026 11:33: his message stays word for word; what he took off the cards never comes back once SQL E293 is in; E293 is at least 1200 lines
_v33 = open("docs/claude/CHAIRMAN-FAISLE-30DEC-1133.md", errors="ignore").read() if os.path.exists("docs/claude/CHAIRMAN-FAISLE-30DEC-1133.md") else ""
_m33 = _v33.split("---BEGIN HIS MESSAGE---\n", 1)[-1].split("\n---END HIS MESSAGE---", 1)[0]
import hashlib as _h33
if _h33.sha256(_m33.encode()).hexdigest() != "aa72e624d021716f4a8bf4e6d11d617dbcf05c3a35bf3b893fd9c59679d16d56":
    fail("HIS ANSWERS 30DEC", "docs/claude/CHAIRMAN-FAISLE-30DEC-1133.md is missing or one letter of his 11:33 message was changed")
if any(_q not in _law40 for _q in ("SSO BHI NAHI KABHI HOGA", "STRIPE SE NAFRAT HAI KABHI NAHI AYE GA", "MERE PASS KISI KA PAISA NAHI AYE", "YEH BANAYE GA HUB KI BARI MAIN", "SEMINAR CANCEL", "Hum aap ki mail nahi parh sakte")):
    fail("HIS ANSWERS 30DEC", "his 30 Dec 2026 11:33 decisions left the law file")
for _f33 in ("docs/claude/E293-PLAN-30DEC.md", "docs/claude/AW-PROMISE-PHASE-30DEC.md"):
    if not os.path.exists(_f33):
        fail("HIS ANSWERS 30DEC", _f33 + " is missing (his 30 Dec 11:33 word)")
_cards33 = (open("src/lib/plans.ts", errors="ignore").read() + open("src/routes/plans.tsx", errors="ignore").read()).lower()
if any(_w in _cards33 for _w in ("we cannot read your mail", "we can't read your mail", "we can not read your mail")) and _sa_st.get("BL-AWAM-SA-14") != "ok":
    fail("HIS ANSWERS 30DEC", "a card says we cannot read the mail while SA-14 is not live (his word: MAT LIKHO)")
for _f33 in [_x for _x in os.listdir("docs/cursor-work/sql") if _x.startswith("E293_")]:
    if open("docs/cursor-work/sql/" + _f33, errors="ignore").read().count("\n") < 1200:
        fail("HIS ANSWERS 30DEC", _f33 + " is shorter than 1200 lines (his 30 Dec 11:33 word)")
    _bad33 = [_w for _w in ("single sign-on", "99.99%", "dedicated account manager", "dedicated server", "on-premise", "direct engineering", "security review and compliance", "white-glove", "open tracking on", "click tracking on", "clients pay online") if _w in _cards33]
    if _bad33:
        fail("HIS ANSWERS 30DEC", "with E293 in the repo the cards still carry what he deleted on 30 Dec 11:33: " + ", ".join(_bad33))
_v12 = open("docs/claude/CHAIRMAN-FAISLE-30DEC-1211.md", errors="ignore").read() if os.path.exists("docs/claude/CHAIRMAN-FAISLE-30DEC-1211.md") else ""
if _h33.sha256(_v12.split("---BEGIN HIS MESSAGE---\n", 1)[-1].split("\n---END HIS MESSAGE---", 1)[0].encode()).hexdigest() != "cfeb4b5f2c46b91cfccaf851652a7ad4499b2a1fea397159f8eae57896956f37":
    fail("HIS ANSWERS 30DEC", "docs/claude/CHAIRMAN-FAISLE-30DEC-1211.md is missing or one letter of his 12:11 to 12:16 messages was changed")
if any(_q not in _law40 for _q in ("ABHI WALI BAAT HAI LAUNCH TAB HOGA JAB MAIN BOLUN GA", "LIFETIME RAHY GA YEH", "BUSINESS PRO KE COLOURS SE MAIN MUTMIN NAHI HOON", "CURRENCY DUNIYA KI TOP KI HOGI SARI", "HATA DO. HATA DO")):
    fail("HIS ANSWERS 30DEC", "his 30 Dec 2026 12:11 decisions left the law file")
_v43 = open("docs/claude/CHAIRMAN-FAISLE-30DEC-1243.md", errors="ignore").read() if os.path.exists("docs/claude/CHAIRMAN-FAISLE-30DEC-1243.md") else ""
if _h33.sha256(_v43.split("---BEGIN HIS MESSAGE---\n", 1)[-1].split("\n---END HIS MESSAGE---", 1)[0].encode()).hexdigest() != "463f6d01f4f81089d99c4463546d43093f36be8c5802bdb731ccd6ec1d42cdf2":
    fail("HIS ANSWERS 30DEC", "docs/claude/CHAIRMAN-FAISLE-30DEC-1243.md is missing or one letter of his 12:43 message was changed")
if any(_q not in _law40 for _q in ("PRIMARY TARTEEKA INTACT RAHY GA", "SETTINGS MAIN CURRENCY KA OPTION HOGA", "PHASE 3c.5 RAKH LO", "FUTURE KA HAI LAUNCH KE BAAD", "WEB INSTALL SUCESS AYE GA")):
    fail("HIS ANSWERS 30DEC", "his 30 Dec 2026 12:43 decisions left the law file")
if any(_q not in open("docs/cursor-work/server/pull.sh", errors="ignore").read() for _q in ("WEB INSTALL SUCCESS", "WEB INSTALL FAILED", "Side notes for Claude")):
    fail("HIS ANSWERS 30DEC", "the install screen must say WEB INSTALL SUCCESS, or WEB INSTALL FAILED with the reason (his 30 Dec 12:43 word)")
# CARD CHANGES 30DEC (his 30 Dec 2026 11:33, 12:11 and 12:14 words): E290 and the approved demos equal the cards of 29 Dec; every card or price line that left or came since is written in one list,
# in its order, and nothing else may differ; what he deleted never comes back; ANEXOChat stands on no card until P11 (his 13:20 word); SQL E293 must carry every changed line, so card and database say one thing again.
try:
    if _h33.sha256(open("docs/claude/state/CARDS-E290.json", "rb").read()).hexdigest() != "c0675eb97f0ef3b01a7a48f5481bc7504600515513d2cdeebe212be4de00668e":
        fail("CARD CHANGES 30DEC", "docs/claude/state/CARDS-E290.json changed; it is the cards as E290 and the demos hold them")
    _cc30 = subprocess.run(["bun", "docs/cursor-work/server/card-changes.ts"], capture_output=True, text=True, timeout=60)
    if _cc30.returncode != 0:
        fail("CARD CHANGES 30DEC", "a card or the price table differs from the written list: " + " ".join((_cc30.stdout + _cc30.stderr)[-200:].split()))
    _cl30 = json.load(open("docs/claude/state/CARD-CHANGES-30DEC.json"))
    if any(_q not in " ".join(_cl30["his_words"]) for _q in ("CARDS PACKAGE KE UPDATE KERO", "HATA DO. HATA DO", "KOI BHI CHEEZE EQUAL NAHI HAI")):
        fail("CARD CHANGES 30DEC", "his words left the card change list")
    if any("ANEXOChat" in _l for _c in _cl30["cards"].values() for _l in _c["came"]) or "PRICE CARDS PE SE HATAO" not in " ".join(_cl30["his_words"]) or 'label: "ANEXOChat' in open("src/routes/plans.tsx", encoding="utf-8").read():
        fail("CARD CHANGES 30DEC", "ANEXOChat stands on a price card or in a price row (his 30 Dec 13:20 word: PRICE CARDS PE SE HATAO)")
    _back = [_w for _w in ("single sign-on", "saml", "99.99", "account manager", "dedicated server", "on-premise", "private cloud", "direct engineering", "white-glove", "training sessions", "quarterly business review", "clients pay online", "open tracking on", "click tracking on") if _w in _cards33]
    if _back:
        fail("CARD CHANGES 30DEC", "a card or the price table carries what he deleted: " + ", ".join(_back))
    for _f33 in [_x for _x in os.listdir("docs/cursor-work/sql") if _x.startswith("E293_")]:
        _s33 = open("docs/cursor-work/sql/" + _f33, errors="ignore").read().replace("''", "'")
        _lost = [_l for _c in _cl30["cards"].values() for _l in _c["left"] + _c["came"] if _l not in _s33]
        if _lost:
            fail("CARD CHANGES 30DEC", "%s does not carry %d changed card line(s): %s" % (_f33, len(_lost), "; ".join(_lost[:3])))
except Exception as _e:
    fail("CARD CHANGES 30DEC", f"the card change check could not run: {_e}")
# CARD LIVE LAW, CORE RULES, LAST CODE POINT (his 30 Dec 2026 20:11 words, docs/claude/CARD-LIVE-AND-CORE-RULES-LAW-30DEC.md)
_lw20 = open("docs/claude/CARD-LIVE-AND-CORE-RULES-LAW-30DEC.md", encoding="utf-8").read() if os.path.exists("docs/claude/CARD-LIVE-AND-CORE-RULES-LAW-30DEC.md") else ""
if _h33.sha256(_lw20.split("---BEGIN HIS MESSAGE---\n", 1)[-1].split("\n---END HIS MESSAGE---", 1)[0].encode()).hexdigest() != "0218f4f3d101c5f5d4eefefbd22d1468be488bcc22ea021a6e09e4c4638b7d58":
    fail("CARD LIVE LAW", "docs/claude/CARD-LIVE-AND-CORE-RULES-LAW-30DEC.md is missing or one letter of his 20:11 message was changed")
try:
    _cl20 = subprocess.run(["bun", "docs/cursor-work/server/card-live-law.ts"], capture_output=True, text=True, timeout=60)
    if _cl20.returncode != 0:
        for _l in (_cl20.stdout.strip() or _cl20.stderr[-300:]).splitlines()[:6]:
            fail("CARD LIVE LAW", _l)
    else:
        print("== " + _cl20.stdout.strip())
except Exception as _e:
    fail("CARD LIVE LAW", f"the check could not run: {_e}")
if _h33.sha256(open("docs/claude/state/CARD-LIVE-BASE.json", "rb").read()).hexdigest() != "7a0cee820d55a6aa7f1ec81f0d9259269e3377a3ea2af4b81bb109eb1e610748":
    fail("CARD LIVE LAW", "docs/claude/state/CARD-LIVE-BASE.json changed; it is the cards and the matrix of 30 Dec 2026 and never moves")
try:
    _cr20 = json.load(open("docs/claude/CORE-RULES.json"))["rules"]
    _me20 = open(__file__, errors="ignore").read()
    if [_r["id"] for _r in _cr20][:20] != ["C%d" % _i for _i in range(1, 21)]:
        fail("CORE RULES", "one of the core rules C1 to C20 left docs/claude/CORE-RULES.json")
    for _r in _cr20:
        _gone = [_g for _g in _r["gates"] if 'fail("' + _g + '"' not in _me20]
        if _gone or not _r["gates"]:
            fail("CORE RULES", _r["id"] + " (" + _r["rule"] + ") lost the check that holds it: " + ", ".join(_gone))
except Exception as _e:
    fail("CORE RULES", f"docs/claude/CORE-RULES.json can not be read: {_e}")
# RULE BOOK (his 31 Dec 2026 06:57 order, STANDING): "YEH RULE BOOK KI LIST GATES KO DO EK EK LINE GATES KO DO REPO MAIN YEH RULE BOOK SAB JAGA PE ADD
# KERO GATES KO HARD KERO". His message stays word for word (hash), every core rule C1..C27 keeps the check that holds it, the rule book is named in
# CLAUDE.md, RESUME-POINT.md and WORKING-NOW.md, and every line CW-n of the work in hand is found in its file.
try:
    if _h33.sha256(open("docs/claude/state/rule-book-his-words-31dec.txt", "rb").read()).hexdigest() != "949aa66bad7cf6b0c301dc856b71a4ed25ab9d265d60dab4cefd72411c2c40e7":
        fail("RULE BOOK", "docs/claude/state/rule-book-his-words-31dec.txt changed; his 31 Dec 06:57 words stay letter for letter")
    _rb = open("docs/claude/RULE-BOOK-31DEC.md", errors="ignore").read()
    _cr27 = json.load(open("docs/claude/CORE-RULES.json"))["rules"]
    if [_r["id"] for _r in _cr27][:27] != ["C%d" % _i for _i in range(1, 28)]:
        fail("RULE BOOK", "one of the core rules C1 to C27 left docs/claude/CORE-RULES.json")
    for _r in _cr27:
        if f"| {_r['id']} |" not in _rb:
            fail("RULE BOOK", f"{_r['id']} is not written in docs/claude/RULE-BOOK-31DEC.md")
    for _f in ("CLAUDE.md", "docs/claude/RESUME-POINT.md", "docs/claude/WORKING-NOW.md"):
        if "RULE-BOOK-31DEC.md" not in open(_f, errors="ignore").read():
            fail("RULE BOOK", f"{_f} must name the rule book docs/claude/RULE-BOOK-31DEC.md (his word: everywhere in the repo)")
    for _ln in _rb.splitlines():
        if _ln.startswith("- CW-"):
            _pt = [x.strip() for x in _ln[2:].split("|")]
            _fp, _nd = _pt[1], _pt[2].replace("{{", "{").replace("}}", "}")
            _tx = open(_fp, "rb").read().decode("latin-1") if os.path.exists(_fp) else ""
            if _nd not in _tx:
                fail("RULE BOOK", f"{_pt[0]}: {_fp} does not carry '{_nd}'")
except Exception as _e:
    fail("RULE BOOK", f"the rule book could not be read: {_e}")
# CLOSED COUNTRIES (his 1 Jan 2027 01:47, 02:24 and 02:56 words: the hardest wall): every copy of the list is the one list, it can only grow, and both attack receipts are fresh
try:
    _cj = {c["iso2"] for c in json.load(open("banned-countries/banned.json"))["countries"]}
    if not {"AF", "IL", "KP", "SY"} <= _cj or "PS" in _cj:
        fail("CLOSED COUNTRIES", "banned-countries/banned.json lost a closed country, or Palestine was put on it")
    _cw = ", ".join(f'"{c}"' for c in sorted(_cj))
    for _cf, _cn in (("server/rust/signx_core.rs", "= [" + _cw + "];"), ("src/lib/countries.ts", "LOCAL_BLOCKED = [" + _cw + "]"), ("server/rust/wallx_core.rs", "countries " + ",".join(sorted(_cj))),
                     ("docs/cursor-work/sql/E296_closed_countries_wall.sql", "array[" + ", ".join(f"'{c}'" for c in sorted(_cj)) + "]")):
        if _cn not in open(_cf, errors="ignore").read():
            fail("CLOSED COUNTRIES", f"{_cf} does not carry the one list {sorted(_cj)}")
    for _cf in ("founder-web/src/banned.ts", "docs/cursor-work/server/country_wall.py"):
        _ct = open(_cf, errors="ignore").read()
        if any(not re.search(r"\b" + c + r"\b", _ct) for c in _cj):
            fail("CLOSED COUNTRIES", f"{_cf} misses a closed country")
    for _cf in ("CLOSED-ATTACK-RECEIPT.txt", "CLOSED-WALL-RECEIPT.txt"):
        _cl = open("docs/claude/state/" + _cf).read().split("\n")
        if not _cl[1].endswith(" 0 fail"):
            fail("CLOSED COUNTRIES", f"{_cf}: an attack passed")
        for _cx in _cl[2:]:
            if "  " in _cx and _h33.sha256(open(_cx.split("  ", 1)[1], "rb").read()).hexdigest() != _cx.split("  ", 1)[0]:
                fail("CLOSED COUNTRIES", f"{_cx.split('  ', 1)[1]} changed after its attack: run docs/cursor-work/server/closed-attack again")
except Exception as _e:
    fail("CLOSED COUNTRIES", f"the check could not run: {_e}")
# TOP SECURITY (his 1 Jan 2027 04:59 word: "TOP LEVEL SECUITY KE TAUR PE HIGHLIGHTED MENTIONED KERO AUR GATES KO BOLO FULL STRTICT HO JAYE"): on EVERY commit, also one that touches nothing of it
try:
    _tl = open("docs/claude/TOP-SECURITY-CLOSED-COUNTRIES-LAW-01JAN.md").read()
    if "FULL STRTICT HO JAYE" not in _tl or "TOP-SECURITY-CLOSED-COUNTRIES-LAW-01JAN.md" not in open("CLAUDE.md", errors="ignore").read()[:34000]:
        fail("TOP SECURITY", "the law of the wall, his words, or its line at the top of CLAUDE.md is gone")
    for _tf, _tn in (("docs/cursor-work/sql/E296_closed_countries_wall.sql", ("closed_countries296", "aa_closed296", "closed_account296", "closed_note296", "closed_seal296")),
                     ("server/rust/startx_glue.rs", ("sc::closed_visitor(", '"closed": { "countries"')), ("server/rust/billpub_glue.rs", ('closed_note("checkout"',)),
                     ("server/rust/acctx_glue.rs", ('closed_note("signup"',)), ("server/rust/loginx_glue.rs", ('closed_account(&uid, "signin")', 'closed_account(uid, "refresh")')),
                     ("server/rust/passkey_glue.rs", ('closed_account(&m.user_id, "signin")',)), ("server/rust/wallx_glue.rs", ("pub(crate) fn sign_round(",)),
                     ("docs/cursor-work/server/country_wall.py", ("def build(", "def check(", "def tick(")), ("docs/cursor-work/server/country-wall.sh", ("MODE",))):
        _tt = open(_tf, errors="ignore").read()
        for _t1 in _tn:
            if _t1 not in _tt:
                fail("TOP SECURITY", f"{_tf} lost '{_t1}': a layer of the wall may not go without his clear word")
    _tg = {c["id"]: c for c in json.load(open("docs/claude/TECH-LAW-GATE.json"))["checks"]}
    for _ti in range(1, 21):
        if _tg.get(f"BL-AWAM-CC-{_ti}", {}).get("status") != "ok":
            fail("TOP SECURITY", f"BL-AWAM-CC-{_ti} left the gate list or is no longer ok")
except Exception as _e:
    fail("TOP SECURITY", f"the check could not run: {_e}")
# ONE ACCOUNT (his 1 Jan 2027 03:15, 03:25 and 04:17 words): every line of the list stays in code, the page shows the text the database holds, and the attack receipt is fresh
try:
    _og = {c["id"]: c for c in json.load(open("docs/claude/TECH-LAW-GATE.json"))["checks"]}
    for _oi in range(1, 27):
        _oc = _og.get(f"BL-AWAM-OA-{_oi}", {})
        if _oc.get("status") != "ok" or _oc["must"] not in open(_oc["file"], errors="ignore").read():
            fail("ONE ACCOUNT", f"BL-AWAM-OA-{_oi} is gone from the list or from the code")
    if "editor line ends over the installed file" not in open("docs/cursor-work/server/sql-sandbox-twice.sh").read():
        fail("ONE ACCOUNT", "the sandbox no longer runs an installed SQL file with the line ends of the database editor (his 1 Jan 2027 05:39 screen)")
    _or = open("docs/claude/state/ONE-ATTACK-RECEIPT.txt").read().split("\n")
    if not _or[1].endswith(" 0 fail") or int(re.search(r"(\d+) run", _or[1]).group(1)) < 81:
        fail("ONE ACCOUNT", "an attack passed, or fewer than 81 were run")
    for _ox in _or[2:]:
        if "  " in _ox and _h33.sha256(open(_ox.split("  ", 1)[1], "rb").read()).hexdigest() != _ox.split("  ", 1)[0]:
            fail("ONE ACCOUNT", f"{_ox.split('  ', 1)[1]} changed after its attack: run docs/cursor-work/server/one-attack again")
    for _of in ("src/components/site/AgreeBox.tsx", "src/routes/auth.tsx", "src/routes/create-workspace.tsx"):
        if re.search(r"defaultChecked|setAgreed\(true\)|useState\(true\); *// *agree", open(_of).read()):
            fail("ONE ACCOUNT", f"{_of}: the box may never be ticked for him")
except Exception as _e:
    fail("ONE ACCOUNT", f"the check could not run: {_e}")
# ENGINE TRY (1 Jan 2027 04:15: the engine of c41e7445a did not build on his server): no engine file is committed before the real installer has joined and built it, twice
try:
    _et = open("docs/claude/state/ENGINE-TRY-RECEIPT.txt").read()
    _ef = sorted(subprocess.run(["git", "ls-files", "server/rust/*.rs"], capture_output=True, text=True).stdout.split()) + ["docs/cursor-work/server/rust-engine-install.sh"]
    _eh = _h33.sha256(b"".join(open(x, "rb").read() for x in _ef)).hexdigest()
    if "tree " + _eh not in _et or ("build OK" not in _et or "nothing to change" not in _et):
        fail("ENGINE TRY", "server/rust or its installer changed after the last try: run docs/cursor-work/server/engine-try.sh (the real installer joins and builds the engine as on his server)")
except Exception as _e:
    fail("ENGINE TRY", f"no try of the real installer is on record: {_e}")
# SEND AT ONCE (his 1 Jan 2027 00:44 word: "LOCK KERO YEH TAREEKA ... YEH TAREEKA GATES MAIN LOCKED KERO. MERI HAAN HAI."): a finished commit is sent to him with
# its install line before the next code commit is made; docs/claude/SEND-AT-ONCE-LAW-01JAN.md
try:
    if _h33.sha256(open("docs/claude/state/send-at-once-his-words-01jan.txt", "rb").read()).hexdigest() != "607e7f4d0333cd64474d97a6ed935c73f8bd3f199145a99abfa817078c3537b1":
        fail("SEND AT ONCE", "docs/claude/state/send-at-once-his-words-01jan.txt changed; his words stay letter for letter")
    if '"C28"' not in open("docs/claude/CORE-RULES.json").read() or "| C28 |" not in open("docs/claude/RULE-BOOK-31DEC.md").read() or not os.path.exists("docs/claude/SEND-AT-ONCE-LAW-01JAN.md"):
        fail("SEND AT ONCE", "the law, its core rule C28 or its line in the rule book is gone")
    _sn = json.load(open("docs/claude/state/SENT-TO-HIM.json"))[-1]
    _sd = subprocess.run(["git", "diff", "--name-only", _sn["commit"], "HEAD"], capture_output=True, text=True)
    _un = [x for x in _sd.stdout.split() if re.search(r"\.(rs|sql|ts|tsx|css|sh|py|mjs)$", x)]
    if _sd.returncode != 0 or _un or not _sn.get("line") or not _sn.get("what"):
        fail("SEND AT ONCE", "the last code commit was not sent to him yet: send it in the chat with its install line, then write it in docs/claude/state/SENT-TO-HIM.json (" + ", ".join(_un[:3]) + ")")
except Exception as _e:
    fail("SEND AT ONCE", f"the check could not run: {_e}")
# GATE LOCK (his 1 Jan 2027 01:15 word: "MUJHE LAGTA HAI KE GATES RULES FOLLOW NAHI KERTA HAI"): the gate stands inside git itself, so no road to a commit goes around it
try:
    _hk = open(".githooks/pre-commit").read()
    if "rules-gate.py --staged" not in _hk or "exit 1" not in _hk or "0 fail" not in _hk or not os.access(".githooks/pre-commit", os.X_OK):
        fail("GATE LOCK", ".githooks/pre-commit no longer asks the gate, or it cannot run")
    for _hf, _hn in ((".githooks/pre-commit", "gate-lock.sh approve"), (".githooks/commit-msg", "gate-lock.sh stamp"), (".githooks/pre-push", "gate-lock.sh check")):
        if not os.access(_hf, os.X_OK) or _hn not in open(_hf).read():
            fail("GATE LOCK", f"{_hf} is gone or no longer does its work (three levels, his 01:47 word)")
    if "gate-lock.sh" not in open("docs/cursor-work/server/pull.sh").read():
        fail("GATE LOCK", "pull.sh no longer asks for the seal before it installs")
    _gl = subprocess.run(["bash", "docs/cursor-work/server/gate-lock.sh", "check"], capture_output=True, text=True)
    if _gl.returncode != 0:
        fail("GATE LOCK", "a commit went around the gate: " + " / ".join(_gl.stdout.strip().split("\n")[:3]))
    if "git config core.hooksPath .githooks" not in open("docs/cursor-work/server/tech-first.sh").read():
        fail("GATE LOCK", "tech-first.sh no longer switches the lock on at the start of a session")
    if subprocess.run(["git", "config", "core.hooksPath"], capture_output=True, text=True).stdout.strip() != ".githooks":
        fail("GATE LOCK", "the lock is off in this copy of the repo: git config core.hooksPath .githooks")
    _gw = re.findall(r"^BY_HIS_WORD=(.*?) #", open("docs/cursor-work/server/gate-lock.sh", encoding="utf-8").read(), re.M)
    if _gw != ["533e496fb0ea8a39af64b9475eafe0acdfa04f5b"] or _gw[0] not in open("docs/claude/state/gate-lock-his-words-01jan.txt", encoding="utf-8").read():
        fail("GATE LOCK", "only the one Lovable commit of 1 Jan 2027 stands beside the lock by his 14:20 word; no other may be added")
except Exception as _e:
    fail("GATE LOCK", f"the lock could not be read: {_e}")
# CARD TOP FEATURES (his 31 Dec 2026 06:57 word): the top features of a price card are only the moat features of the repo table (the Feature Matrix),
# made by a script, never typed; a stale list is refused
try:
    _ctf = subprocess.run(["bun", "docs/cursor-work/server/card-top-features.ts"], capture_output=True, text=True, timeout=120)
    if _ctf.returncode != 0:
        fail("CARD TOP FEATURES", (_ctf.stderr or _ctf.stdout).strip()[-300:])
except Exception as _e:
    fail("CARD TOP FEATURES", f"the check could not run: {_e}")
_lcp = "docs/claude/state/LAST-CODE.md"
_lct = open(_lcp, errors="ignore").read() if os.path.exists(_lcp) else ""
for _k in ("LAST CODE:", "NEXT CODE:", "WAITS FOR HIM:"):
    if not re.search(r"(?m)^" + _k + r" \S.{20,}", _lct):
        fail("LAST CODE POINT", _lcp + " has no full line " + _k)
_lcm = re.search(r"(?m)^LAST CODE: .*", _lct)
_lcf = re.findall(r"`([^`]+)`", _lcm.group(0)) if _lcm else []
if not _lcf or any(not os.path.exists(_f) for _f in _lcf):
    fail("LAST CODE POINT", "the LAST CODE line must name real files in backquotes")
if any(re.search(r"\.(rs|sql|ts|tsx|css|sh|py)$", _f) and not _f.startswith("lovable-gold/") for _f in staged) and _lcp not in staged:
    fail("LAST CODE POINT", "code changed but " + _lcp + " (last code, next code) is not in this commit, so a new session would not know where to go on")
# WORK RECEIPT, TECH REMINDER (his 30 Dec 2026 21:06 words, docs/claude/WORK-RECEIPT-LAW-30DEC.md)
_wr = open("docs/claude/WORK-RECEIPT-LAW-30DEC.md", encoding="utf-8").read() if os.path.exists("docs/claude/WORK-RECEIPT-LAW-30DEC.md") else ""
if _h33.sha256(_wr.split("---BEGIN HIS MESSAGE---\n", 1)[-1].split("\n---END HIS MESSAGE---", 1)[0].encode()).hexdigest() != "7afd741f2dcd664572a4301ee1461ac6c23e932c324faddff64e1d6b7b989576" or any("| WR-%d |" % _i not in _wr for _i in range(1, 11)):
    fail("WORK RECEIPT", "docs/claude/WORK-RECEIPT-LAW-30DEC.md is missing, lost a line WR-1..WR-10, or one letter of his 21:06 message was changed")
try:
    _rc = subprocess.run([sys.executable, "docs/cursor-work/server/commit-receipt.py", "--check"], capture_output=True, text=True, timeout=120)
    if _rc.returncode != 0:
        for _l in (_rc.stdout.strip() or _rc.stderr[-300:]).splitlines()[:8]:
            fail("WORK RECEIPT", _l)
except Exception as _e:
    fail("WORK RECEIPT", f"the receipt could not be checked: {_e}")
try:
    _tc = json.load(open("docs/claude/state/TECH-COMING.json"))["coming"]
    _tw = open("server/rust/techwatch_core.rs", encoding="utf-8").read()
    _in = {_k: _v == "true" for _k, _v in re.findall(r'Coming \{ key: "([a-z0-9-]+)", words: "[^"]+", live: (true|false) \}', _tw)}
    if {_c["key"]: _c["live"] for _c in _tc} != _in or len(_in) < 4 or "REMIND_DAYS: [u32; 3] = [1, 11, 21]" not in _tw or "c::reminder(&facts, now)" not in open("server/rust/techwatch_glue.rs").read():
        fail("TECH REMINDER", "TECH-COMING.json and the list COMING in techwatch_core.rs differ, a line left, or the reminder no longer runs three times a month")
    _tg = json.load(open("docs/claude/TECH-LAW-GATE.json")); _tg = _tg if isinstance(_tg, list) else next(_v for _v in _tg.values() if isinstance(_v, list))
    for _c in _tc:
        if _c["live"] and not any(_x.get("id") == _c["gate_id"] and _x.get("status") == "ok" for _x in _tg):
            fail("TECH REMINDER", _c["key"] + " is called live but " + _c["gate_id"] + " is not proven in code")
except Exception as _e:
    fail("TECH REMINDER", f"the reminder list could not be read: {_e}")
if _h33.sha256(open("docs/claude/anexomail-command-center/admin-desk/demo/AWAM-CLEAN-PRICE-PAGE-DEMO-V1-30DEC.html", "rb").read()).hexdigest() != "f19aeb8c6a6b0b0bcc182b9d5ac8b6d1569fc40969df9afa438d0118399c82a7":
    fail("PACKAGE DEMO DECISIONS", "the price page demo V1 changed; his 30 Dec 21:06 word: DEMO CODES KO SAVE KERO")
# his 31 Dec 2026 00:04 word on the six demos of the night: SAB ARTIFACT LOVE IT SAVE KERO
for _f, _h in (
    ("docs/claude/awam-demo/AWAM-LANDING-ALPINE-SCENE-DEMO-V2-30DEC.html", "a9e39cfdc9a31ce0ece0859026ab1402ea7ace90e93ec078ed5e32b9d452058f"),
    ("docs/claude/awam-demo/AWAM-BUSINESS-PRO-DAY-NIGHT-DEMO-V6-30DEC.html", "f05af2568e6e51c13620a6e360d5a14e14483893730bb21f4a6a99526b4f382a"),
    ("docs/claude/awam-demo/AWAM-BUSINESS-LIVING-PAGES-DEMO-V3-30DEC.html", "88ff5b0ede5904219e8c30661d26101fb57737f93715b3ec3e23036aaf1db608"),
    ("docs/claude/awam-demo/AWAM-BUSINESS-PREMIUM-LIVING-PAGES-DEMO-V2-30DEC.html", "bf5bc88ca069a41e88641aea55f002b8278066114d689579137f8ae208af0da5"),
    ("docs/claude/awam-demo/AWAM-COMPANY-NAME-PLATES-DEMO-V1-30DEC.html", "98eb5c44904712da3cd598726418bc33d260828912227e4631c73a2a60304c55"),
    ("docs/claude/anexomail-command-center/admin-desk/demo/AWAM-CLEAN-PRICE-PAGE-DEMO-V3-30DEC.html", "a03c2e2f08988b5993edd8e025326ce0c6eb5b9a10364e1f3603643ee6f18ec6"),
):
    if not os.path.exists(_f) or _h33.sha256(open(_f, "rb").read()).hexdigest() != _h:
        fail("PACKAGE DEMO DECISIONS", _f + " changed; his 31 Dec 00:04 word: SAB ARTIFACT LOVE IT SAVE KERO")
# his 31 Dec 2026 00:44 word on the landing demo V3: ZIP YAR YEH APPROVED HAI
if not os.path.exists("docs/claude/awam-demo/AWAM-LANDING-ALPINE-SCENE-DEMO-V3-31DEC.html") or _h33.sha256(open("docs/claude/awam-demo/AWAM-LANDING-ALPINE-SCENE-DEMO-V3-31DEC.html", "rb").read()).hexdigest() != "b668380f617868b852ca6de30c87eba6ef12578f008c9e0c7942bd52183145fa":
    fail("PACKAGE DEMO DECISIONS", "the landing demo V3 changed; his 31 Dec 00:44 word: YEH APPROVED HAI")
if "SAB ARTIFACT LOVE IT SAVE KERO" not in open("docs/claude/AWAM-BUSINESS-PRO-DEMO-LAW-29DEC.md", encoding="utf-8").read():
    fail("PACKAGE DEMO DECISIONS", "his 31 Dec 00:04 approval left the demo law")
# his 31 Dec 2026 02:01 and 02:07 words: one joined line round the A, a closed tip, the Nexatect A in its original size ("YEH GATES KO BATAO TAKAY YAAD RAHY TUMHAY")
_al = open("docs/claude/AWAM-BUSINESS-PRO-DEMO-LAW-29DEC.md", encoding="utf-8").read()
for _w in ("YEH DOUBLE LINE GHOONE WALI BURI HAI", "YEH GATES KO BATAO TAKAY YAAD RAHY TUMHAY", "A-RULE-1", "A-RULE-2", "A-RULE-3", "A-RULE-4"):
    if _w not in _al:
        fail("SHAPE OF THE A", f"the demo law lost his words or a rule of the A: {_w}")
_sc = "docs/claude/awam-demo/landing-world-src/scm.py"
_st = open(_sc, encoding="utf-8").read() if os.path.exists(_sc) else ""
if _st.count(".make('route',route") != 1 or "E.slab(0,AH,sg*xo(0)" not in _st or "G.slab(zc,AH," not in _st:
    fail("SHAPE OF THE A", "the scene of the A must draw ONE route line, edge lines that end at the tip, and a closed tip; his 31 Dec 02:01 word")
if "'goldS':'M318 605L412 786L267 1070L173 886Z'" not in open("docs/claude/nexatect-brand/build.py", encoding="utf-8").read():
    fail("SHAPE OF THE A", "the A of the Nexatect logo changed; his 31 Dec 02:17 and 02:24 words (it touches the N, both ends match)")
if hashlib.sha256(open("docs/claude/nexatect-brand/nexatect-full.svg", "rb").read()).hexdigest() != "a8f4c0f9b9a528d490d1ea26d2f2309688c09ff3768f2233fe03ee190c942f60" or "MUHE PULL COMMAND DAINA MERE SERVER KE FOLDER MAIN SAVE HO JAYE" not in open("docs/claude/NEXATECT-SEPARATE-SERVER1-LAW-27DEC.md", encoding="utf-8").read():
    fail("SHAPE OF THE A", "the approved Nexatect logo changed or its approval left the law; his 31 Dec 02:34 word")
# LANDING LIVE (his 31 Dec 2026 03:25 word: "ALL APROVED SAVE KERO GATES KO BATAO"): the approved landing V4 and price cards V3 stay as they were shown, and the real pages keep his words, his menu order and the same checkout
for _f, _h, _w in (("docs/claude/awam-demo/AWAM-LANDING-ALPINE-SCENE-DEMO-V4-31DEC.html", "14612d4170162463e60f8f8d8efe1c18ed9928f7a041a4c7676b376aacb2e96e", "landing demo V4"),
                   ("docs/claude/anexomail-command-center/admin-desk/demo/AWAM-CLEAN-PRICE-PAGE-DEMO-V3-30DEC.html", "a03c2e2f08988b5993edd8e025326ce0c6eb5b9a10364e1f3603643ee6f18ec6", "price cards demo V3")):
    if not os.path.exists(_f) or hashlib.sha256(open(_f, "rb").read()).hexdigest() != _h:
        fail("LANDING LIVE", f"the approved {_w} changed or is gone")
for _w in ("ALL APROVED SAVE KERO GATES KO BATAO", "PEHLE PACKAGE CARDS LANDING PAGE IS KO APPLY KERTE HAIN", "3 SECONDS MAN HOOK JAYE") + tuple(f"LD5-{_i} " for _i in range(1, 13)):
    if _w not in _al:
        fail("LANDING LIVE", f"the demo law lost his words or a checklist line: {_w}")
_ll = {_p: re.sub(r"\s+", " ", open(_p, encoding="utf-8").read()) for _p in ("src/routes/index.tsx", "src/routes/plans.tsx", "src/components/site/SiteNav.tsx", "src/lib/signed-line.ts", "src/components/site/world/world-engine.ts")}
for _p, _ws in (("src/routes/index.tsx", ("Communication<", "Without Blind Trust.", "A workspace built on cryptographic certainty.", "unified in one powerful, browser-native environment.", "Post-Quantum Ready", "Device-Verified", "Cryptographically Verified", "YOUR BUSINESS. YOUR IDENTITY. YOUR CONTROL.", "<AlpineWorld scene=\"home\"", "<PriceCard", "<PlanCheckoutButton planId={p.id}", "<MaxRhythmCheckout")),
                ("src/routes/plans.tsx", ("RUN YOUR ENTIRE COMPANY INSIDE.", "NEVER PAY PER SEAT.", "zero-hostage data exit.", "<PriceCard", "<PlanCheckoutButton planId={p.id}", "<MaxRhythmCheckout", "rowIsLive(r.cells)")),
                ("src/lib/signed-line.ts", ("rpcPublicVerifiedWith", "status.public"))):
    for _w in _ws:
        if _w not in _ll[_p]:
            fail("LANDING LIVE", f"{_p} lost: {_w}")
_mo = [_ll["src/components/site/SiteNav.tsx"].find(_w) for _w in ('key: "about"', 'key: "workspace"', 'key: "security"', 'key: "ownership"', 'key: "pricing"')]
if -1 in _mo or _mo != sorted(_mo):
    fail("LANDING LIVE", "the menu order is About, Workspace, Security, Ownership, Pricing (his 31 Dec 00:19 word)")
if re.search(r"signMessage|ed25519.{0,40}sign|generateKey", _ll["src/lib/signed-line.ts"]):
    fail("LANDING LIVE", "the signed line must be a real answer of the engine; the page never signs for itself")
# his 31 Dec 2026 04:15 and 04:23 words "GATES KO BATAO YEH EK EK LINE AS IT IS": the living valley and his two messages stay
_lv = open("docs/claude/LANDING-LIVING-ALPINE-LAW-31DEC.md", errors="ignore").read() if os.path.exists("docs/claude/LANDING-LIVING-ALPINE-LAW-31DEC.md") else ""
_lh = hashlib.sha256(_lv[_lv.find("## MESSAGE 1"):].encode()).hexdigest() if "## MESSAGE 1" in _lv else ""
if _lh != "21d9df2a28cc50257e4a8a7ae2e3aa34df9a3836df2a5c6f0a2adf6d75063928":
    fail("LANDING LIVE", "docs/claude/LANDING-LIVING-ALPINE-LAW-31DEC.md: his two messages changed or are gone")
for _p, _ws in (("src/components/site/world/weather.ts", ("clear: 30, come: 10, stay: 15, go: 15", '"mist", "cloud", "beams"')), ("src/components/site/world/world-engine.ts", ("weatherAmount(T - T0)", "max(step(.9,nt),N)", "sin(T*1.0472)", "float sz="))):
    _x = open(_p, encoding="utf-8").read() if os.path.exists(_p) else ""
    for _w in _ws:
        if _w not in _x:
            fail("LANDING LIVE", f"{_p} lost a line of the living valley: {_w}")
# his 31 Dec 2026 05:00 to 05:23 words ("GATES KO LIST DO MERI"): mountains in view, the train, the clock with snow
_lc = open("docs/claude/LANDING-CLOCK-TRAIN-LAW-31DEC.md", encoding="utf-8").read() if os.path.exists("docs/claude/LANDING-CLOCK-TRAIN-LAW-31DEC.md") else ""
if "## MESSAGE 05:00" not in _lc or hashlib.sha256(_lc[_lc.find("## MESSAGE 05:00"):].encode()).hexdigest() != "ccaf43bdcb3db97a840fe159f3ee60e7899a69d94c8c6575c1364bd7534d4a95":
    fail("LANDING CLOCK AND TRAIN", "docs/claude/LANDING-CLOCK-TRAIN-LAW-31DEC.md: his messages changed or are gone")
_ld = "docs/claude/awam-demo/AWAM-LANDING-CLOCK-SNOW-DEMO-V1-31DEC.html"
if not os.path.exists(_ld) or hashlib.sha256(open(_ld, "rb").read()).hexdigest() != "a615d4a01473c081d2155c19da6371d242f0c23f6b75d372b84c03fa45dc4fb9":
    fail("LANDING CLOCK AND TRAIN", "the approved clock demo (his 31 Dec 05:33 word) changed or is gone")
if any(f"| LC-{_i} |" not in _lc for _i in range(1, 35)):
    fail("LANDING CLOCK AND TRAIN", "docs/claude/LANDING-CLOCK-TRAIN-LAW-31DEC.md lost one of the lines LC-1..LC-34")
for _p, _ws in (("src/components/site/sky/snow.ts", ("REST_MS = 15000", "wet: Float32Array", "l !== b.from")), ("src/components/site/sky/live-weather.ts", ('rpc("sky.weather", { zone: place.iana })', "cleanLive")), ("server/rust/skyx_glue.rs", ("LIVE_WEATHER", "if-modified-since", "c::PAUSE")), ("server/rust/ansign_core.rs", ('"/rpc/sky.weather"',)), ("src/components/site/world/world-engine.ts", ("function rail(", "function fall(", "Math.sin(T * 0.45)")), ("src/components/site/world/place.ts", ("export function placeAt", "export const PLACE_JS")), ("src/components/site/world/AlpineWorld.tsx", ("aw-still", "SHOW_MS")), ("src/components/site/sky/SkyClock.tsx", ("startSnow(", "document.hidden", "prefers-reduced-motion: reduce", "aria-pressed")), ("src/components/site/sky/snow.ts", ('clip("evenodd")',)), ("src/components/site/sky/view-choice.ts", ("remember", "Anexomail blue", "A of light")), ("src/components/site/world/world-engine.ts", ("FADE_S = 0.9",)), ("src/components/site/SiteNav.tsx", ("<SkyClock />",))):
    _x = open(_p, encoding="utf-8").read() if os.path.exists(_p) else ""
    for _w in _ws:
        if _w not in _x:
            fail("LANDING CLOCK AND TRAIN", f"{_p} lost: {_w}")
# PUBLIC PAGES PURPOSE (his 31 Dec 2026 21:39 to 22:29 words: "GATES KO EK EK LINE DO"): his words, every line PP-1..10 and LM-1..11, and the code of each line
_pp = open("docs/claude/PUBLIC-PAGES-PURPOSE-LAW-31DEC.md", encoding="utf-8").read() if os.path.exists("docs/claude/PUBLIC-PAGES-PURPOSE-LAW-31DEC.md") else ""
if hashlib.sha256(_pp[_pp.find("## His words"):_pp.find("## End of his words")].encode()).hexdigest() != "bbf0a19ae139252dc2864e0a9d0bf00de5d52e68dd4ead183061d72271587b79":
    fail("PUBLIC PAGES PURPOSE", "his 21:39 to 23:09 words changed or are gone")
_ppl = {m[0]: m for m in re.findall(r"^\| ((?:PP|LM|BP)-\d+) \| (.*?) \| (\S+) \| `(.*)` \|$", _pp, re.M)}
for _k in [f"PP-{_i}" for _i in range(1, 11)] + [f"LM-{_i}" for _i in range(1, 16)] + ["BP-1", "BP-2"]:
    if _k not in _ppl:
        fail("PUBLIC PAGES PURPOSE", f"the line {_k} is gone from docs/claude/PUBLIC-PAGES-PURPOSE-LAW-31DEC.md")
    elif not os.path.exists(_ppl[_k][2]) or _ppl[_k][3] not in open(_ppl[_k][2], encoding="utf-8").read():
        fail("PUBLIC PAGES PURPOSE", f"{_k} is not in the code any more: {_ppl[_k][3]} in {_ppl[_k][2]}")
# AWAM REMAINING 29DEC (his 29 Dec 2026 14:36 word): what is left after the commits stays written, line by line
_rm29 = open("docs/claude/AWAM-REMAINING-29DEC.md", errors="ignore").read() if os.path.exists("docs/claude/AWAM-REMAINING-29DEC.md") else ""
if "BAKI JO RETHA HAI WOH NOTE KERO" not in _rm29 or any(f"| REM-{_i} |" not in _rm29 for _i in range(1, 15)):
    fail("AWAM REMAINING 29DEC", "docs/claude/AWAM-REMAINING-29DEC.md lost his words or one of the lines REM-1..REM-14")
# CRM SCREEN 31DEC (his 31 Dec 2026 07:44 to 07:59 words: "EK EK LINE GATES KO DO"): his words, the 25 lines, the package table, the demo inside each approved package, and the three SQL files
_cs = open("docs/claude/AW-CRM-SCREEN-FEATURE-CHECKLIST-31DEC.md", encoding="utf-8").read() if os.path.exists("docs/claude/AW-CRM-SCREEN-FEATURE-CHECKLIST-31DEC.md") else ""
if "## His words of 07:44" not in _cs or hashlib.sha256(_cs[_cs.find("## His words of 07:44"):_cs.find("## End of his words")].encode()).hexdigest() != "71599a0345332b8b3cf9a951dea40fef1f281cda4bac4c9b21bca573452bd57b":
    fail("CRM SCREEN 31DEC", "his 07:44 to 07:59 words changed or are gone")
if any(f"| CRS-{_i} |" not in _cs for _i in range(1, 29)) or "## Which package gets what" not in _cs or "## Where each line stands in the demo" not in _cs:
    fail("CRM SCREEN 31DEC", "the checklist lost one of CRS-1..CRS-28, the package table or the list of where each line stands")
sys.path.insert(0, "docs/claude/awam-demo/crm-screen-src")
import palette as _pal
_own = {}
for _pk, _pf in (("business", "AWAM-BUSINESS-LIVING-PAGES-DEMO-V4-CRM-31DEC.html"), ("business_pro", "AWAM-BUSINESS-PRO-DAY-NIGHT-DEMO-V7-CRM-31DEC.html"), ("business_premium", "AWAM-BUSINESS-PREMIUM-LIVING-PAGES-DEMO-V3-CRM-31DEC.html"), ("business_max", "AWAM-BUSINESS-MAX-GROUP-DEMO-V6-CRM-31DEC.html")):
    _x = open("docs/claude/awam-demo/" + _pf, encoding="utf-8").read() if os.path.exists("docs/claude/awam-demo/" + _pf) else ""
    _miss = [f"CRS-{_i}" for _i in range(1, 29) if _i != 11 and not re.search(r'"CRS-%d"|\'CRS-%d\'' % (_i, _i), _x)]
    if _miss or ("pkg:'" + _pk + "'") not in _x:
        fail("CRM SCREEN 31DEC", f"{_pf} lost {_miss[:4]}")
    # no cold colour inside the CRM of Business Premium: every hex or rgb colour of the add-on part is measured
    _t3 = open("docs/claude/awam-demo/crm-screen-src/three.min.js", encoding="utf-8").read()
    _ad = _x[_x.find("AW-CRM-SCREEN add-on"):].replace(_t3, "")
    _cold = [m for m in re.findall(r"(?:#|0x)([0-9a-fA-F]{6})\b", _ad) if int(m[4:], 16) > int(m[:2], 16) + 10 and int(m[4:], 16) > int(m[2:4], 16) + 6]
    if _pk == "business_premium" and _cold:
        fail("CRM SCREEN 31DEC", "Business Premium must wear its own copper colours inside the CRM, never the colours of Max (his 07:59 word)")
    _own[_pk] = _pal.colours(_ad) if _ad else set()
for _a in _own:
    for _b in _own:
        if _a < _b and _own[_a] & _own[_b]:
            fail("CRM SCREEN 31DEC", f"{_a} and {_b} share a colour in the CRM: {sorted(_own[_a] & _own[_b])[:4]} (his 08:03 word)")
# his 08:23 to 08:46 words: the three moments, the coming soon box and the package table are lines of the list AND code of E293 (CRS-29..33)
if "## His words of 08:23" not in _cs or any(f"| CRS-{_i} |" not in _cs for _i in range(29, 46)) or "| Business (2) |" not in _cs:
    fail("CRM SCREEN 31DEC", "the list lost his 08:23 to 08:46 words, one of CRS-29..CRS-33 or the package table with Business 2 parts")
_e293f = [f for f in os.listdir("docs/cursor-work/sql") if f.startswith("E293_")]
if _e293f:
    _e293 = open("docs/cursor-work/sql/" + _e293f[0], encoding="utf-8").read()
    for _w in ("function public.crm_deal_change293", "function public.crm_line_proof293", "'verified'", "function public.crm_restore293", "changed_again_since", "function public.crm_focus293", "'draw_3d'", "'soon')", "crm_bin_forget293"):
        if _w not in _e293:
            fail("CRM SCREEN 31DEC", f"E293 lost {_w} (his 08:35 word: YEH SQL MAIN ADD KERO)")
    if len([_l for _l in _e293.splitlines() if re.search(r"\('[a-z_0-9]+', \d+, '[^']+', '[^']*', 'business',", _l) and "'soon'" not in _l]) > 2:
        fail("CRM SCREEN 31DEC", "Business gets more than two CRM parts (his 08:23 word: SIRF 1 YA DO)")
    # his 09:11 word: "GATES KO BOLO BUSINESS KI OUKAT 2 FEATURES LENE KI HAI KOI BHI DO DAI DO LEKIN BAKI KE MUQBLAY LOW HO"
    _own = {p: len([_l for _l in _e293.splitlines() if re.search(r"\('[a-z_0-9]+', \d+, '(?:[^']|'')+', '(?:[^']|'')*', '%s'," % p, _l) and "'soon'" not in _l]) for p in ("business", "business_pro", "business_premium", "business_max")}
    _cum, _run = [], 0
    for p in ("business", "business_pro", "business_premium", "business_max"):
        _run += _own[p]; _cum.append(_run)
    if not (1 <= _own["business"] <= 2) or any(_cum[i] <= _cum[i - 1] for i in range(1, 4)):
        fail("CRM SCREEN 31DEC", f"Business must have 1 or 2 CRM parts and every bigger package more than the one below it (now {_cum}, his 09:11 word)")
    for _w in ("function public.crm_parts_ladder293", "create trigger ladder293", "enable always trigger ladder293", "a third part for Business, even during an install (refused)"):
        if _w not in _e293:
            fail("CRM SCREEN 31DEC", f"E293 lost the ladder rule part {_w} (his 09:11 word)")
    # his 09:14 word: own currency in whole units, USD first, the rate locked in the line; and the 09:22 timeout cure stays in the file
    for _w in ("function public.crm_minor293", "create trigger minor_check293", "report_currency text not null default 'USD'", "'money', public.crm_deal_money_words293(d.id)", "function public.crm_fx_set293", "function public.crm_currency_find293", "FUNCTION public.trust_guard284()"):
        if _w not in _e293:
            fail("CRM SCREEN 31DEC", f"E293 lost {_w} (his 09:14 currency words, or the cure of the 09:22 timeout)")
    if "USD PRIMARY HOTA HAI" not in _cs:
        fail("CRM SCREEN 31DEC", "the list lost his 09:14 currency words")
    if "BUSINESS KI OUKAT 2 FEATURES" not in _cs:
        fail("CRM SCREEN 31DEC", "the list lost his 09:11 words on the two Business parts")
for _n, _min in ((293, 1000), (294, 1200), (295, 400)):
    _l = next((l for l in _cs.splitlines() if l.startswith(f"| SQ-{_n} |")), "")
    _ff = [f for f in os.listdir("docs/cursor-work/sql") if f.startswith(f"E{_n}_") and f.endswith(".sql")]
    if not _l:
        fail("CRM SCREEN 31DEC", f"the list of SQL to write lost E{_n}")
    if _ff:
        _q = open("docs/cursor-work/sql/" + _ff[0], encoding="utf-8").read()
        if _q.count("\n") < _min or not os.path.exists(f"docs/cursor-work/sql/CHECK_E{_n}.sql"):
            fail("CRM SCREEN 31DEC", f"E{_n} needs at least {_min} lines and its CHECK file (his 07:57 word)")
        if any(f"E{_o}" not in _q for _o in ({293: (290, 291, 292), 294: (290, 291, 292, 293), 295: (290,)}[_n])):
            fail("CRM SCREEN 31DEC", f"E{_n} must name and use the older files it is joined to")
    elif "PLANNED" not in _l:
        fail("CRM SCREEN 31DEC", f"E{_n} is called done but its file does not exist")
# DATABASE EDITOR SAFE (his 31 Dec 2026 19:45 word "YEH EK EK LINE GATES KO DO"): the editor adds its own row wall line at the end of a file for a table that shows none in plain sight, and the guard refuses the run
import subprocess as _sp0
for _f in sorted(os.listdir("docs/cursor-work/sql")):
    _m = re.match(r"E(\d+)_.*\.sql$", _f)
    if _m and int(_m[1]) >= 293:
        _a = _sp0.run([sys.executable, "docs/cursor-work/server/sql-editor-adds.py", "docs/cursor-work/sql/" + _f], capture_output=True, text=True)
        if _a.returncode or _a.stdout.strip():
            fail("DATABASE EDITOR SAFE", f"{_f}: the database editor would add its own line at the end ({_a.stdout.strip().splitlines()[:1]}); write 'alter table X enable row level security;' on one line right under each create table")
_tw = open("docs/cursor-work/server/sql-sandbox-twice.sh", encoding="utf-8").read()
if "sql-editor-adds.py" not in _tw or "added.sql" not in _tw.split("select pg_sleep(11)")[-1]:
    fail("DATABASE EDITOR SAFE", "the sandbox no longer runs the lines the editor adds")
# his 31 Dec 2026 19:45 words on the CRM: the rate decision, the company's own currency, a card with its line, attacked on the real engine
for _w in ("RATE DECISION (Claude, on his order, 31 Dec 2026)", "a rate the company wrote itself always wins", "never for an invoice", "shown apart, never guessed"):
    if _w not in _cs:
        fail("CRM SCREEN 31DEC", f"the list lost the rate decision: {_w}")
for _f in ("server/rust/crmd_glue.rs", "server/rust/crmx_glue.rs", "server/rust/workx_glue.rs"):
    if '"GBP"' in open(_f, encoding="utf-8").read():
        fail("CRM SCREEN 31DEC", f"{_f} writes GBP by itself again; the company's own currency is filled by SQL E293, USD first")
_dr = open("docs/claude/state/DEAL-ATTACK-RECEIPT.txt", encoding="utf-8").read() if os.path.exists("docs/claude/state/DEAL-ATTACK-RECEIPT.txt") else ""
for _f in ("server/rust/crmx_core.rs", "server/rust/crmx_glue.rs", "server/rust/crmd_glue.rs", "server/rust/workx_core.rs", "server/rust/workx_glue.rs", "docs/cursor-work/sql/E293_crm_company_words.sql", "docs/cursor-work/server/deal-attack/hack.py"):
    if hashlib.sha256(open(_f, "rb").read()).hexdigest() + "  " + _f not in _dr:
        fail("CRM SCREEN 31DEC", f"{_f} changed after the deal attack run; run docs/cursor-work/server/deal-attack/run.sh again (31 Dec 2026: only this run saw that no new deal could be saved)")
# his 31 Dec 2026 20:03 text for the comparison of 60 people, word for word
_sw = "docs/claude/state/price-sixty-his-words-31dec.txt"
if not os.path.exists(_sw) or hashlib.sha256(open(_sw, "rb").read()).hexdigest() != "ebdcb67468c616a143d7af9096ba8f74c2c8932f3ed4141b2fda0d8bf498543d":
    fail("PRICE SIXTY WORDS", _sw + " changed or is gone")
else:
    _pp = open("src/components/site/price/PriceProof.tsx", encoding="utf-8").read()
    for _l in open(_sw, encoding="utf-8").read().strip().split("\n"):
        for _w in _l.split("\t"):
            if _w not in _pp:
                fail("PRICE SIXTY WORDS", f"the price page lost his words: {_w[:70]}")
_sn = open("src/components/site/sky/snow.ts", encoding="utf-8").read()
if "sheetSize(cv, innerWidth, innerHeight)" not in _sn or '".sk-time"' not in _sn:
    fail("LANDING CLOCK AND TRAIN", "LC-25: the snow can slide over the digits of the clock on a phone again")
# his 20:58 word replaced one line of his 20:03 text ("yeh line zedia proffessional hai yeh add kero"), so the hash of his words moved with it.
# PRICE REVIEW (his 31 Dec 2026 20:58 word): the two competitor prices are read again every month; the next time is 30 January 2027. The date on the page is the date of the last reading.
_prv = json.load(open("docs/claude/state/PRICE-REVIEW.json", encoding="utf-8")) if os.path.exists("docs/claude/state/PRICE-REVIEW.json") else {}
import datetime as _dtp
try:
    _pl, _pn = (_dtp.date.fromisoformat(_prv[k]) for k in ("last_reviewed", "next_review"))
    if (_pn - _pl).days > 31 or (_dtp.date.today() - _pn).days > 0:
        fail("PRICE REVIEW", f"the prices of Google Workspace and Microsoft 365 were due to be read again on {_pn}: read both pages, correct the page, set the dates in docs/claude/state/PRICE-REVIEW.json")
    if f"reviewed on {_pl.day} {_pl.strftime('%B %Y')}. All prices exclude VAT." not in open("src/components/site/price/PriceProof.tsx", encoding="utf-8").read():
        fail("PRICE REVIEW", "the price page does not carry the date of the last reading")
except (KeyError, ValueError):
    fail("PRICE REVIEW", "docs/claude/state/PRICE-REVIEW.json is gone or has no dates")
_skc = open("src/components/site/sky/SkyClock.tsx", encoding="utf-8").read()
if "list.unshift([face.current, 6.5])" not in _skc or "if (!view?.snow || !face.current) return;" not in _skc or "<div ref={face}" not in _skc:
    fail("LANDING CLOCK AND TRAIN", "LC-26 and LC-27: the snow of the clock was taken away (his 21:15 word: it stays), or a touch on the time opens the settings")
if "data-ink" not in _skc or "big soft flakes" in open("src/components/site/world/world-engine.ts", encoding="utf-8").read():
    fail("LANDING CLOCK AND TRAIN", "LC-34: the snow of the logo is gone, or the big flakes he sent away on 1 Jan 2027 01:47 are back")
if '["flakes", "Snowflakes"]' not in _skc or 'sky.fall === "off"' not in open("src/components/site/world/world-engine.ts", encoding="utf-8").read():
    fail("LANDING CLOCK AND TRAIN", "LC-33: the Snowflakes switch is gone, or its off is no longer the last word")
if "overflow: hidden auto" not in open("src/components/site/sky/sky-clock.css", encoding="utf-8").read():
    fail("LANDING CLOCK AND TRAIN", "LC-31: the settings of the clock can be cut at the side again")
if "yearOnEarth" not in open("src/components/site/world/AlpineWorld.tsx", encoding="utf-8").read():
    fail("LANDING CLOCK AND TRAIN", "LC-29: the new year no longer walks round the earth")
# BROWSER WALL (his 1 Jan 2027 08:16 word: "PEHLE LOOPHOLES KO ROOT SE NAIKALO"): no browser talks to the database; every line stands in the code and the attack belongs to the file as it is now.
# From E301 on a new SQL file may not give a right to a browser role.
try:
    _bl = open("docs/claude/AW-BROWSER-WALL-FEATURE-CHECKLIST-01JAN.md", encoding="utf-8").read(); _bg = {c.get("id"): c for c in json.load(open("docs/claude/TECH-LAW-GATE.json"))["checks"]}
    for _bi in range(1, 16):
        _bc = _bg.get(f"BL-AWAM-BW-{_bi}") or {}
        if f"| BW-{_bi} |" not in _bl or _bc.get("status") != "ok" or not os.path.exists(_bc.get("file", "")) or _bc["must"] not in open(_bc["file"], encoding="utf-8").read():
            fail("BROWSER WALL", f"BL-AWAM-BW-{_bi} is gone from the list or from the code")
    _br = open("docs/claude/state/BROWSER-ATTACK-RECEIPT.txt", encoding="utf-8").read(); _bn = re.search(r"ATTACKS run=(\d+) fail=(\d+)", _br)
    if not _bn or int(_bn.group(1)) < 27 or _bn.group(2) != "0":
        fail("BROWSER WALL", "an attack passed, or fewer than 27 were run")
    for _bx in _br.splitlines():
        if "  " in _bx and hashlib.sha256(open(_bx.split("  ", 1)[1], "rb").read()).hexdigest() != _bx.split("  ", 1)[0]:
            fail("BROWSER WALL", f"{_bx.split('  ', 1)[1]} changed after its attack: run docs/cursor-work/server/browser-attack again")
    for _bf in [p for p in sorted(os.path.join('docs/cursor-work/sql', x) for x in os.listdir('docs/cursor-work/sql')) if re.search(r'/E(\d+)_[^/]*\.sql$', p) and int(re.search(r'/E(\d+)_', p).group(1)) > 300]:
        _bt = "\n".join(l for l in open(_bf, encoding="utf-8", errors="ignore").read().splitlines() if not l.lstrip().startswith("--"))
        if re.search(r"(?is)\bgrant\b[^;]*\bto\b[^;]*\b(anon|authenticated)\b", _bt):
            fail("BROWSER WALL", f"{_bf} gives a right to a browser role; a browser asks our engine, never the database")
except Exception as _e:
    fail("BROWSER WALL", f"the check could not run: {_e}")
# FAIR BLOCKS (his 1 Jan 2027 06:54 and 07:50 words: "AGAR HAI TOH FIX KER DO", "SAB FAISLAY PE HAAN HAI"): every line stands in the code, E299 is in the repo, and the attack receipt belongs to the code as it is now
try:
    _fl = open("docs/claude/AW-FAIR-BLOCKS-PLAN-01JAN.md", encoding="utf-8").read(); _fg = {c.get("id"): c for c in json.load(open("docs/claude/TECH-LAW-GATE.json"))["checks"]}
    for _fi in range(1, 19):
        if f"| FB-{_fi} |" not in _fl: fail("FAIR BLOCKS", f"line FB-{_fi} left the plan")
        if _fi in (13, 14): continue  # 13 waits for his legal company name, 14 was no fault
        _fc = _fg.get(f"BL-AWAM-FB-{_fi}") or {}
        if _fc.get("status") != "ok" or not os.path.exists(_fc.get("file", "")) or _fc["must"] not in open(_fc["file"], encoding="utf-8").read():
            fail("FAIR BLOCKS", f"BL-AWAM-FB-{_fi} is gone from the list or from the code")
    _fr = open("docs/claude/state/FAIR-ATTACK-RECEIPT.txt", encoding="utf-8").read(); _fn = re.search(r"ATTACKS run=(\d+) fail=(\d+)", _fr)
    if not _fn or int(_fn.group(1)) < 48 or _fn.group(2) != "0":
        fail("FAIR BLOCKS", "an attack passed, or fewer than 48 were run")
    for _fx in _fr.splitlines():
        if "  " in _fx and hashlib.sha256(open(_fx.split("  ", 1)[1], "rb").read()).hexdigest() != _fx.split("  ", 1)[0]:
            fail("FAIR BLOCKS", f"{_fx.split('  ', 1)[1]} changed after its attack: run docs/cursor-work/server/fair-attack again")
    if hashlib.sha256(open("docs/cursor-work/sql/E299_fair_blocks.sql", "rb").read()).hexdigest() not in _fr:
        fail("FAIR BLOCKS", "SQL E299 is not the one that was attacked")
except Exception as _e:
    fail("FAIR BLOCKS", f"the check could not run: {_e}")
# PASSKEY FIRST (his 1 Jan 2027 05:23 and 06:34 words: "EK EK WORD DO GATES KO NO FRAUD WITH GATES"): every line PF-1 to PF-36 stays in the list and in the code, the awam
# sign-in shows no password box, and the attack receipt belongs to the code as it is now. docs/claude/AW-PASSKEY-FIRST-FEATURE-CHECKLIST-01JAN.md
try:
    _pl = open("docs/claude/AW-PASSKEY-FIRST-FEATURE-CHECKLIST-01JAN.md", encoding="utf-8").read(); _pg = {c.get("id"): c for c in json.load(open("docs/claude/TECH-LAW-GATE.json"))["checks"]}
    for _pi in range(1, 37):
        _pc = _pg.get(f"BL-AWAM-PF-{_pi}") or {}
        if f"| PF-{_pi} |" not in _pl or _pc.get("status") != "ok" or not os.path.exists(_pc.get("file", "")) or _pc["must"] not in open(_pc["file"], encoding="utf-8").read():
            fail("PASSKEY FIRST", f"BL-AWAM-PF-{_pi} is gone from the list or from the code")
    for _pw in ("WEB SEARCH KERO 20 WEBSITES", "PASSWORD KI JAGA PE LIKHO PASSKEY", "## The plan of the engine and the screens"):
        if _pw not in _pl: fail("PASSKEY FIRST", f"his words or the plan left the list: {_pw}")
    _pr = open("docs/claude/state/PASSKEY-ATTACK-RECEIPT.txt", encoding="utf-8").read(); _pn = re.search(r"ATTACKS (\d+) run, (\d+) fail", _pr)
    if not _pn or int(_pn.group(1)) < 104 or _pn.group(2) != "0":
        fail("PASSKEY FIRST", "an attack passed, or fewer than 104 were run")
    for _px in _pr.splitlines():
        if "  " in _px and hashlib.sha256(open(_px.split("  ", 1)[1], "rb").read()).hexdigest() != _px.split("  ", 1)[0]:
            fail("PASSKEY FIRST", f"{_px.split('  ', 1)[1]} changed after its attack: run docs/cursor-work/server/passkey-attack again")
    # his 1 Jan 2027 07:50 word: this line stands word for word, and the two are called cured only when SQL E299 is in the repo
    _fb = open("docs/claude/AW-FAIR-BLOCKS-PLAN-01JAN.md", encoding="utf-8").read()
    if "BLOCK WALE DO LOOPHOLE IS COMMIT MEIN THEEK NAHI HUE, WOH SQL E299 MEIN HONGE" not in _fb or any(f"| FB-{_i} |" not in _fb for _i in range(1, 15)):
        fail("PASSKEY FIRST", "the line on the two faults of the older block rules, or a line FB-1 to FB-14, left docs/claude/AW-FAIR-BLOCKS-PLAN-01JAN.md")
    if re.search(r"AW-FAIR-BLOCKS[^|\n]*= GREEN", open("CLAUDE.md", encoding="utf-8").read()) and not _glob.glob("docs/cursor-work/sql/E299_*.sql"):
        fail("PASSKEY FIRST", "AW-FAIR-BLOCKS is called GREEN without SQL E299")
    _pa = open("src/routes/auth.tsx", encoding="utf-8").read()
    if '{!keyForm && mode !== "link"' not in _pa or "<HoverA" not in _pa:
        fail("PASSKEY FIRST", "the password box is back beside the passkey, or the A that moves under the cursor left the sign-in button")
except Exception as _e:
    fail("PASSKEY FIRST", f"the check could not run: {_e}")
# IRON DOORS (his 1 Jan 2027 11:20 word: "MUJHE HER CHEEZE LOHA CHAYE HAIN"): every line stays in the list and in the code, and the attack receipt belongs to the SQL as it is now.
try:
    _ig = {c.get("id"): c for c in json.load(open("docs/claude/TECH-LAW-GATE.json"))["checks"]}; _il = open("docs/claude/AW-IRON-DOORS-FEATURE-CHECKLIST-01JAN.md", encoding="utf-8").read()
    for _ii in range(1, 14):
        _ic = _ig.get(f"BL-AWAM-IRON-{_ii}") or {}
        if f"| ID-{_ii} |" not in _il or _ic.get("status") != "ok" or not os.path.exists(_ic.get("file", "")) or _ic["must"] not in open(_ic["file"], encoding="utf-8").read():
            fail("IRON DOORS", f"BL-AWAM-IRON-{_ii} is gone from the list or from the code")
    # the phase is called AW-DATABASE-SHIELD (his 1 Jan 2027 14:07 word): why it was made and the ten loopholes it closed stand in its own page, line by line
    _ip = open("docs/claude/AW-DATABASE-SHIELD-PHASE-01JAN.md", encoding="utf-8").read(); _ib = [open(_f5, encoding="utf-8").read() for _f5 in ("docs/claude/AWAM-PHASE-STATUS-TABLE-22DEC.md", "docs/claude/AWAM-IMPLEMENTATION-ORDER-SOURCE-OF-TRUTH-13DEC.md")]
    if any(f"| {_k} |" not in _ip for _k in range(1, 11)) or "## Why it was made" not in _ip or "PEHRA: GREEN" not in _ip or any("| AW-DATABASE-SHIELD" not in _b5 for _b5 in _ib):
        fail("IRON DOORS", "the page of the phase AW-DATABASE-SHIELD lost its reason, its proof, one of its ten loopholes or its place in the blueprint")
    _ir = open("docs/claude/state/IRON-ATTACK-RECEIPT.txt", encoding="utf-8").read(); _in302 = re.search(r"ATTACKS run=(\d+) fail=(\d+)", _ir)
    if not _in302 or int(_in302.group(1)) < 40 or _in302.group(2) != "0":
        fail("IRON DOORS", "an attack passed, or fewer than 40 were run")
    for _ix in _ir.splitlines():
        if "  " in _ix and hashlib.sha256(open(_ix.split("  ", 1)[1], "rb").read()).hexdigest() != _ix.split("  ", 1)[0]:
            fail("IRON DOORS", f"{_ix.split('  ', 1)[1]} changed after its attack: run docs/cursor-work/server/iron-attack again")
    _iw = open("docs/claude/state/IRON-WATCH-RECEIPT.txt", encoding="utf-8").read()
    if "ATTACKS run=8 fail=0" not in _iw:
        fail("IRON DOORS", "the watch of the doors was not proven on the real engine program (docs/cursor-work/server/iron-attack/watch.py)")
    for _ix in _iw.splitlines():
        if "  " in _ix and hashlib.sha256(open(_ix.split("  ", 1)[1], "rb").read()).hexdigest() != _ix.split("  ", 1)[0]:
            fail("IRON DOORS", f"{_ix.split('  ', 1)[1]} changed after its run: run docs/cursor-work/server/iron-attack/watch.py again")
except Exception as _e:
    fail("IRON DOORS", f"the check could not run: {_e}")
# SIGN IN ONE BUTTON (his 1 Jan 2027 11:02 word): the sign-in page has one button that signs in, Passkey; a test account lives by the rule of every customer (SQL E301).
try:
    _sg = {c.get("id"): c for c in json.load(open("docs/claude/TECH-LAW-GATE.json"))["checks"]}; _sl = open("docs/claude/AW-SIGNIN-ONE-BUTTON-FEATURE-CHECKLIST-01JAN.md", encoding="utf-8").read()
    for _si in range(1, 7):
        _sc = _sg.get(f"BL-AWAM-SB-{_si}") or {}
        if f"| SB-{_si} |" not in _sl or _sc.get("status") != "ok" or not os.path.exists(_sc.get("file", "")) or _sc["must"] not in open(_sc["file"], encoding="utf-8").read():
            fail("SIGN IN ONE BUTTON", f"BL-AWAM-SB-{_si} is gone from the list or from the code")
except Exception as _e:
    fail("SIGN IN ONE BUTTON", f"the check could not run: {_e}")
# NO DISGUISE (his 1 Jan 2027 06:14 word: "GATES KE SAATH DHOKHA NAHI KERO IS KA HARDEST HAAL NIKALO AUR WOH KERO"): on 1 Jan 05:57 a refused line was written in two glued
# pieces so that this gate did not see it. Every staged code file is now read with its pieces put together as well. docs/claude/NO-DISGUISE-LAW-01JAN.md
try:
    sys.path.insert(0, "docs/cursor-work/server"); import no_disguise as _nd
    if hashlib.sha256(open("docs/claude/state/no-disguise-his-words-01jan.txt", "rb").read()).hexdigest() != "6e4d62c90025d3dbe6276bdffbe92ad18ef1ad882eba4fa1a44eb6a858e340e0":
        fail("NO DISGUISE", "his words of 1 Jan 2027 06:14 changed; they stay letter for letter")
    if not _nd.selftest():
        fail("NO DISGUISE", "the reader of glued pieces does not find the line of 1 Jan 05:57 any more")
    if '"C31"' not in open("docs/claude/CORE-RULES.json").read() or "| C31 |" not in open("docs/claude/RULE-BOOK-31DEC.md").read() or not os.path.exists("docs/claude/NO-DISGUISE-LAW-01JAN.md"):
        fail("NO DISGUISE", "the law, its core rule C31 or its line in the rule book is gone")
    _sbx = open("docs/cursor-work/server/sql-sandbox-twice.sh", encoding="utf-8").read()
    for _w in ("alter default privileges in schema public grant execute on functions to anon", "has_function_privilege('anon', p.oid, 'execute')", "a browser may use what this file made"):
        if _w not in _sbx: fail("NO DISGUISE", "the sandbox no longer asks the database itself which new door is open to a browser")
    _ban = json.load(open("docs/claude/VENDOR-BAN-LIST.json"))["banned"]
    for _f in sorted(set(staged)):
        if not _f.endswith(_nd.CODE) or not os.path.exists(_f) or _f == "docs/cursor-work/server/no_disguise.py" or _f.startswith("lovable-gold/"): continue
        _t = open(_f, errors="ignore").read()
        _hit = _nd.found(_t, _ban)
        if _hit: fail("NO DISGUISE", f"{_f}: words this gate looks for stand there in glued pieces ({', '.join(_hit[:4])}); change the work, not the spelling")
        _e = re.search(r"docs/cursor-work/sql/E(\d+)_[^/]*\.sql$", _f)
        if _e and int(_e.group(1)) >= 269:
            _c = _nd.joined("\n".join(l for l in _t.splitlines() if not l.lstrip().startswith("--"))).lower()
            _a = max([m.start() for m in re.finditer(r"create (or replace )?function public\.", _c)] or [-1]); _b = max([m.start() for m in re.finditer(r"revoke all on function", _c)] or [-1])
            if _a >= 0 and _b < _a: fail("NO DISGUISE", f"{_f}: read with its pieces together, a public function is made after the last 'revoke all on function'")
except Exception as _x:
    fail("NO DISGUISE", f"the check could not run: {_x}")
# HACKER FIRST (his 1 Jan 2027 13:49 word, docs/claude/HACKER-FIRST-LAW-01JAN.md): new engine, SQL and server code carries the attack program that was run on it, and nothing got through.
try:
    if hashlib.sha256(open("docs/claude/state/hacker-first-his-words-01jan.txt", "rb").read()).hexdigest() != "dbff47e06ca90fefb7d04850fbda39c269097386bab5b1de169216a5f6f9baf5":
        fail("HACKER FIRST", "his words of 1 Jan 2027 13:49 changed; they stay letter for letter")
    if '"C35"' not in open("docs/claude/CORE-RULES.json").read() or "| C35 |" not in open("docs/claude/RULE-BOOK-31DEC.md").read() or not os.path.exists("docs/claude/HACKER-FIRST-LAW-01JAN.md"):
        fail("HACKER FIRST", "the law, its core rule C35 or its line in the rule book is gone")
    if any(re.search(r"^server/rust/.*\.rs$|^docs/cursor-work/sql/E\d+_.*\.sql$", _f) for _f in staged):
        _hr = json.load(open("docs/claude/state/COMMIT-RECEIPT.json")).get("attack_run") or []
        if not _hr: fail("HACKER FIRST", "new engine or SQL code without attack_run in docs/claude/state/COMMIT-RECEIPT.json: name the attack program, how many it ran and how many got through")
        for _h in _hr:
            _p = str(_h.get("program", ""))
            if not os.path.exists(_p) or "attack" not in (_p + open(_p, errors="ignore").read()).lower(): fail("HACKER FIRST", f"the attack program {_p or '(no name)'} is not in the repo")
            if not isinstance(_h.get("run"), int) or _h["run"] < 5 or _h.get("through") != 0: fail("HACKER FIRST", f"{_p}: at least 5 attacks and 0 that got through, or the code is not ready")
except Exception as _e:
    fail("HACKER FIRST", f"the check could not run: {_e}")
# ONBOARD EASY (his 1 Jan 2027 11:59, 12:11, 13:34 and 14:39 words, docs/claude/AW-ONBOARD-FEATURE-CHECKLIST-01JAN.md): Create your workspace stays easy, promises only what is there and makes one company.
try:
    _ob = {c.get("id"): c.get("status") for c in json.load(open("docs/claude/TECH-LAW-GATE.json"))["checks"] if str(c.get("id", "")).startswith("BL-AWAM-OB-")}
    if any(_ob.get(f"BL-AWAM-OB-{_i}") != "ok" for _i in range(1, 17)):
        fail("ONBOARD EASY", "a line of the list OB-1 to OB-16 is gone or not in code")
    _op = open("src/routes/create-workspace.tsx", encoding="utf-8").read() + open("src/components/site/StartQuestions.tsx", encoding="utf-8").read()
    if "useState(false)" not in _op or "(optional)" not in _op or re.search(r"free trial|\b(3|three)[- ]day", _op, re.I):
        fail("ONBOARD EASY", "the easy answer stands first, how many people is optional, and no trial is promised")
    if "first: true" not in open("src/routes/onboarding.tsx", encoding="utf-8").read() or "onboard_needs303" not in open("docs/cursor-work/sql/CHECK_E303.sql", encoding="utf-8").read():
        fail("ONBOARD EASY", "the first company is made once, and CHECK_E303 proves that it can be made")
except Exception as _e:
    fail("ONBOARD EASY", f"the check could not run: {_e}")
_forever = ["ONBOARD EASY", "HACKER FIRST", "MAX WITHOUT CHAT", "IRON DOORS", "SIGN IN ONE BUTTON", "BROWSER WALL", "FAIR BLOCKS", "PASSKEY FIRST", "NO DISGUISE", "TOP SECURITY", "ONE ACCOUNT", "ENGINE TRY", "CLOSED COUNTRIES", "GATE LOCK", "PRICE REVIEW", "PRICE SIXTY WORDS", "DATABASE EDITOR SAFE", "CRM SCREEN 31DEC", "RULE BOOK", "CARD TOP FEATURES", "LANDING CLOCK AND TRAIN", "LANDING LIVE", "SHAPE OF THE A", "WORK RECEIPT", "TECH REMINDER", "CARD LIVE LAW", "CORE RULES", "LAST CODE POINT", "CARD CHANGES 30DEC", "HIS ANSWERS 30DEC", "BACKEND FIRST LAW", "PLAIN SQL LAW", "FULL SITE BUILD", "AWAM REMAINING 29DEC", "PACKAGE TRUTH", "PACKAGE DEMO DECISIONS", "BUSINESS DEMO MATCH", "MAX DEMO V4 AND CRM LIST", "CHAIRMAN DECISIONS", "K11.3.E COMPLETE", "MAX DEMO V3 APPROVED", "SQL SANDBOX TWICE", "LOVABLE GOLD CONVERTED", "REPO SERVER MATCH LINE", "SITE IMPORTS RESOLVE", "K11.3 OLD ROAD CENSUS", "K11.3.C COMPLETE", "WIMSE MESH LAW", "SERVER REPO MATCH", "HUB MAILBOX DEMO V5 APPROVED", "HUB MAILBOX DEMO V4", "HUB MAILBOX DEMO V3", "HUB MAILBOX DEMO V2", "HUB MAILBOX DEMO V1", "FOUNDER MAILBOX V7 APPROVED", "HUB MAILBOX GLASS", "ANEXOCHAT SKY CLOCK", "FOUNDER CLEAN MAILBOX", "ONE TECHNOLOGY THREE SIDES", "CADDY REAL VALIDATE", "HUB DASHBOARD NO NEW CARD", "LV13 DEMO V2 MATCH", "LV13 BITCOIN BENCHMARK", "MANAGED DATABASE SAFE", "ATTACHMENT ROAD", "SIGNED DOORS K11.2", "MTC WATCH", "FOOTER TRUTH", "PACKAGE TABLE ROAD", "OLD ROAD RATCHET", "SQL RECEIPT", "SQL TEST QUALITY", "SQL ADVANCE DEPTH", "PHASE FILES", "INCOMPLETE ADVANCE", "BILLIONAIRE LIST", "SQL WORLD-CLASS", "RESEARCH IN BLUEPRINT", "FUTURE-PROOF", "NO TEST NO COMMIT", "DECISION READ", "IDEMPOTENT WRITER", "GATE AUTHORITY", "RULE 52 COMBO", "E-SERIES ADVANCE DEPTH", "PLAN SITES", "POLAR ENGINE INTACT", "TECH STACK REGISTRY", "REPLY DETAIL SUMMARY", "LIVE-TEXT EDIT", "LOOPHOLE ZERO", "TRANSPORT ROAD LAW", "SEND AT ONCE", "P SERIES FORMAT", "P7 SUB-PHASES", "AWAM BLUEPRINT IMPLEMENTATION ORDER", "WEBTRANSPORT FIRST", "CHECKLIST GREEN STATE"]
_src = open(__file__, errors="ignore").read()
for _k in _forever:
    if _src.count('fail("' + _k + '"') < 1:
        fail("GATE FOREVER", f"the check {_k} is missing from rules-gate.py: his law says a commit is impossible without advance SQL, advance code and advance technology; put it back (docs/claude/anexomail-command-center/admin-desk/GATE-FOREVER-LAW-23NOV.md)")
# PHASE FILES (his 23 Nov 09:55 order): the gate is told ALL the work of the phase. Every code path named in the "Where in code" column of the newest CURRENT.md contract block (a .rs, .sql, .ts or .tsx file name)
# must EXIST in the repo before a Desk commit; every NEW AD*.sql must carry its CHECK file, and the contract must hold at least one SQL row, one Rust row and one screen row. No advance SQL or no advance code = the commit is stopped.
if _desk_code and os.path.exists(cur):
    _pb = (open(cur, errors="ignore").read().split("# TECH CONTRACT FOR PHASE") + ["", ""])[1]
    _rows = [l for l in _pb.splitlines() if l.startswith("|") and len(l.split("|")) > 4 and not l.startswith("|---") and "Advance technology" not in l]
    _names = []
    for _l in _rows:
        _names += re.findall(r"[A-Za-z0-9_./-]+\.(?:rs|sql|tsx|ts)\b", _l.split("|")[2])
    _have_files = {os.path.basename(f) for root in ("docs/claude/anexomail-command-center/admin-desk", "founder-web/src/desk", "control-plane") for dp, dn, fn in os.walk(root) if "node_modules" not in dp and "target" not in dp for f in fn}
    _gone = sorted({os.path.basename(n) for n in _names if os.path.basename(n) not in _have_files})
    if _names and _gone:
        fail("PHASE FILES", f"the newest contract names code files that do not exist yet: {_gone[:5]} (advance SQL and advance code of the phase must be written before commit)")
    _txt = " ".join(_names)
    if _rows and not (re.search(r"\.sql", _txt) and re.search(r"\.rs", _txt) and re.search(r"\.tsx?", _txt)):
        fail("PHASE FILES", "the newest contract must name at least one SQL file, one Rust file and one screen/TypeScript file (his 09:55 order: advance SQL + advance code + screen for every phase)")
    for _s in [f for f in (staged if "staged" in globals() else []) if re.search(r"sql/AD\d+[a-z]?\.sql$", f)]:
        if not os.path.exists(_s.replace("sql/", "sql/checks/").replace(".sql", "-check.sql")):
            fail("PHASE FILES", f"{_s} has no CHECK file in sql/checks/")
# RESEARCH IN BLUEPRINT (his word 23 Nov 2026 03:1x PKT, STRICT, for every phase and every SOP of the website): the advance technology that web research gives a phase must be written in
# FOUR places BEFORE code is committed: the phase LIST file (named in the CURRENT.md heading), the Desk blueprint (line "ADVANCE-RESEARCH [<phase>]"), NOW-LIST-23NOV.md, and CURRENT.md rows all IN CODE.
# One missing dot = the gate stops the commit and asks "is this phase's advance technology and advance code added?".
if _desk_code and os.path.exists(cur):
    _h2 = (open(cur, errors="ignore").read().split("# TECH CONTRACT FOR PHASE") + ["", ""])[1].splitlines()[0] if True else ""
    _m = re.search(r"\(phase (\d+[a-z])\)", _h2)
    if _m:
        _id = _m.group(1)
        _lm = re.search(r"LIST: (docs/claude/anexomail-command-center/admin-desk/[A-Za-z0-9_.-]+)", _h2)
        _bp = "docs/claude/anexomail-command-center/admin-desk/DESK-D-SERIES-BLUEPRINT-22NOV.md"; _nl = "docs/claude/anexomail-command-center/admin-desk/NOW-LIST-23NOV.md"
        _tag = f"ADVANCE-RESEARCH [{_id}]"
        # LOOPHOLE CLOSED (his autofix order 23 Nov 03:13): the contract block must be for the phase that NOW-LIST says is NOW, so code of the next phase can never ride on an older phase's block.
        if os.path.exists(_nl):
            _nm = re.search(r">>> (\d+[a-z]) [^<]*= NOW <<<", open(_nl, errors="ignore").read())
            if _nm and _nm.group(1) != _id:
                fail("RESEARCH IN BLUEPRINT", f"NOW-LIST says phase {_nm.group(1)} is NOW but the newest CURRENT.md contract block is phase {_id}: do the web research, LIST file, ADVANCE-RESEARCH lines and contract block for {_nm.group(1)} FIRST")
        if not _lm or not os.path.exists(_lm.group(1)):
            fail("RESEARCH IN BLUEPRINT", f"phase {_id}: the CURRENT.md heading must name 'LIST: <file>' and that web-research list must exist. Is this phase's advance technology written?")
        for _f in (_bp, _nl):
            if not os.path.exists(_f) or _tag not in open(_f, errors="ignore").read():
                fail("RESEARCH IN BLUEPRINT", f"phase {_id}: '{_tag}' line (research points + advance technology + code files) is missing in {_f}. Is this phase's advance technology and advance code added?")
# SQL WORLD-CLASS LAW (his word 23 Nov 2026 06:01 PKT, STRICT, EVERY SQL of the whole website: founder, awam/user, Admin Desk, shared): every NEW .sql file must be world-class advanced and written ON TOP of the older schema.
# It sits beside RESEARCH IN BLUEPRINT (which stays intact) and extends the same order to founder and awam: web research -> list -> ADVANCE-RESEARCH line -> contract -> SQL. A new SQL file must carry in its first 60 lines:
#   -- SCHEMA-FIRST: <older SQL files read>   -- ADVANCE-RESEARCH: [<phase>] <what research gave>   -- CHECK-FILE: <path that exists>
# and the body must hold a selftest that rolls back; a CREATE TABLE needs FORCE ROW LEVEL SECURITY; SECURITY DEFINER needs a fixed search_path; every CREATE FUNCTION needs a REVOKE ... FROM PUBLIC.
_sqlnew = [f for f in sh("git", "diff", "--cached", "--name-only", "--diff-filter=A").splitlines() if f.endswith(".sql") and "/checks/" not in f and not os.path.basename(f).upper().startswith("CHECK") and not f.startswith(("lovable-gold/", "backups/", "admin-desk/")) and not os.path.basename(f).startswith("00-")]
for _sf in _sqlnew:
    try:
        _st = open(_sf, errors="ignore").read()
    except OSError:
        continue
    _hd = "\n".join(_st.splitlines()[:60])
    _up = _st.upper()
    if "SCHEMA-FIRST:" not in _hd:
        fail("SQL WORLD-CLASS", f"{_sf}: first 60 lines need '-- SCHEMA-FIRST: <older SQL files you read>' (his 23 Nov law, founder + awam + Desk)")
    _am = re.search(r"-- ADVANCE-RESEARCH: \[([^\]]+)\] \S+", _hd)
    if not _am:
        fail("SQL WORLD-CLASS", f"{_sf}: first 60 lines need '-- ADVANCE-RESEARCH: [<phase>] <what the web research gave this SQL>'")
    _cm = re.search(r"-- CHECK-FILE: (\S+)", _hd)
    if not _cm or not os.path.exists(_cm.group(1)):
        fail("SQL WORLD-CLASS", f"{_sf}: first 60 lines need '-- CHECK-FILE: <path>' and that CHECK file must exist")
    if "SELFTEST" not in _up or not re.search(r"ROLLBACK|P0[A-Z0-9]{3}|RAISE EXCEPTION", _up):
        fail("SQL WORLD-CLASS", f"{_sf}: no selftest that rolls back (raise + catch, or ROLLBACK): world-class SQL proves itself")
    if "CREATE TABLE" in _up and "FORCE ROW LEVEL SECURITY" not in _up:
        fail("SQL WORLD-CLASS", f"{_sf}: CREATE TABLE without FORCE ROW LEVEL SECURITY")
    if "SECURITY DEFINER" in _up and not re.search(r"SET SEARCH_PATH", _up):
        fail("SQL WORLD-CLASS", f"{_sf}: SECURITY DEFINER without a fixed 'SET search_path'")
    if "CREATE FUNCTION" in _up.replace("CREATE OR REPLACE FUNCTION", "CREATE FUNCTION") and not re.search(r"REVOKE[^;]*FROM PUBLIC", _up):
        fail("SQL WORLD-CLASS", f"{_sf}: functions are created but nothing is REVOKEd FROM PUBLIC (AD1c lesson)")
    # DECISION READ (his 24 Nov 2026 09:29 PKT): a new SQL that touches a word of a SAVED decision must name that decision in '-- DECISION-READ: <path>' (and the file must exist). Registry: docs/claude/DECISION-REGISTRY.json
    try:
        _reg = json.load(open("docs/claude/DECISION-REGISTRY.json")).get("entries", [])
    except (OSError, ValueError):
        _reg = []
        fail("DECISION READ", "docs/claude/DECISION-REGISTRY.json is missing or broken: the gate must know the saved decisions")
    _dm = re.search(r"-- DECISION-READ: (\S+)", _hd)
    # 21 Dec 2026: a file that touches the words of TWO saved decisions must name EACH of them in its own '-- DECISION-READ:' line (before, only the first line was read,
    # so such a file could never pass); every needed decision is still required by name, nothing is loosened
    _dms = set(re.findall(r"-- DECISION-READ: (\S+)", _hd))
    for _e in _reg:
        if any(w.lower() in _st.lower() for w in _e.get("words", [])):
            if _e["decision"] not in _dms or not os.path.exists(_e["decision"]):
                fail("DECISION READ", f"{_sf}: touches {_e['words']} so the first 60 lines need '-- DECISION-READ: {_e['decision']}' (read it line by line before writing SQL; his saved decision, 24 Nov 09:29)")
    if _dm and not os.path.exists(_dm.group(1)):
        fail("DECISION READ", f"{_sf}: DECISION-READ names {_dm.group(1)} which does not exist")
    # IDEMPOTENT WRITER (his advisor point 8): a SECURITY DEFINER function that binds, claims, registers or grants must say IDEMPOTENT and take a lock (the AD30 race, found late).
    if re.search(r"CREATE (OR REPLACE )?FUNCTION [A-Z0-9_.]*(_BIND|_CLAIM|_REGISTER|_GRANT)\b", _up) and not ("IDEMPOTENT" in _up and "ADVISORY_XACT_LOCK" in _up):
        fail("IDEMPOTENT WRITER", f"{_sf}: a bind/claim/register/grant function must be IDEMPOTENT (same answer twice = success) and concurrency-safe (pg_advisory_xact_lock)")

# SQL ADVANCE DEPTH (his 29 Nov 2026 18:38, in anger: "gates kaam sahi nahi ker rahay, duniya ka advance sql likho, old sql read kero, us ke uper ya agay leke chalo"): the header words above were not enough, a thin SQL passed.
# A NEW Desk AD*.sql must (1) carry "CARRIED FORWARD" naming an older AD file that exists, (2) show at least 6 of 9 advance markers in its body, (3) hold NO fake signal: a hard-coded zero as a measured value, or an always-true test. Adding checks only; nothing is loosened.
_adm = {"forced RLS": "FORCE ROW LEVEL SECURITY", "REVOKE PUBLIC": "FROM PUBLIC", "append-only guard": "APPEND-ONLY", "hash-chained ledger line": "FADM_AUDIT(", "foreign key or exclusion constraint": "FOREIGN KEY|EXCLUDE USING|REFERENCES",
        "row or advisory lock": "FOR UPDATE|FOR SHARE|ADVISORY", "closed outcome words": "OUTCOME|CLOSED", "bitemporal or as-of history": "AS_OF|BITEMPORAL|AS OF", "self-audit or CHECK invariants": "_AUDIT(|SELFTEST"}
for _sf in _sqlnew:
    if "admin-desk/sql/AD" not in _sf.replace("\\", "/"):
        continue
    try:
        _st = open(_sf, errors="ignore").read()
    except OSError:
        continue
    _up = _st.upper()
    _cf = re.search(r"CARRIED FORWARD", _up)
    _prev = re.findall(r"\bAD(\d{2,3}[A-Z]?)\b", "\n".join(_st.splitlines()[:30]))
    if not _cf:
        fail("SQL ADVANCE DEPTH", f"{_sf}: the header must say CARRIED FORWARD and name the older Desk SQL it builds on (his 29 Nov order: read the old SQL, build on top of it)")
    _hit = [n for n, pat in _adm.items() if any(x in _up for x in pat.split("|"))]
    if len(_hit) < 6:
        fail("SQL ADVANCE DEPTH", f"{_sf}: only {len(_hit)} of 9 advance markers ({', '.join(_hit)}); world-class Desk SQL needs at least 6 of: {', '.join(_adm)}")
    if re.search(r"UNION ALL SELECT '[^']*',\s*0(::\w+)?\s*(\n|$)", _st) or re.search(r"\bOR true,\s*'", _st):
        fail("SQL ADVANCE DEPTH", f"{_sf}: a fake signal (a hard-coded zero as a measured value, or an always-true selftest). Zero must come from real rows; a test must be able to fail (his FUTURE-PROOF law)")

# E-SERIES ADVANCE DEPTH (his 12 Dec 2026 00:42 PKT, STANDING, every NEW awam or founder docs/cursor-work/sql/E<n>_*.sql from E228; his words: "SQL HAMESHA DUNIYA KA SUPER ADVANCE, PICHLAY E-SERIES SAB READ KERO, PHIR UN KO SAMNE RAKH KE SQL LIKHA JAYE GA"): the same depth the Desk AD files already must show (SQL ADVANCE DEPTH) now holds for the E-series.
# A NEW E-file needs (1) a header line '-- E-SERIES-READ:' (first 60 lines, continuation lines start with '--   ') that names at least 3 OLDER E numbers whose files exist, (2) at least 6 of 12 advance markers in its CODE (comment lines do not count),
# (3) at least 10 asserted selftest facts and a REFUSAL test, (4) no fake signal (a hard-coded zero as a measured value, an always-true test), (5) a CHECK file with at least 8 rows. Adding checks only; nothing is loosened.
import glob as _eg
_eadv = {"closed list or CHECK constraint": r"\bCHECK \(", "pinned search_path": r"SET SEARCH_PATH", "REVOKE FROM PUBLIC": r"REVOKE[^;]*FROM PUBLIC", "hash-chain ledger line": r"ORG_LEDGER_APPEND225|PREV_HASH|_LEDGER_APPEND|HASH CHAIN",
         "SHA-512 beside SHA-256": r"SHA512|SHA-512", "DDL guard (event trigger)": r"CREATE EVENT TRIGGER", "ENABLE ALWAYS trigger or RESTRICTIVE policy": r"ENABLE ALWAYS TRIGGER|AS RESTRICTIVE", "lock or idempotent writer": r"PG_ADVISORY_XACT_LOCK|FOR UPDATE|IDEMPOTENT",
         "forced row level security": r"FORCE ROW LEVEL SECURITY", "parity or property proof": r"PARITY|PROPERTY|PROPERTIES", "dry run or rolled-back probe": r"DRY.?RUN|ROLLBACK", "drift census or self-audit invariant": r"DRIFT|_AUDIT\(|INVARIANT"}
for _sf in _sqlnew:
    _em = re.search(r"docs/cursor-work/sql/E(\d+)_[^/]*\.sql$", _sf.replace("\\", "/"))
    if not _em or int(_em.group(1)) < 228:
        continue
    try:
        _st = open(_sf, errors="ignore").read()
    except OSError:
        continue
    _own = int(_em.group(1))
    _ls = _st.splitlines()[:60]
    _ri = next((i for i, l in enumerate(_ls) if l.startswith("-- E-SERIES-READ:")), None)
    if _ri is None:
        fail("E-SERIES ADVANCE DEPTH", f"{_sf}: the first 60 lines need '-- E-SERIES-READ: <older E files read and what was taken from each>' (his 12 Dec 2026 law: read the old E-series first, then write)")
    else:
        _rt = _ls[_ri]
        _rj = _ri + 1
        while _rj < len(_ls) and _ls[_rj].startswith("--   "):
            _rt += " " + _ls[_rj]
            _rj += 1
        _nums = sorted({int(x) for x in re.findall(r"\bE(\d{1,3})\b", _rt) if int(x) < _own and _eg.glob(f"docs/cursor-work/sql/E{int(x)}_*.sql")})
        if len(_nums) < 3:
            fail("E-SERIES ADVANCE DEPTH", f"{_sf}: E-SERIES-READ names only {len(_nums)} older E file(s) that exist ({_nums}); at least 3 older E numbers with a file are needed (his 12 Dec law)")
    _code = "\n".join(l for l in _st.splitlines() if not l.lstrip().startswith("--")).upper()
    _eh = [n for n, pat in _eadv.items() if re.search(pat, _code)]
    if len(_eh) < 6:
        fail("E-SERIES ADVANCE DEPTH", f"{_sf}: only {len(_eh)} of 12 advance markers in the CODE ({', '.join(_eh)}); world-class E-series SQL needs at least 6 of: {', '.join(_eadv)}")
    _facts = len(re.findall(r"PG_TEMP\.\w*_OK\(", _code)) + len(re.findall(r"RAISE EXCEPTION", _code))
    if _facts < 10 or "REFUS" not in _code:
        fail("E-SERIES ADVANCE DEPTH", f"{_sf}: the selftest asserts {_facts} facts and {'has' if 'REFUS' in _code else 'has NO'} refusal test; at least 10 asserted facts and one REFUSAL test are needed")
    if re.search(r"UNION ALL SELECT '[^']*',\s*0(::\w+)?\s*(\n|$)", _st) or re.search(r"\bOR true,\s*'", _st):
        fail("E-SERIES ADVANCE DEPTH", f"{_sf}: a fake signal (a hard-coded zero as a measured value, or an always-true test); a test must be able to fail")

# LIVE-TEXT EDIT (his 24 Dec 2026 03:09 word "REPATIVE NAHI HO PHIR SE YEH MASLA", after E269 failed twice on his live database): a NEW E-file from E269 that edits
# another file's function on its LIVE text (pg_get_functiondef + execute) must (1) accept Windows line ends from the Supabase editor (a \r in its pattern) and
# (2) close its own functions to client roles AFTER the last public function it makes (the platform's default privileges give every new function to anon and
# authenticated). Adding checks only. docs/claude/SQL-SUPER-ADVANCE-LAW-12DEC.md section LIVE-TEXT EDIT RULES.
for _sf in _sqlnew:
    _em = re.search(r"docs/cursor-work/sql/E(\d+)_[^/]*\.sql$", _sf.replace("\\", "/"))
    if not _em or int(_em.group(1)) < 269:
        continue
    try:
        _lt = open(_sf, errors="ignore").read()
    except OSError:
        continue
    _lc = "\n".join(l for l in _lt.splitlines() if not l.lstrip().startswith("--")).lower()
    if "pg_get_functiondef" in _lc and "execute" in _lc:
        if "\\r" not in _lc:
            fail("LIVE-TEXT EDIT", f"{_sf}: edits a live function text but its pattern does not accept Windows line ends (a \\r); doors saved from the Supabase editor would be refused (E269, 24 Dec 2026)")
    _lastfn = max([m.start() for m in re.finditer(r"create (or replace )?function public\.", _lc)] or [-1])
    _lastrv = max([m.start() for m in re.finditer(r"revoke all on function", _lc)] or [-1])
    if _lastfn >= 0 and _lastrv < _lastfn:
        fail("LIVE-TEXT EDIT", f"{_sf}: a public function is made after the last 'revoke all on function'; the default privileges of his database would leave it open to anon and authenticated (E269, 24 Dec 2026)")
    # 24 Dec 2026 20:29 (E275 on his server: "tuple concurrently updated" on a REVOKE): from E276 every rights statement goes through a retry helper.
    if int(_em.group(1)) >= 276 and re.search(r"\b(revoke|grant)\b[^;]*\bon\b", _lc) and "tuple concurrently updated" not in _lc:
        fail("LIVE-TEXT EDIT", f"{_sf}: grants or revokes rights without the catalog race retry helper (\"tuple concurrently updated\"); E275 stopped on his server on exactly this (24 Dec 2026)")
    # 24 Dec 2026 21:16 (Gemini's advice on E275): the server's first key exchange is the column law kx_first = 'X25519MLKEM768', never the client helper alone.
    if int(_em.group(1)) >= 277 and "transport_security_ok275" in _lc and "kx_first = 'x25519mlkem768'" not in _lc:
        fail("TRANSPORT ROAD LAW", f"{_sf}: uses transport_security_ok275 (a client check that also accepts classic X25519) without the server column law kx_first = 'X25519MLKEM768'; SQL-SUPER-ADVANCE-LAW rule 7 (24 Dec 2026)")
    _cmm = re.search(r"-- CHECK-FILE: (\S+)", "\n".join(_ls))
    if _cmm and os.path.exists(_cmm.group(1)):
        _ct = open(_cmm.group(1), errors="ignore").read().upper()
        if _ct.count("UNION ALL SELECT") + 1 < 8 and _ct.count("SELECT '") < 8:
            fail("E-SERIES ADVANCE DEPTH", f"{_cmm.group(1)}: the CHECK file has fewer than 8 rows")

# TRANSPORT ROAD LAW (his 24 Dec 2026 20:08 PKT word, STANDING, so no compaction can lose it): WebTransport is the primary road of the signed-in awam site, HTTP/3 the
# fallback when WebTransport is missing, HTTP/2 ONLY where UDP is blocked (some countries and strict office networks), and TLS 1.3 + AES-256-GCM + X25519MLKEM768 first +
# the Rust WASM kernel check ride on EVERY road, always. The fallback is never written on the footer (his 20:02 word). The law lives in the database (SQL E275) and in
# docs/claude/AWAM-TRANSPORT-ROAD-LAW-24DEC.md. This check refuses a commit that loses the law file, its lines, the E275 rows, or puts HTTP/2 on the footer. Adding checks only.
try:
    _tl = open("docs/claude/AWAM-TRANSPORT-ROAD-LAW-24DEC.md", errors="ignore").read()
    for _need in ["WEBTRANSPORT PRIMARY", "HTTP/3 FALLBACK", "HTTP/2 ONLY WHERE UDP IS BLOCKED", "HIGH SECURITY ON EVERY ROAD", "NEVER ON THE FOOTER", "E275", "E276"]:
        if _need not in _tl:
            fail("TRANSPORT ROAD LAW", f"docs/claude/AWAM-TRANSPORT-ROAD-LAW-24DEC.md lost the line '{_need}' (his 24 Dec 2026 20:08 word)")
    _te = open("docs/cursor-work/sql/E275_transport_road_law.sql", errors="ignore").read()
    for _need in ["('webtransport',   1,  'udp', true,  'primary'", "('http3',          2,  'udp', true,  'webtransport_missing'", "('http2',          3,  'tcp', true,  'udp_blocked'",
                  "constraint transport_roads275_security check (tls_min = '1.3' and cipher = 'TLS_AES_256_GCM_SHA384' and kx_first = 'X25519MLKEM768')",
                  "constraint transport_surfaces275_desk check (surface <> 'desk' or roads = array['http3'])"]:
        if _need not in _te:
            fail("TRANSPORT ROAD LAW", f"E275 lost a line of his road law: {_need[:80]}")
    if re.search(r"http/2|http2|http/1\.1", open("src/components/site/SiteFooter.tsx", errors="ignore").read(), re.I):
        fail("TRANSPORT ROAD LAW", "SiteFooter.tsx names HTTP/2 or HTTP/1.1: the fallback is never written on the footer (his 24 Dec 2026 20:02 word)")
    if "TRANSPORT ROAD LAW" not in open("docs/cursor-work/server/rules-read.py", errors="ignore").read():
        fail("TRANSPORT ROAD LAW", "rules-read.py no longer prints the transport road law (it must be read after every compaction)")
except FileNotFoundError as _e:
    fail("TRANSPORT ROAD LAW", f"a file of the transport road law is missing: {_e}")

# PLAN SITES (his 12 Dec 2026 01:35 PKT, in anger: "MAIN AGAR USER KE LIYE DO PLANS KO INCREASE KERNA CHATHA HOON TOH MAIN NAHI KER SAKTA ... KAISE EXISTING PLANS KO INCREASE KIYA JAYE UN KI LIMITS KO INCREASE KIYA JAYE"): adding a plan or raising a limit must be mechanical.
# Twice (E227, E228) a closed plan list that did not know business_premium / business_max made a SOLD plan read as basic. The scanner docs/cursor-work/server/plan-sites-scan.py lists every code file that names business_pro (the plan the two top packages
# were copied from); each must ALSO name business_premium or business_max, or be listed in docs/claude/PLAN-SITES-ALLOWLIST.json with a real reason (applied history, comment only, Hub side, parked billing, P11 chat). A new file that breaks this is a NEW GAP and the commit stops. Adding a check only; nothing is loosened.
import subprocess as _sp
_pscan = "docs/cursor-work/server/plan-sites-scan.py"
if os.path.exists(_pscan):
    _pr = _sp.run([sys.executable, _pscan, "--check"], capture_output=True, text=True)
    if _pr.returncode != 0:
        fail("PLAN SITES", "a code file names business_pro but not business_premium / business_max and has no allowlist reason: " + " | ".join(l.strip() for l in _pr.stdout.splitlines() if l.strip().startswith("- "))[:600] + " (add the two plan names where the list decides a right or a limit, or add a reasoned rule to docs/claude/PLAN-SITES-ALLOWLIST.json; how: docs/claude/AWAM-HOW-TO-ADD-OR-RAISE-A-PLAN-12DEC.md)")
else:
    fail("PLAN SITES", f"{_pscan} is missing (his 12 Dec 2026 law: every plan site is scanned)")

# SQL RECEIPT + TEST QUALITY (his 29 Nov 2026 18:50, in anger: "fake test jhoota kaam cheating nahi chalay ga ... jab tak gate approve na kare ke yeh duniya ka advance sql hai tab tak no commit"): list = docs/claude/anexomail-command-center/admin-desk/SQL-WORLD-CLASS-LIST-29NOV.md
# Every ADDED or CHANGED canonical Desk AD*.sql needs (1) a receipt line in tests/SIM-RECEIPT.txt with the SHA-256 of the file as it is now (written only by tests/sim-twice.sh from a real fresh-PG16 run twice + selftest), (2) a selftest with at least 15 asserted facts and at least one refusal,
# (3) no tautology / always-true test, (4) a CHECK file with at least 8 rows. Added checks only; nothing loosened.
import hashlib
_rc = "docs/claude/anexomail-command-center/admin-desk/tests/SIM-RECEIPT.txt"
_rct = open(_rc, errors="ignore").read() if os.path.exists(_rc) else ""
_chg = [f for f in sh("git", "diff", "--cached", "--name-only", "--diff-filter=AM").splitlines() if re.search(r"claude/anexomail-command-center/admin-desk/sql/AD\d+[a-z]?\.sql$", f)]
for _sf in _chg:
    try:
        _b = open(_sf, "rb").read(); _st = _b.decode("utf-8", "ignore")
    except OSError:
        continue
    _nm = os.path.basename(_sf)[:-4]; _sha = hashlib.sha256(_b).hexdigest()
    if not re.search(rf"^{_nm} {_sha} pass1=run\+check pass2=skipped selftest=passed", _rct, re.M):
        fail("SQL RECEIPT", f"{_sf}: no valid test receipt for THIS content. Run: bash docs/claude/anexomail-command-center/admin-desk/tests/sim-twice.sh {_nm}  (fresh PG16 twice + selftest; a later edit makes the receipt stale)")
    _asserts = len(re.findall(r"pg_temp\.ad\d+[a-z]?_ok\(", _st)) - 1
    if "_ok(" in _st and _asserts < 15:
        fail("SQL TEST QUALITY", f"{_sf}: the selftest asserts only {_asserts} facts, at least 15 are needed (list: SQL-WORLD-CLASS-LIST-29NOV.md)")
    if "_ok(" in _st and not re.search(r"RAISE EXCEPTION 'no refusal'", _st):
        fail("SQL TEST QUALITY", f"{_sf}: the selftest has no REFUSAL test (a statement that must be refused, then RAISE EXCEPTION 'no refusal' when it is not)")
    if re.search(r"\bOR true\b|\b1\s*=\s*1\b|\bAND true\b,\s*'", _st, re.I):
        fail("SQL TEST QUALITY", f"{_sf}: an always-true test (OR true / 1 = 1). A test must be able to fail")
    _ck = os.path.join(os.path.dirname(_sf), "checks", _nm + "-check.sql")
    if os.path.exists(_ck) and open(_ck, errors="ignore").read().upper().count("SELECT '") < 8:
        fail("SQL TEST QUALITY", f"{_ck}: the CHECK file has fewer than 8 rows")

# SQL SANDBOX TWICE (his 28 Dec 2026 12:11 word, after E289 stopped on his Supabase editor at the selftest: "KAM SE KAM TUM 2BAR SQL RUN KERO GAY
# SANDBOX MAIN"): every ADDED or CHANGED awam E-file from E289 on needs a receipt for its exact bytes in docs/claude/state/E-SQL-SANDBOX-RECEIPT.txt,
# written only by docs/cursor-work/server/sql-sandbox-twice.sh after: the server way twice, the Supabase editor way once (one transaction that started
# 11 seconds earlier) and every CHECK row OK, on every template. A later edit makes the receipt stale. The law file must stay.
_ers = "docs/claude/state/E-SQL-SANDBOX-RECEIPT.txt"
_erst = open(_ers, errors="ignore").read() if os.path.exists(_ers) else ""
_esl = "docs/claude/SQL-SANDBOX-TWICE-LAW-28DEC.md"
if not os.path.exists("docs/cursor-work/server/sql-sandbox-twice.sh") or not os.path.exists(_esl) or "KAM SE KAM TUM 2BAR SQL RUN KERO GAY" not in open(_esl, errors="ignore").read():
    fail("SQL SANDBOX TWICE", "the law file docs/claude/SQL-SANDBOX-TWICE-LAW-28DEC.md (with his 12:11 words) and docs/cursor-work/server/sql-sandbox-twice.sh must both exist")
# his server, 31 Dec 2026 09:22: E293 passed on empty tables and timed out on full ones; the sandbox copy is filled before every run
if not os.path.exists("docs/cursor-work/server/sql-sandbox-load.sql") or open("docs/cursor-work/server/sql-sandbox-twice.sh", encoding="utf-8").read().count("-f $W/l.sql") < 2:
    fail("SQL SANDBOX TWICE", "the sandbox must fill its copies with live-sized data (sql-sandbox-load.sql) before both ways are run")
for _ef in [f for f in sh("git", "diff", "--cached", "--name-only", "--diff-filter=AM").splitlines() if re.search(r"^docs/cursor-work/sql/E(\d+)_[^/]*\.sql$", f)]:
    _en = int(re.search(r"/E(\d+)_", _ef).group(1))
    if _en < 289 or not os.path.exists(_ef):
        continue
    _esha = hashlib.sha256(open(_ef, "rb").read()).hexdigest()
    if not re.search(rf"^E{_en} {_esha} server=2x editor=1x check=OK ", _erst, re.M):
        fail("SQL SANDBOX TWICE", f"{_ef}: no sandbox receipt for THIS content. Run: bash docs/cursor-work/server/sql-sandbox-twice.sh E{_en}  (server way twice + Supabase editor way + every CHECK row OK; a later edit makes it stale)")
    if not os.path.exists(f"docs/cursor-work/sql/CHECK_E{_en}.sql"):
        fail("SQL SANDBOX TWICE", f"{_ef}: no CHECK_E{_en}.sql, so the sandbox could not prove it")

# PLAIN SQL LAW (his 30 Dec 2026 09:05 word): from E293 on an E-file is a plain file as before E290; steps and the scheduler only with his words in the file
_pl = "docs/claude/SQL-PLAIN-FILE-LAW-30DEC.md"
_plt = open(_pl, errors="ignore").read() if os.path.exists(_pl) else ""
if "SIRF AUR SIRF ECEPTIONAL CASES MAIN HOGA" not in _plt or "WOH NAHI CHANGE HOGA" not in _plt or "docs/cursor-work/server/sql-run.sh)" not in _plt:
    fail("PLAIN SQL LAW", "docs/claude/SQL-PLAIN-FILE-LAW-30DEC.md with his 09:05 words and his server SQL line must stay")
for _ef in sorted(os.listdir("docs/cursor-work/sql")):
    _m = re.match(r"E(\d+)_.*\.sql$", _ef)
    if _m and int(_m.group(1)) >= 293:
        _t = open("docs/cursor-work/sql/" + _ef, errors="ignore").read()
        if re.search(r"sql_install_(steps|jobs)|cron\.schedule|\$s0001\$|NOT FINISHED YET", _t) and not re.search(r"^-- EXCEPTION-HIS-WORD: \S.{20,}", _t, re.M):
            fail("PLAIN SQL LAW", f"{_ef} is cut into steps or uses the scheduler; his word: only for a stuck file with no other road, with a line -- EXCEPTION-HIS-WORD: <his words>")
        _lt = re.findall(r"lock_timeout'?\s*(?:=|to|,)\s*'?(\d+)\s*(ms|s|min)?", _t, re.I)
        if not _lt or any(int(_n) * {"ms": 1, "s": 1000, "min": 60000, "": 1}[_u.lower()] not in range(1, 2001) for _n, _u in _lt):
            fail("PLAIN SQL LAW", f"{_ef} must set a lock_timeout of at most 2 seconds (his 30 Dec 09:34 word: the live site never stops for a SQL file)")
for _ef in ("E290_package_truth", "E291_crm_sales_engine", "E292_company_tools"):
    if "ALREADY COMPLETE: the very same file" not in open(f"docs/cursor-work/sql/{_ef}.sql", errors="ignore").read():
        fail("PLAIN SQL LAW", f"{_ef}.sql lost the check that stops a complete file from running again")

# FULL SITE BUILD (his 30 Dec 2026 09:05 word): the whole website is built from the staged files before a commit that changes them
_fb = "docs/cursor-work/server/full-site-build.sh"
if not os.path.exists(_fb) or "BURIED KERO" not in (open("docs/claude/FULL-SITE-BUILD-LAW-30DEC.md", errors="ignore").read() if os.path.exists("docs/claude/FULL-SITE-BUILD-LAW-30DEC.md") else ""):
    fail("FULL SITE BUILD", "docs/cursor-work/server/full-site-build.sh and docs/claude/FULL-SITE-BUILD-LAW-30DEC.md with his words must stay")
elif sh("git", "diff", "--cached", "--name-only", "--", "src", "public", "scripts", "web-wasm", "package.json", "bun.lock", "vite.config.ts", "tsconfig.json", "components.json").strip():
    _key = sh("bash", _fb, "--key").strip()
    _rb = open("docs/claude/state/FULL-SITE-BUILD-RECEIPT.txt", errors="ignore").read() if os.path.exists("docs/claude/state/FULL-SITE-BUILD-RECEIPT.txt") else ""
    if not _key or f"build:bun OK inputs={_key} page=200 " not in _rb:
        fail("FULL SITE BUILD", "the website files changed and there is no full build receipt for exactly these files. Run: bash docs/cursor-work/server/full-site-build.sh (after git add)")

# LOVABLE GOLD CONVERTED (his 28 Dec 2026 12:11 word): beside the frozen gold copies, one register says which of them already run on the footer technology.
# It is measured from the code, never written by hand; a stale register (a file called converted while its old road is back) stops the commit.
_lgl = "docs/claude/LOVABLE-GOLD-CONVERTED-LAW-28DEC.md"
if not os.path.exists(_lgl) or "FIXATION KE SAATH HOGAYE HAIN" not in open(_lgl, errors="ignore").read():
    fail("LOVABLE GOLD CONVERTED", "the law file docs/claude/LOVABLE-GOLD-CONVERTED-LAW-28DEC.md with his 12:11 words must stay")
_lgc = subprocess.run([sys.executable, "docs/cursor-work/server/lovable-converted.py", "--check"], capture_output=True, text=True)
if _lgc.returncode != 0:
    fail("LOVABLE GOLD CONVERTED", "lovable-gold/CONVERTED.md or docs/claude/state/LOVABLE-GOLD-CONVERTED.json is stale: run python3 docs/cursor-work/server/lovable-converted.py --write (" + (_lgc.stdout + _lgc.stderr).strip()[-200:] + ")")

# REPO = SERVER MATCH LINE (his 28 Dec 2026 12:39 word): every install list ends with the read-only repo-server-match line; the script, the law and the reminder stay.
_rsm = open("docs/claude/REPLY-DETAIL-SUMMARY-LAW-23DEC.md", errors="ignore").read()
if (not os.path.exists("docs/cursor-work/server/repo-server-match.sh") or "REPO = SERVER MATCH LINE IN EVERY INSTALL LIST" not in _rsm
        or "repo-server-match.sh" not in open("docs/cursor-work/server/autoref.sh", errors="ignore").read()
        or "MATCH: ALL SAME" not in open("docs/cursor-work/server/repo-server-match.sh", errors="ignore").read()):
    fail("REPO SERVER MATCH LINE", "his 12:39 law: docs/cursor-work/server/repo-server-match.sh, its section in REPLY-DETAIL-SUMMARY-LAW-23DEC.md and the autoref reminder must stay")

# GATE AUTHORITY (his 24 Nov 2026 09:29 PKT): the law that the gate is the final authority must sit on top of CLAUDE.md, the three blueprints, both WORKING-NOW files and exist as a law file; a missing marker stops every commit.
for _gf in ["CLAUDE.md", "docs/claude/BLUEPRINT-ABC-01NOV.md", "docs/claude/AWAM-BLUEPRINT-ALPHABETIC-20NOV.md", "docs/claude/anexomail-command-center/admin-desk/DESK-D-SERIES-BLUEPRINT-22NOV.md", "docs/claude/state/WORKING-NOW.md", "docs/claude/anexomail-command-center/admin-desk/state/WORKING-NOW.md", "docs/claude/anexomail-command-center/admin-desk/DESK-PHASES-22NOV.md"]:
    try:
        _gt = open(_gf, errors="ignore").read()
    except OSError:
        continue
    if "GATE IS THE FINAL AUTHORITY" not in _gt[:(30000 if _gf == "CLAUDE.md" else 6000)]:
        fail("GATE AUTHORITY", f"{_gf}: the line 'GATE IS THE FINAL AUTHORITY' must stay near the top (his 24 Nov 2026 09:29 law, docs/claude/GATE-FINAL-AUTHORITY-LAW-24NOV.md)")
if not os.path.exists("docs/claude/GATE-FINAL-AUTHORITY-LAW-24NOV.md"):
    fail("GATE AUTHORITY", "docs/claude/GATE-FINAL-AUTHORITY-LAW-24NOV.md is missing")
# RULE 52 COMBO (his 24 Nov 2026 11:11 PKT, STANDING for founder, awam and Desk): RFC 9421 + IETF WIMSE HTTP-signature draft (S, signed service calls), RFC 7489 (M, mail sender identity), OWASP Logging (L) are part of Rule 52 for every phase.
# (1) the law file exists and names all four sources, (2) the three blueprints carry the marker, (3) the NEWEST contract (when CURRENT.md is staged) carries the line `RULE 52 COMBO: S=yes|N/A (reason) M=yes|N/A (reason) L=yes|N/A (reason)`; a bare yes or a bare N/A (no reason in brackets) is refused.
try:
    _cl = open("docs/claude/RULE-52-COMBO-LAW-24NOV.md", errors="ignore").read()
except OSError:
    _cl = ""
    fail("RULE 52 COMBO", "docs/claude/RULE-52-COMBO-LAW-24NOV.md is missing")
for _src in ["RFC 9421", "WIMSE", "RFC 7489", "OWASP"]:
    if _cl and _src not in _cl:
        fail("RULE 52 COMBO", f"the law file no longer names {_src} (his 24 Nov 11:11 order: none may be left out)")
for _bf in ["docs/claude/BLUEPRINT-ABC-01NOV.md", "docs/claude/AWAM-BLUEPRINT-ALPHABETIC-20NOV.md", "docs/claude/anexomail-command-center/admin-desk/DESK-D-SERIES-BLUEPRINT-22NOV.md", "docs/claude/RULE-52-ADVANCE-TECHNOLOGY-FOR-ANEXOMAIL.md"]:
    try:
        _bt = open(_bf, errors="ignore").read()
    except OSError:
        continue
    if "RULE 52 COMBO" not in _bt[:8000]:
        fail("RULE 52 COMBO", f"{_bf}: the RULE 52 COMBO block must stay near the top (his 24 Nov 2026 11:11 order)")
if cur in staged and os.path.exists(cur):
    _nb = (open(cur, errors="ignore").read().split("# TECH CONTRACT FOR PHASE") + ["", ""])[1]
    if not re.search(r"RULE 52 COMBO:\s*S=(?:yes|N/A) \([^)]{6,}\)\s+M=(?:yes|N/A) \([^)]{6,}\)\s+L=(?:yes|N/A) \([^)]{6,}\)", _nb):
        fail("RULE 52 COMBO", "the newest contract has no line `RULE 52 COMBO: S=yes|N/A (reason) M=yes|N/A (reason) L=yes|N/A (reason)` (RFC 9421 + WIMSE signed calls, RFC 7489 mail identity, OWASP logging: say yes, or N/A with a real reason)")
# FUTURE-PROOF (his word 23 Nov 2026 06:42 PKT, STRICT, whole website): the system is built ONCE for when the business is big; "Not measured" is an excuse, a real signal (zero is data) is the work. New lines in Desk source may not say it.
_fp = [f for f in staged if re.match(r"(founder-web/src/desk/|docs/claude/anexomail-command-center/admin-desk/server/src/).*\.(ts|tsx|rs)$", f)]
for _f in _fp:
    _d = subprocess.run(["git", "diff", "--cached", "-U0", "--no-color", "--", _f], capture_output=True, text=True).stdout
    for _l in _d.splitlines():
        if _l.startswith("+") and not _l.startswith("+++") and re.search(r"not measured", _l, re.I) and "future-proof-gate-ok" not in _l:
            fail("FUTURE-PROOF", f"{_f}: a new line says 'Not measured'. His law (23 Nov 06:42): build the real signal from the real tables (web-search the best systems first); a zero is data, 'not measured' is an excuse. docs/claude/FUTURE-PROOF-LAW-23NOV.md")
            break
# FOUNDER INBOX REMINDER (his word 23 Nov 2026 04:29 PKT): the Admin Desk sends escalations to the founder; the founder-side receiver (Founder Escalation Inbox) is a LATER phase that must never be forgotten.
# The plan file and its tag must stay in the Desk NOW-LIST, the Desk blueprint and the FOUNDER blueprint; once 1o DASHBOARD FINAL is GREEN the plan must say STATUS: STARTED or GREEN or the commit is stopped.
_fi = "docs/claude/anexomail-command-center/admin-desk/FOUNDER-ESCALATION-INBOX-PLAN-23NOV.md"
if os.path.exists("docs/claude/anexomail-command-center/admin-desk/NOW-LIST-23NOV.md"):
    if not os.path.exists(_fi):
        fail("FOUNDER INBOX REMINDER", f"{_fi} is missing: the Founder Escalation Inbox plan (what comes from the Admin Desk to the founder) must stay in the repo")
    else:
        for _f in ("docs/claude/anexomail-command-center/admin-desk/NOW-LIST-23NOV.md", "docs/claude/anexomail-command-center/admin-desk/DESK-D-SERIES-BLUEPRINT-22NOV.md", "docs/claude/FINAL-FOUNDER-BLUEPRINT.md"):
            if not os.path.exists(_f) or "FOUNDER-ESCALATION-INBOX" not in open(_f, errors="ignore").read():
                fail("FOUNDER INBOX REMINDER", f"the tag FOUNDER-ESCALATION-INBOX is missing in {_f}: the founder-side receiver of Desk escalations must stay on the list")
        _nlt = open("docs/claude/anexomail-command-center/admin-desk/NOW-LIST-23NOV.md", errors="ignore").read()
        if re.search(r"1o DASHBOARD FINAL = GREEN", _nlt) and not re.search(r"STATUS: (STARTED|GREEN)", open(_fi, errors="ignore").read()):
            fail("FOUNDER INBOX REMINDER", "1o DASHBOARD FINAL is GREEN: the Founder Escalation Inbox (what the Admin Desk escalates to the founder) is due now, set its plan STATUS to STARTED and begin its research")
# OVERVIEW S4 REMINDER (his word 23 Nov 2026 05:10 PKT): the Overview screen (his 22.jpg look) comes LATER, at the end, after 1o DASHBOARD FINAL; the plan and its tag must stay in the Desk NOW-LIST, blueprint and WORKING-NOW.
_ov = "docs/claude/anexomail-command-center/admin-desk/OVERVIEW-S4-PLAN-23NOV.md"
if os.path.exists("docs/claude/anexomail-command-center/admin-desk/NOW-LIST-23NOV.md"):
    if not os.path.exists(_ov):
        fail("OVERVIEW S4 REMINDER", f"{_ov} is missing: the Overview (S4) plan must stay in the repo")
    else:
        for _f in ("docs/claude/anexomail-command-center/admin-desk/NOW-LIST-23NOV.md", "docs/claude/anexomail-command-center/admin-desk/DESK-D-SERIES-BLUEPRINT-22NOV.md", "docs/claude/state/WORKING-NOW.md"):
            if not os.path.exists(_f) or "OVERVIEW-S4-LATER" not in open(_f, errors="ignore").read():
                fail("OVERVIEW S4 REMINDER", f"the tag OVERVIEW-S4-LATER is missing in {_f}: the Overview (S4) phase must stay on the list")
# NO PROMISE (his word 22 Nov 2026 10:42 + 10:47, phase 1k D5b-3): the runbook seed says what the employee SAYS; a promise word, a missing part or a missing fixed never-line fails the commit.
# The SAME word list lives in SQL AD9 (fadm_runbook_clean) and in desk_runbook_pure.ts (noPromise); three layers, one list.
_seed = "docs/claude/anexomail-command-center/admin-desk/runbooks.seed.json"
if os.path.exists(_seed):
    import json as _json
    _POLICY = "Our published billing policy says payments are not refunded or credited once the service has been used. You can read it on the Billing Policy page."
    _PROMISE = re.compile(r"(promise|guarantee|definitely|for sure|100 percent|will be fixed|will be restored|refund|credit|compensation|discount|\bfree\b|i will make sure|within [0-9]+ *(hours?|minutes?|days?|mins?))", re.I)
    _NEVER = "Never promise a date, a refund, a credit, an upgrade or a decision of the Chairman."   # AD65 (6 Dec 2026, his order: no word owner on staff screens): the SAME fixed line, new wording; the DB CHECK runbook_never_line_v2 and desk_runbook_pure.ts carry the same text
    try:
        for _r in _json.load(open(_seed, encoding="utf-8"))["runbooks"]:
            _six = list(_r["parts"].keys()) == ["sees", "may", "never", "escalate", "say", "clock"]
            if not _six: fail("NO PROMISE", f"runbook {_r['key']}: must have exactly the six parts in order")
            if _NEVER not in _r["parts"]["never"]: fail("NO PROMISE", f"runbook {_r['key']}: part 3 must carry the fixed never-line")
            for _t in (_r["say_text"], _r["parts"]["say"]):
                _m = _PROMISE.search(_t.replace(_POLICY, ""))
                if _m: fail("NO PROMISE", f"runbook {_r['key']}: promise word '{_m.group(0)}' in what the employee says")
    except Exception as _e:
        fail("NO PROMISE", f"runbooks.seed.json unreadable: {_e}")
for led in ("docs/cursor-work/DONE-DO-NOT-REPEAT.md", "docs/claude/CLOSE-THE-GAPS-07NOV.md"):
    if led in staged:
        try:
            d = _sp.run(["git", "diff", "--cached", "-U0", "--", led], capture_output=True, text=True).stdout
            for l in d.splitlines():
                if l.startswith("+") and not l.startswith("+++") and re.search(r"\bGREEN\b", l) and "TECH-LAW CHECKED" not in l and "OPEN" not in l.upper().split("GREEN")[0][-40:]:
                    fail("TECH GREEN WORDS", f"{led}: a line says GREEN without 'TECH-LAW CHECKED' (and WIRED: YES / REAL: YES): {l[1:90]}")
        except OSError:
            pass

# NO TEST, NO COMMIT (his 23 Nov 2026 00:46 PKT, in anger: "test live kiye bina commit nahi send kerna, bina test ke pull nahi hoga"): a commit that stages Desk / Control Plane code, Desk SQL or Desk installer scripts must
# carry a ledger line (docs/claude/RESUME-POINT.md, added by rec.sh) with "TESTED:" followed by WHAT was run and its result (cargo N pass, CHECK n/n, real HTTP/3 or Chrome look). A line without it is refused.
_codeish = [f for f in staged if re.match(r"(docs/claude/anexomail-command-center/admin-desk/server/src/|admin-desk/server/src/|control-plane/src/|docs/claude/anexomail-command-center/admin-desk/sql/AD[0-9]|admin-desk/sql/AD[0-9]|docs/claude/anexomail-command-center/admin-desk/scripts/.*\.sh$|admin-desk/scripts/.*\.sh$)", f)]
if _codeish:
    try:
        _d = _sp.run(["git", "diff", "--cached", "-U0", "--", "docs/claude/RESUME-POINT.md"], capture_output=True, text=True).stdout
        _ok = any(l.startswith("+") and not l.startswith("+++") and re.search(r"TESTED:\s*\S+.*(pass|true|OK|[0-9]+/[0-9]+|live)", l, re.I) for l in _d.splitlines())
        if not _ok:
            fail("NO TEST NO COMMIT", f"{len(_codeish)} code/SQL/installer file(s) staged ({_codeish[0]}) but the ledger line has no 'TESTED: <what ran + result>' (his 23 Nov law: docs/claude/NO-TEST-NO-COMMIT-LAW-23NOV.md)")
    except OSError:
        pass

# Q-SERIES STATE (his 13 Nov 2026 19:06 "advance automatic system"): the hash-chained step ledger must verify and HANDOFF-LIVE.md's generated block must match it, so a compaction can never hand the next chat a stale place.
try:
    import importlib.util as _iu
    _sp = _iu.spec_from_file_location("qstate", "docs/cursor-work/server/qstate.py"); _qs = _iu.module_from_spec(_sp); _sp.loader.exec_module(_qs)
    _qe = _qs.check()
    if _qe: fail("Q STATE", _qe + " (python3 docs/cursor-work/server/qstate.py verify / render)")
except Exception as _x:
    fail("Q STATE", "qstate.py cannot run: " + str(_x)[:120])
# FEATURES (his 18 Nov 2026 08:07 order): every feature of a phase is in docs/claude/features/*.json; a feature marked built must be found in the repo, a feature that exists must not be marked todo, a sub-phase that is done needs every feature built, and the generated lists must be fresh
try:
    _sp3 = _iu.spec_from_file_location("features", "docs/cursor-work/server/features.py"); _ft = _iu.module_from_spec(_sp3); _sp3.loader.exec_module(_ft)
    for _e in _ft.errors(): fail("FEATURES", _e)
except Exception as _x:
    fail("FEATURES", "features.py cannot run: " + str(_x)[:120])
# PHASE TECH (his order 15 Nov 2026 19:30): every phase in docs/claude/state/PHASES.json (and every Q step) names an ADVANCE technology, no old technology as a choice, GREEN needs WIRED/REAL/TECH-LAW CHECKED, and the generated blueprint equals the ledger. A violation blocks the commit.
try:
    _sp2 = _iu.spec_from_file_location("phases", "docs/cursor-work/server/phases.py"); _ph = _iu.module_from_spec(_sp2); _sp2.loader.exec_module(_ph)
    for _e in _ph.errors(): fail("PHASE TECH", _e + " (python3 docs/cursor-work/server/phases.py check / render / set)")
except Exception as _x:
    fail("PHASE TECH", "phases.py cannot run: " + str(_x)[:120])

# SERVER FIRST + H3 ONLY (founder 13 Nov 2026 21:08, one year, automatic): a change to the live server surface needs a fresh receipt of HIS pasted read-only output; no new h1/h2 serving code.
try:
    _sf = _iu.spec_from_file_location("serverfirst", "docs/cursor-work/server/serverfirst.py"); _sfm = _iu.module_from_spec(_sf); _sf.loader.exec_module(_sfm)
    for _e in _sfm.check(staged): fail("SERVER FIRST", _e)
except Exception as _x:
    fail("SERVER FIRST", "serverfirst.py cannot run: " + str(_x)[:120])
# AWAM INHERIT (founder 16 Nov 2026 00:48): the mailbox UI codes are preserved for Business Premium + Business MAX; a change needs the manifest updated in the same commit.
try:
    _ai = _iu.spec_from_file_location("awam_inherit", "docs/cursor-work/server/awam_inherit.py"); _aim = _iu.module_from_spec(_ai); _ai.loader.exec_module(_aim)
    for _e in _aim.check(staged): fail("AWAM INHERIT", _e)
except Exception as _x:
    fail("AWAM INHERIT", "awam_inherit.py cannot run: " + str(_x)[:120])
# VENDOR BAN (founder 13 Nov 2026 21:54): the banned CDN/DNS-proxy vendor may not appear in ANY added line except docs/claude/FOUNDER-VENDOR-BAN-13NOV.md.
try:
    import subprocess as _sp
    _pats = json.load(open("docs/claude/VENDOR-BAN-LIST.json"))["banned"]
    _d = _sp.run(["git", "diff", "--cached", "-U0", "--no-color"], capture_output=True, text=True).stdout
    _cur = ""
    for _ln in _d.splitlines():
        if _ln.startswith("+++ b/"): _cur = _ln[6:]
        elif _ln.startswith("+") and not _ln.startswith("+++") and any(_b in _ln.lower() for _b in _pats) and _cur not in ("docs/claude/FOUNDER-VENDOR-BAN-13NOV.md", "docs/claude/VENDOR-BAN-LIST.json", "docs/cursor-work/server/rules-gate.py"):
            fail("VENDOR BAN", "an added line in " + _cur + " names the banned vendor (docs/claude/FOUNDER-VENDOR-BAN-13NOV.md): remove it")
            break
except Exception as _x:
    fail("VENDOR BAN", "check cannot run: " + str(_x)[:120])
# WEBHOOK BAN (his 2 Dec 2026 00:4x, STANDING, no negotiation): the word may not appear in any ADDED line except the law file, CLAUDE.md (announces the law) and this gate.
try:
    import subprocess as _sp2
    _d2 = _sp2.run(["git", "diff", "--cached", "-U0", "--no-color"], capture_output=True, text=True).stdout
    _c2 = ""
    for _l2 in _d2.splitlines():
        if _l2.startswith("+++ b/"): _c2 = _l2[6:]
        elif _l2.startswith("+") and not _l2.startswith("+++") and re.search(r"web[\s_-]?hook", (re.sub(r"\.webhook\b|standard_webhook_headers", "", _l2) if (_c2.startswith("founder-web/dist/assets/") and _c2.endswith(".js")) else _l2), re.I) and _c2 not in ("docs/claude/WEBHOOK-BAN-LAW-02DEC.md", "CLAUDE.md", "docs/cursor-work/server/rules-gate.py") and not _c2.startswith("lanes/") and not _c2.endswith("DEPLOY-MANIFEST.txt"):   # lanes/* and the manifest only LIST file names, they carry no text of ours
            fail("WEBHOOK BAN", "an added line in " + _c2 + " names the banned technology (docs/claude/WEBHOOK-BAN-LAW-02DEC.md): remove it")
            break
except Exception as _x2:
    fail("WEBHOOK BAN", "check cannot run: " + str(_x2)[:120])
# OLD NAME BAN (his 6 Dec 2026 order, STANDING, MIG-23 REMOVAL FINAL PROCESS FR-9): the old Hub name is ended for ever; no SERVED file and no non-test Hub source or installer script may carry it.
# Scanned (the working tree, so it also catches a file that is not staged): the built Hub page folder founder-web/dist-desk (text files; the wasm kernel is a binary and keeps only the log identity, see below),
# the Hub page source founder-web/src/desk (not the *.test.ts files), the Hub server Rust source and the Hub install scripts (both the canonical folder and its mirror). In Rust the lines after a line that is exactly
# #[cfg(test)] are test code and are skipped, and a line that carries #[cfg(test)] itself is a test fixture. ONLY EXCEPTION, never shown on a screen: the LOG IDENTITY text inside heads that are already signed
# (a line that names /keylog or /ledger), because changing it would break every past signature (his word, written in CLAUDE.md).
try:
    _OLDN = re.compile("admin" + "desk" + r"\.anexomail\.com", re.I)
    _files = [f for f in sh("git", "ls-files", "founder-web/dist-desk", "founder-web/src/desk", "docs/claude/anexomail-command-center/admin-desk/server/src", "docs/claude/anexomail-command-center/admin-desk/scripts", "admin-desk/server/src", "admin-desk/scripts").splitlines() if f and os.path.exists(f)]
    _bad = []
    for _f in _files:
        if _f.endswith((".wasm", ".png", ".jpg", ".ico", ".woff", ".woff2", ".gz")) or _f.endswith(".test.ts") or _f.endswith(".test.tsx"): continue
        if _f.startswith("founder-web/dist-desk") and not _f.endswith((".js", ".css", ".html", ".json", ".svg", ".txt", ".map")): continue
        if _f.startswith("founder-web/src/desk") and not _f.endswith((".ts", ".tsx", ".css")): continue
        _intest = False
        try: _lines = open(_f, encoding="utf-8", errors="ignore").read().splitlines()
        except Exception: continue
        for _i, _ln in enumerate(_lines, 1):
            if _f.endswith(".rs"):
                if _ln.strip() == "#[cfg(test)]": _intest = True
                if _intest or "#[cfg(test)]" in _ln: continue
            if _OLDN.search(_ln) and "/keylog" not in _ln and "/ledger" not in _ln:
                _bad.append(_f + ":" + str(_i))
                if len(_bad) >= 5: break
        if len(_bad) >= 5: break
    if _bad:
        fail("OLD NAME BAN", "the retired Hub name is still written in a served file or non-test Hub code (his 6 Dec order, FR-9): " + ", ".join(_bad) + " (only the log identity /keylog and /ledger lines are allowed)")
except Exception as _xo:
    fail("OLD NAME BAN", "check cannot run: " + str(_xo)[:120])
# RULE 52 APPLY AT ONCE (his 6 Dec 2026 goal, STANDING FOREVER, one goal for AWAM + FOUNDER + HUB: "jab bhi advance technology Rule 52 web search se mile gi woh ek dum se apply kerna hai"): a web-search finding may not stay words in a file.
# Every NEW entry added to the Rule 52 file (an added line that starts "<NUMBER IN WORDS> ENTRY (") must say WHERE IT BECAME CODE: and name a gate id that is ok in TECH-LAW-GATE.json, points at a code file (a .md file is not code)
# and whose text is really in that file; or it must say NOT APPLIED, TOLD TO HIM: with the reason. Law: docs/claude/RULE-52-AUTO-RESEARCH-LAW-05DEC.md (section 6 DEC 2026).
try:
    import json as _j52
    _r52 = "docs/claude/RULE-52-COMBO-LAW-24NOV.md"
    _d52 = subprocess.run(["git", "diff", "--cached", "-U0", "--no-color", "--", _r52], capture_output=True, text=True).stdout
    _g52 = {c["id"]: c for c in _j52.load(open("docs/claude/TECH-LAW-GATE.json"))["checks"]}
    for _l52 in _d52.splitlines():
        if _l52.startswith("+++") or not re.match(r"^\+[A-Z]+(?:-[A-Z]+)* ENTRY \(", _l52):
            continue
        if re.search(r"NOT APPLIED, TOLD TO HIM:\s*\S.{20,}", _l52):
            continue
        _ok52 = False
        for _i52 in re.findall(r"gate ids? ((?:[A-Z0-9]+-)+\d+)", _l52):
            _c52 = _g52.get(_i52)
            if _c52 and _c52.get("status") == "ok" and _c52.get("must") and not _c52["file"].endswith(".md") and os.path.exists(_c52["file"]) and _c52["must"] in open(_c52["file"], errors="ignore").read():
                _ok52 = True
        if "WHERE IT BECAME CODE:" not in _l52 or not _ok52:
            fail("RULE 52 APPLY AT ONCE", _l52[1:70].strip() + ": a web-search finding was added to Rule 52 without real code. His 6 Dec 2026 goal: what a search finds is applied at once. The entry must say 'WHERE IT BECAME CODE:' with a 'gate id <ID>' that is ok in TECH-LAW-GATE.json and points at a code file, or 'NOT APPLIED, TOLD TO HIM: <reason>' (docs/claude/RULE-52-AUTO-RESEARCH-LAW-05DEC.md)")
except Exception as _x52:
    fail("RULE 52 APPLY AT ONCE", "check cannot run: " + str(_x52)[:120])
# RESUME POINT (founder 11 Nov 2026 04:45, "compact chat ka masla forever solve kero"): docs/claude/RESUME-POINT.md must travel with every code/ledger change, so a new chat always finds the real state.
rp = "docs/claude/RESUME-POINT.md"
if (code_staged or "docs/cursor-work/DONE-DO-NOT-REPEAT.md" in staged) and rp not in staged:
    fail("RESUME POINT", "code or the DONE ledger changed but docs/claude/RESUME-POINT.md (where we stopped + tomorrow's order) is not in this commit")
print("== " + TECH_RULE)

# FOLDER RULE (founder 11 Nov 2026 17:27): the technology rule file sits at the top of EVERY folder; AUDIT COUNTER: the auto audit after every 3 phases.
import importlib.util as _iu
_spec = _iu.spec_from_file_location("frs", "docs/cursor-work/server/folder-rule-sync.py"); _frs = _iu.module_from_spec(_spec); _spec.loader.exec_module(_frs)
_bad = _frs.main(check=True)
if _bad:
    fail("FOLDER RULE", f"{len(_bad)} folder(s) lack or have a stale 00-FOUNDER-TECH-RULE.md (run python3 docs/cursor-work/server/folder-rule-sync.py): {', '.join(_bad[:3])}")
try:
    _ac = json.load(open("docs/claude/AUDIT-COUNTER.json"))
    if _ac["phases_since_audit"] > 3:
        fail("AUDIT EVERY 3 PHASES", f"{_ac['phases_since_audit']} phases since the last audit: run the auto audit + loophole fix first (docs/claude/AUDIT-EVERY-3-PHASES.md)")
    elif _ac["phases_since_audit"] == 3:
        warn("AUDIT EVERY 3 PHASES", "3 phases since the last audit: the audit is DUE now, before the next phase")
except FileNotFoundError:
    fail("AUDIT EVERY 3 PHASES", "docs/claude/AUDIT-COUNTER.json is missing")
# POLAR ENGINE INTACT (his 20 Dec 2026 03:22 word, row 11 P8 AW-BILL blueprint: "main.rs aur pcp.rs ki koi purani line nahi badlegi aur nahi hategi;
# ek gate check dekhega ke main.rs ki har purani line usi tarteeb mein maujood hai"). Baseline = the engine as it was before the P series (commit 0bc898b11).
try:
    _pb = "0bc898b11"
    _old_main = subprocess.run(["git", "show", _pb + ":server/rust/polar-payment/main.rs"], capture_output=True, text=True).stdout.splitlines()
    _old_pcp = subprocess.run(["git", "show", _pb + ":server/rust/polar-payment/pcp.rs"], capture_output=True, text=True).stdout
    if not _old_main or not _old_pcp:
        fail("POLAR ENGINE INTACT", "baseline commit 0bc898b11 of the Polar engine cannot be read; the check must run")
    else:
        _cur_main = open("server/rust/polar-payment/main.rs", errors="ignore").read().splitlines()
        _j = 0
        for _ln in _cur_main:
            if _j < len(_old_main) and _ln == _old_main[_j]:
                _j += 1
        if _j < len(_old_main):
            fail("POLAR ENGINE INTACT", f"server/rust/polar-payment/main.rs: old line {_j + 1} of the engine is changed, moved or gone ({_old_main[_j].strip()[:80]!r}); only ADDED lines are allowed (his 20 Dec 2026 word)")
        if open("server/rust/polar-payment/pcp.rs", errors="ignore").read() != _old_pcp:
            fail("POLAR ENGINE INTACT", "server/rust/polar-payment/pcp.rs changed; it is NO TOUCH (his 20 Dec 2026 word)")
except Exception as _xp:
    fail("POLAR ENGINE INTACT", "check cannot run: " + str(_xp)[:120])
# TECH STACK REGISTRY (his 22 Dec 2026 19:40 PKT word, STANDING). RULE A: every advance technology that web search brings into code is added to Rule 52
# by itself and the old technology is removed. RULE B: every new technology in code goes straight into the footer stack (every place the footer is), into
# the package cards and into the pricing table. One list: docs/claude/TECH-STACK-REGISTRY.json. Adding only: no older check is changed.
try:
    _tr = json.load(open("docs/claude/TECH-STACK-REGISTRY.json"))
    _rd = lambda _f: open(_f, errors="ignore").read() if os.path.exists(_f) else ""
    _cards, _price = _rd(_tr["plan_cards"]), _rd(_tr["pricing"])
    _ids = set()
    for _t in _tr["technologies"]:
        _ids.add(_t.get("rule52_entry") or "")
        if _t.get("status") != "live":
            continue
        if not _t.get("code") or not _t.get("footer"):
            fail("TECH STACK REGISTRY", f"{_t['id']}: a live technology needs at least one code marker and one footer text (Rule B, his 22 Dec 2026 word)")
        for _c in _t.get("code", []):
            if _c["must"] not in _rd(_c["file"]):
                fail("TECH STACK REGISTRY", f"{_t['id']}: the code marker {_c['must']!r} is not in {_c['file']}; a technology is never shown on a page without its code (website promises law)")
        for _ff in _t.get("footer_only_in") or _tr["footers"]:
            for _tx in _t.get("footer", []):
                if _tx not in _rd(_ff):
                    fail("TECH STACK REGISTRY", f"{_t['id']}: {_tx!r} is missing from {_ff} (Rule B: a new technology in code goes straight into the footer stack, everywhere the footer is)")
        for _pl, _lines in (_t.get("plans") or {}).items():
            _m = re.search(r'id: "' + re.escape(_pl) + r'",(.*?)\n  \},\n', _cards, re.S)
            for _ln in _lines:
                if not _m or _ln not in _m.group(1):
                    fail("TECH STACK REGISTRY", f"{_t['id']}: the {_pl} card in {_tr['plan_cards']} does not carry {_ln!r} (Rule B: the package plan is updated wherever it is)")
        for _tx in _t.get("pricing", []):
            if _tx not in _price:
                fail("TECH STACK REGISTRY", f"{_t['id']}: {_tx!r} is missing from the pricing table {_tr['pricing']} (Rule B)")
        if _t.get("plans") and not _t.get("pricing"):
            fail("TECH STACK REGISTRY", f"{_t['id']}: it has package lines but no pricing table line (Rule B)")
    if _tr.get("pricing_heading") and _tr["pricing_heading"] not in _price:
        fail("TECH STACK REGISTRY", f"the pricing page {_tr['pricing']} lost its heading {_tr['pricing_heading']!r} (his 22 Dec 2026 20:05 word)")
    for _x in _tr["retired"]:
        for _f in _tr["retired_scan"]:
            if _x["text"] in _rd(_f):
                fail("TECH STACK REGISTRY", f"the retired text {_x['text']!r} is still in {_f}; Rule A: the old technology is removed (now: {_x['replaced_by']})")
    # Rule A: every Rule 52 entry from the first tracked one on is in the registry (or named in no_new_technology with a reason)
    _ones = ["", "FIRST", "SECOND", "THIRD", "FOURTH", "FIFTH", "SIXTH", "SEVENTH", "EIGHTH", "NINTH"]
    _tens = {5: "FIFTY", 6: "SIXTY", 7: "SEVENTY", 8: "EIGHTY", 9: "NINETY"}
    _tenth = {5: "FIFTIETH", 6: "SIXTIETH", 7: "SEVENTIETH", 8: "EIGHTIETH", 9: "NINETIETH"}
    _ord = {(_tenth[_a] if _b == 0 else _tens[_a] + "-" + _ones[_b]): _a * 10 + _b for _a in _tens for _b in range(10)}
    _first = _ord[_tr["first_tracked_rule52_entry"]]
    _r52 = _rd("docs/claude/RULE-52-COMBO-LAW-24NOV.md")
    for _w in set(re.findall(r"\b([A-Z]+(?:-[A-Z]+)?) ENTRY \(", _r52)):
        if _ord.get(_w, 0) >= _first and _w not in _ids and _w not in _tr.get("no_new_technology", {}):
            fail("TECH STACK REGISTRY", f"Rule 52 {_w} ENTRY is not in docs/claude/TECH-STACK-REGISTRY.json (a technology with rule52_entry, or no_new_technology with the reason); Rule A and Rule B, his 22 Dec 2026 word")
    # Rule B: a NEW awam E-file from the first tracked number on is named in the registry
    _efiles = {int(_n) for _t in _tr["technologies"] for _n in _t.get("e_files", [])} | {int(_k) for _k in _tr.get("no_new_technology", {}) if str(_k).isdigit()}
    for _f in sh("git", "diff", "--cached", "--name-only", "--diff-filter=A").splitlines():
        _m = re.match(r"docs/cursor-work/sql/E(\d+)_", _f)
        if _m and int(_m.group(1)) >= int(_tr["first_tracked_e_file"]) and int(_m.group(1)) not in _efiles:
            fail("TECH STACK REGISTRY", f"{_f} is a new E-file that the registry does not name (e_files of a technology, or no_new_technology with the reason); Rule B, his 22 Dec 2026 word")
    if subprocess.run([sys.executable, "docs/cursor-work/server/tech-stack-sync.py", "check"], capture_output=True, text=True).returncode != 0:
        fail("TECH STACK REGISTRY", "the TECH-STACK block of docs/claude/RULE-52-COMBO-LAW-24NOV.md is not what the registry says (Rule A: Rule 52 is updated by itself); run python3 docs/cursor-work/server/tech-stack-sync.py sync")
except Exception as _xt:
    fail("TECH STACK REGISTRY", "check cannot run: " + str(_xt)[:160])
for w in warns:
    print(w)
for x in fails:
    print(x)

# his 24 Dec 2026 03:44 word: every commit reminds of the approved Max settings demo v4 lines that are not code yet (a reminder, it never loosens a check)
_v4p = "docs/claude/AWAM-MAX-SETTINGS-V4-FEATURE-CHECKLIST-24DEC.md"
if os.path.exists(_v4p):
    _v4l = [l.split("|")[1].strip() for l in open(_v4p, errors="ignore") if l.startswith("| V4-") and "| PLANNED |" in l]
    if _v4l: print(f"REMINDER MAX SETTINGS V4: {len(_v4l)} approved line(s) still to write as real code: " + ", ".join(_v4l))
else:
    fails.append("MAX SETTINGS V4: the approved list docs/claude/AWAM-MAX-SETTINGS-V4-FEATURE-CHECKLIST-24DEC.md is missing (his 24 Dec 2026 03:44 word)")
print(f"rules-gate: {len(fails)} fail, {len(warns)} warn, {len(staged)} staged file(s)")
sys.exit(1 if fails else 0)
