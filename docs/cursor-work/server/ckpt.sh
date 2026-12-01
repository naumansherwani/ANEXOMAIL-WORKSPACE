#!/usr/bin/env bash
# COMPACTION SAFETY (his 16 Nov 05:34 order). Writes docs/claude/state/WORKING-NOW.md = where Claude is RIGHT NOW, so a compaction mid-code loses nothing.
#   manual (Claude, before and during a code step):  bash docs/cursor-work/server/ckpt.sh "what I am doing" "the exact next step" ["his last word"]
#   automatic (PreCompact hook, no Claude needed):   bash docs/cursor-work/server/ckpt.sh --auto
# It records PKT time, the last 5 commits, every uncommitted file (git status), and keeps the last manual doing/next. SessionStart prints it first.
cd "${CLAUDE_PROJECT_DIR:-/home/claude/anexomail-workspace}" || exit 0
F=docs/claude/state/WORKING-NOW.md; mkdir -p docs/claude/state
NOW="$(TZ=Asia/Karachi date '+%d %b %Y %H:%M PKT')"
if [ "${1:-}" = "--auto" ]; then
  DOING="$(sed -n 's/^DOING: //p' $F 2>/dev/null | head -1)"; NEXT="$(sed -n 's/^NEXT STEP: //p' $F 2>/dev/null | head -1)"; WORD="$(sed -n 's/^HIS LAST WORD: //p' $F 2>/dev/null | head -1)"; WHY="auto snapshot before a compaction"
else DOING="${1:-}"; NEXT="${2:-}"; WORD="${3:-$(sed -n 's/^HIS LAST WORD: //p' $F 2>/dev/null | head -1)}"; WHY="manual checkpoint"; fi
{
echo "# WORKING NOW ($WHY, no time stamp: his order) - read this FIRST after a compaction; it is where the work stopped"
echo "LAW: BLUEPRINT SOURCE OF TRUTH (his 1 Dec 2026 18:11 PKT): the blueprint (docs/claude/BLUEPRINT-SOURCE-OF-TRUTH-LAW-01DEC.md, ALL-PHASES-IN-ORDER-24NOV.md REASON + PHASE CARD TABLE, ORDER-LOCK) wins over this file and CLAUDE.md; every phase row carries REASON, Rule 52 advance technology, web-research technology and FEATURES; gates BP-SOT-1..6. Read the blueprint row BEFORE saying what is next. SIDE RULE (his 1 Dec 19:02): every phase names its SIDE FOUNDER / AWAM / ADMIN DESK; a next-phase answer = ONE phase, side + id + reason + features + Rule 52 technology, nothing extra."
echo "LAW: GATE IS THE FINAL AUTHORITY (his 24 Nov 2026 09:29 PKT): a commit happens ONLY when rules-gate.py approves; never cheat or loosen a gate; docs/claude/GATE-FINAL-AUTHORITY-LAW-24NOV.md"
echo "LAW: RULE 52 COMBO (his 24 Nov 2026 11:11 PKT): RFC 9421 + IETF WIMSE HTTP-signature (S signed calls), RFC 7489 (M mail identity), OWASP Logging (L) in EVERY phase of founder, awam and Desk; contract line RULE 52 COMBO: S= M= L=; docs/claude/RULE-52-COMBO-LAW-24NOV.md"
echo "DOING: $DOING"
echo "NEXT STEP: $NEXT"
echo "HIS LAST WORD: $WORD"
echo "LATER (his 23 Nov 05:10, OVERVIEW-S4-LATER): Overview screen (his 22.jpg look) comes at the END, after 1o, 1a, phone/tablet test, Founder Escalation Inbox: docs/claude/anexomail-command-center/admin-desk/OVERVIEW-S4-PLAN-23NOV.md. Also FOUNDER-ESCALATION-INBOX after 1o."
echo "RULE: finish THIS step first (uncommitted files below are the half-done code), then commit with rec.sh. ONE phase, ONE command at a time."
echo; echo "## LIVE PORTS OF HIS SERVER (docs/claude/state/PORTS-LIVE.md, his fresh ss paste; update it whenever he pastes a new one)"; sed -n '2,3p;8,16p' docs/claude/state/PORTS-LIVE.md 2>/dev/null | cut -c1-240
echo; echo "## EDIT IN PROGRESS (docs/claude/state/EDIT-INTENT.md; empty = no edit was cut)"; cat docs/claude/state/EDIT-INTENT.md 2>/dev/null | head -20
echo; echo "## Q state"; python3 docs/cursor-work/server/qstate.py brief 2>/dev/null | head -8 | cut -c1-300
} > $F
# snapshot of every uncommitted file as a git object (tree untouched, never pushed): restore with git checkout refs/wip/last -- <file>

# ADMIN DESK WORKING-NOW (his 21 Nov 2026 10:04: "mujhe repo updated chahiye admin desk ke andar updated working now"): the same live pointer INSIDE the Desk folder, refreshed every time (and by the 2-minute loop); the root copy is synced in the same step.
DF=docs/claude/anexomail-command-center/admin-desk/state/WORKING-NOW.md; mkdir -p docs/claude/anexomail-command-center/admin-desk/state
# RULE BOOK (his 22 Nov 2026 07:21: "rule book admin desk main rakho, directly connected working now + blueprint"): the copy inside the Desk folder is rebuilt from the strict rules at the top of DESK-PHASES-22NOV.md on every checkpoint, so it can never drift.
RB=docs/claude/anexomail-command-center/admin-desk/RULE-BOOK.md
if [ -f "$RB" ] && [ -f docs/claude/anexomail-command-center/admin-desk/DESK-PHASES-22NOV.md ]; then
  { sed '/^## STRICT RULES/,$d' "$RB"; echo "## STRICT RULES (copy of DESK-PHASES-22NOV.md, top; rebuilt by ckpt.sh)"; grep -E '^[0-9]+\. ' docs/claude/anexomail-command-center/admin-desk/DESK-PHASES-22NOV.md; } > "$RB.new" && mv "$RB.new" "$RB"
fi
{
echo "# ADMIN DESK WORKING NOW ($WHY, no time stamp: his order) - read this FIRST for the Desk after a compaction"
echo "LAW: BLUEPRINT SOURCE OF TRUTH (his 1 Dec 2026 18:11 PKT): the blueprint (docs/claude/BLUEPRINT-SOURCE-OF-TRUTH-LAW-01DEC.md, ALL-PHASES-IN-ORDER-24NOV.md REASON + PHASE CARD TABLE, ORDER-LOCK) wins over this file and CLAUDE.md; every phase row carries REASON, Rule 52 advance technology, web-research technology and FEATURES; gates BP-SOT-1..6. Read the blueprint row BEFORE saying what is next. SIDE RULE (his 1 Dec 19:02): every phase names its SIDE FOUNDER / AWAM / ADMIN DESK; a next-phase answer = ONE phase, side + id + reason + features + Rule 52 technology, nothing extra."
echo "LAW: GATE IS THE FINAL AUTHORITY (his 24 Nov 2026 09:29 PKT): a commit happens ONLY when rules-gate.py approves; never cheat or loosen a gate; docs/claude/GATE-FINAL-AUTHORITY-LAW-24NOV.md"
echo "LAW: RULE 52 COMBO (his 24 Nov 2026 11:11 PKT): RFC 9421 + IETF WIMSE HTTP-signature (S signed calls), RFC 7489 (M mail identity), OWASP Logging (L) in EVERY phase of founder, awam and Desk; contract line RULE 52 COMBO: S= M= L=; docs/claude/RULE-52-COMBO-LAW-24NOV.md"
echo "DOING: $DOING"; echo "NEXT STEP: $NEXT"; echo "HIS LAST WORD: $WORD"
echo "LAWS: Desk isolation (never mix with founder/awam) / HTTP/1 + HTTP/2 BANNED, HTTP/3 only / Rule 52 kernel-verified calls / founder technology or MORE advanced / every phase row = feature + code + technology + HAAN / address him only as Aap, Roman Urdu short, end with Rule-70 table + 'Abhi code mein NAHI'."
echo "REMINDER (his 22 Nov 06:41): BEFORE EVERY DESK PHASE run rules-read.py + desk-phase-start.py <phase>, read this file and docs/claude/anexomail-command-center/admin-desk/DESK-PHASES-22NOV.md (strict rules + technology + features per phase). Technology listed = CODE. HTTP/1 + HTTP/2 never named."
echo "RULE BOOK: docs/claude/anexomail-command-center/admin-desk/RULE-BOOK.md (strict rules 1..N, rebuilt from DESK-PHASES-22NOV.md each checkpoint); blueprint: BLUEPRINT-ADMIN-DESK.md + DESK-PHASES-22NOV.md."; echo "FOLDER: canonical docs/claude/anexomail-command-center/admin-desk/ (edit here) + identical root copy admin-desk/ (python3 docs/cursor-work/server/desk-copy-sync.py sync)."
echo; echo "## RULE BOOK (strict rules, read before every phase)"; grep -E "^[0-9]+\. " docs/claude/anexomail-command-center/admin-desk/RULE-BOOK.md | cut -c1-210
echo; echo "## Phase table (docs/claude/anexomail-command-center/admin-desk/state/PHASES.md)"; sed -n '4,40p' docs/claude/anexomail-command-center/admin-desk/state/PHASES.md 2>/dev/null
echo; echo "## Desk ports on his server: TCP 127.0.0.1:4400 (loopback) + UDP 4400 (own HTTP/3, ufw open); public TCP 443 via founder SNI front -> awam-edge -> Caddy -> Desk; Desk cert copy /etc/anexomail/tls/desk (root only, systemd LoadCredential)"
echo; echo "## Gate rows (admin-desk/gates/DESK-FEATURES.json)"; python3 admin-desk/gates/desk_tech_gate.py 2>/dev/null | cut -c1-170 | head -14
} > $DF
python3 docs/cursor-work/server/desk-copy-sync.py sync >/dev/null 2>&1
echo "checkpoint written: $F"
