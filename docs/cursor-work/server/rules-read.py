#!/usr/bin/env python3
"""RULES-READ RECEIPT (founder 11 Nov 2026 22:05: "compact ke baad rules nahi padhay ga to gate fail hoga").
Run this FIRST after every compaction / new chat / every 2 hours. It PRINTS the rules the commit gate stands on (so they are in Claude's context) and writes
.git/rules-read-receipt.json. rules-gate.py --staged FAILS the commit when the receipt is missing, older than 2 hours, or the protocol / contract / gate files changed since it was written."""
import hashlib, json, os, re, sys, time
FILES = ["docs/claude/UNIVERSAL-LAW-TOP-02DEC.md", "docs/claude/HANDOFF-LIVE.md", "docs/claude/RESUME-POINT.md", "docs/claude/TECH-FIRST-PROTOCOL.md", "docs/claude/tech-contracts/CURRENT.md", "docs/claude/TECH-LAW-GATE.json"]
RECEIPT = ".git/rules-read-receipt.json"
def sha(p): return hashlib.sha256(open(p, "rb").read()).hexdigest() if os.path.exists(p) else ""
def head(p, a, b):
    L = open(p, errors="ignore").read().split("\n"); print(f"\n##### {p} (lines {a}-{b})"); print("\n".join(x[:330] for x in L[a:b]))
if __name__ == "__main__":
    # his 24 Dec 2026 03:44 word: the approved Max settings demo v4 is remembered on every run until every line is code
    _v4 = "docs/claude/AWAM-MAX-SETTINGS-V4-FEATURE-CHECKLIST-24DEC.md"
    _left = [l for l in open(_v4, errors="ignore").read().split("\n") if l.startswith("| V4-") and "| PLANNED |" in l] if __import__("os").path.exists(_v4) else []
    print(f"MAX SETTINGS V4 (approved demo, {_v4}): {len(_left)} line(s) still to write as REAL CODE" + ("" if not _left else ":\n  " + "\n  ".join(x[:120] for x in _left)))
    print("RULE 52 AUTO-RESEARCH LAW (HIS HEART, 5 Dec 2026, STANDING FOREVER, AWAM + FOUNDER + HUB): every advance technology a web search finds goes AUTOMATICALLY, same step, into Rule 52 (docs/claude/RULE-52-COMBO-LAW-24NOV.md) + the phase FEATURE-CHECKLIST + the blueprint row, then real code checked by the gate. docs/claude/RULE-52-AUTO-RESEARCH-LAW-05DEC.md\n")
    print("RULE 52 APPLY AT ONCE (his 6 Dec 2026 goal, STANDING FOREVER, one goal for AWAM + FOUNDER + HUB): what a web search finds is APPLIED AT ONCE in REAL CODE in the same piece of work, never left as words. Every new Rule 52 ENTRY says WHERE IT BECAME CODE: with a gate id found in a code file, or NOT APPLIED, TOLD TO HIM: with the reason; the commit gate rule RULE 52 APPLY AT ONCE refuses anything else.\n")
    print("=" * 78 + "\nWEBTRANSPORT FIRST IN EVERY WORD (his 25 Dec 2026 01:18 word, STANDING FOREVER, READ BEFORE ANY REPLY):\n  THE SYSTEM IS WEBTRANSPORT. Road = WebTransport primary, HTTP/3 fallback (SQL E275 rank 1 and 2, SQL E276 footer line 2).\n  HTTP/2 only where UDP is blocked, never on a screen. Rust + Tokio + Axum = the ENGINE that serves the road, never named as the road.\n  WRITE: 'X ab WebTransport primary, HTTP/3 fallback par hai; engine Rust + Tokio + Axum.'  NEVER: 'X Rust par hai'.\n  The gate (WEBTRANSPORT FIRST + RULES NOT READ) refuses every commit whose record breaks this, and every commit without this receipt.\n" + "=" * 78)
    print("TRANSPORT ROAD LAW (his 24 Dec 2026 20:08 word, AWAM, STANDING FOREVER): WebTransport PRIMARY for the signed-in site; HTTP/3 fallback when WebTransport is missing; HTTP/2 ONLY where UDP is blocked (some countries, strict office networks); TLS 1.3 + AES-256-GCM + X25519MLKEM768 first + the Rust WASM kernel check on EVERY road, always; HTTP/2 never on the footer, pricing or a screen; Desk stays HTTP/3 only. In the database: SQL E275 (never edited; a new technology = a new E-file E276+ through transport_road_add275). docs/claude/AWAM-TRANSPORT-ROAD-LAW-24DEC.md\n")
    print("FOUNDER TECHNOLOGY LAW (CLAUDE.md line 18): Rust WASM kernel, Rust Tokio/Axum, WebTransport/QUIC, HTTP/3 primary (H2/H1 fallback only), MoQ, React 19, TS, TanStack Start+Router, Vite 8, Tailwind 4, Radix/shadcn, Framer, GSAP, Three.js, Postgres RLS, Hetzner Storage Box, ClamAV, X25519MLKEM768, AES-256-GCM, ML-DSA hybrid, OpenPGP PQC. NEVER OLDER. A LISTED ITEM MISSING FROM CODE = OPEN GAP = NEVER GREEN = GATE FAILS.")
    head("docs/claude/TECH-FIRST-PROTOCOL.md", 0, 22)
    t = open("docs/claude/RESUME-POINT.md", errors="ignore").read().split("\n")
    i = next((k for k, l in enumerate(t) if "STATE AT" in l and l.startswith("##")), 0); print("\n##### RESUME-POINT state block"); print("\n".join(x[:300] for x in t[i:i + 8]))
    head("docs/claude/tech-contracts/CURRENT.md", 0, 20)
    print("\n##### PHASE NOW (ONE phase, read first: docs/claude/PHASE-NOW.md)"); print(open("docs/claude/PHASE-NOW.md", errors="ignore").read()[:5000])
    print("\n##### HANDOFF LIVE (current step + his standing rules + tools; docs/claude/HANDOFF-LIVE.md)"); print(open("docs/claude/HANDOFF-LIVE.md", errors="ignore").read()[:7000])
    print("\n##### FEATURES NOT WRITTEN YET (docs/claude/features/*.json, auto-checked against the repo; docs/claude/FEATURES-LIVE.md)")
    import subprocess as _s; print(_s.run(["python3", "docs/cursor-work/server/features.py", "show"], capture_output=True, text=True).stdout[:6000])
    print("\n##### SQL SCHEMA-FIRST LAW (his 20 Nov 2026): read the PREVIOUS schema first, put it in front of you, then write new SQL on top of it (founder AND awam): docs/claude/SQL-SCHEMA-FIRST-LAW-20NOV.md")
    print("\n##### LIVE PORTS OF HIS SERVER (docs/claude/state/PORTS-LIVE.md = his fresh ss paste; PORT RED LINE)"); print(open("docs/claude/state/PORTS-LIVE.md", errors="ignore").read()[:2600])
    print("\n##### OPEN / OVERDUE technologies (TECH-LAW-GATE.json)")
    for c in json.load(open("docs/claude/TECH-LAW-GATE.json"))["checks"]:
        if c["status"] == "open": print(f'  OPEN {c["id"]}: fails from {c.get("fail_after", "?")} - {c["why"][:140]}')
    print("\n##### BLUEPRINT TECH LAW header"); b = open("docs/claude/BLUEPRINT-ABC-01NOV.md", errors="ignore").read().split("\n")
    for l in b:
        if l.startswith("> **TECH LAW"): print(l[:700]); break
    print("\n##### ADMIN DESK (his 22 Nov 06:41: read before EVERY Desk phase)"); import subprocess as _d; print(_d.run(["python3", "docs/cursor-work/server/desk-phase-start.py"], capture_output=True, text=True).stdout[:7000])
    json.dump({"time": time.time(), "webtransport_law": sha("docs/claude/REPLY-DETAIL-SUMMARY-LAW-23DEC.md"), "footer_stack": sha("src/components/site/SiteFooter.tsx"), "hashes": {f: sha(f) for f in FILES}}, open(RECEIPT, "w"))
    print("\nRECEIPT WRITTEN (valid 2 h, until a rule/contract/gate file changes). Now work: contract first, code second, GREEN only with proof.")
