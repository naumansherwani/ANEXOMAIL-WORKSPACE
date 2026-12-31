#!/usr/bin/env bash
# TECH FIRST (his 25 Dec 2026 01:30 PKT word, STANDING FOREVER): "FOOTER KI TECHNOLOGY KO KHUDA KE BAAD MAAN LE ... COMPACT KE BAAD CLAUDE SEEDHA
# TECHNOLOGY RULES READ KARAY SARAY RULES READ KARAY". Runs by itself (SessionStart hook: startup, resume, compact, clear) BEFORE Claude does anything.
# 1) prints the awam footer technology WORD FOR WORD from src/components/site/SiteFooter.tsx (the promise to the awam, after God the most important),
# 2) the WebTransport-first law and the transport road law, 3) then EVERY rule through rules-read.py (which writes the receipt the gate demands).
cd "${CLAUDE_PROJECT_DIR:-/home/claude/anexomail-workspace}" 2>/dev/null || cd /home/claude/anexomail-workspace || exit 0
[ -f src/components/site/SiteFooter.tsx ] || cd /home/claude/anexomail-workspace || exit 0
# GATE LOCK: git itself asks the gate before every commit, whoever makes it
git config core.hooksPath .githooks
# his 30 Dec 2026 20:11 law: after a compaction straight to the point of the last code, and the core rules without which no commit happens
echo "################################################################################"
cat docs/claude/state/LAST-CODE.md 2>/dev/null
echo "## CORE RULES (docs/claude/CORE-RULES.json, held by the gate; no commit without them):"
python3 -c 'import json;[print("  "+r["id"]+" "+r["rule"]) for r in json.load(open("docs/claude/CORE-RULES.json"))["rules"]]' 2>/dev/null
echo "################################################################################"
echo "## KHUDA KE BAAD SAB SE ZAROORI: AWAM KA VAADA = FOOTER KI TECHNOLOGY (word for word, from SiteFooter.tsx)"
echo "## Every code, every reply, every record follows THIS. A line here that is not in code = an open promise, never GREEN."
echo "################################################################################"
python3 - <<'P'
import re
s = open("src/components/site/SiteFooter.tsx", errors="ignore").read()
blk = s[s.find("const stack = ["):]
blk = blk[:blk.find("];") + 2]
for where, what in re.findall(r'where:\s*"([^"]+)",\s*what:\s*"([^"]+)"', blk, re.S):
    print(f"  {where:<24} | {what}")
P
echo "################################################################################"
echo "## WEBTRANSPORT FIRST IN EVERY WORD (his 25 Dec 01:18): THE SYSTEM IS WEBTRANSPORT."
echo "##   Road = WebTransport primary, HTTP/3 fallback (SQL E275 rank 1 and 2, SQL E276 footer line 2). HTTP/2 only where UDP is blocked."
echo "##   Rust + Tokio + Axum = only the ENGINE. WRITE: 'X WebTransport primary, HTTP/3 fallback par hai; engine Rust + Tokio + Axum'. NEVER: 'X Rust par hai'."
echo "## SQL: E275 never edited; next free E-file from docs/cursor-work/sql; world-advanced level only (SQL-SUPER-ADVANCE-LAW-12DEC.md)."
echo "## The gate refuses every commit without a fresh rules-read receipt that carries this law and this footer."
python3 docs/cursor-work/server/footer-truth.py 2>&1 | cut -c1-400
python3 - <<'K'
import json, re
t = open("docs/claude/K11-1-ATTACHMENT-ROAD-FEATURE-CHECKLIST-25DEC.md", errors="ignore").read()
g = {c["id"]: c for c in json.load(open("docs/claude/TECH-LAW-GATE.json"))["checks"]}
ids = json.load(open("docs/claude/state/K11-1-ATT-IDS.json"))["ids"]
op = [i.rsplit("-", 1)[1] for i in ids if g.get(i, {}).get("status") != "ok"]
print(f"## K11.1 ATTACHMENT ROAD (his 25 Dec 05:50 word, docs/claude/K11-1-ATTACHMENT-ROAD-FEATURE-CHECKLIST-25DEC.md): {len(ids) - len(op)} of {len(ids)} lines in code; open ATT-" + ", ATT-".join(op))
K
echo "################################################################################"
echo
python3 docs/cursor-work/server/rules-read.py 2>&1
