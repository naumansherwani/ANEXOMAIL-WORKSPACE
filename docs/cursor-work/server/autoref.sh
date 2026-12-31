#!/usr/bin/env bash
# AUTO REFRESH every 5 minutes (his 17 Nov 01:43 order): keeps WORKING-NOW.md + the rules receipt fresh and reminds Claude of the technology law, the next step and how to address him.
#   hook (UserPromptSubmit, every message):  bash docs/cursor-work/server/autoref.sh --remind     (refreshes only if the file is older than 5 min, prints a short reminder into Claude's context)
#   loop (background in a session):          bash docs/cursor-work/server/autoref.sh --loop       (every 300 s)
cd "${CLAUDE_PROJECT_DIR:-/home/claude/anexomail-workspace}" || exit 0
F=docs/claude/state/WORKING-NOW.md; L=docs/claude/state/LIVE-5MIN.txt   # L is git-ignored: the 5-min stamp never dirties the repo; F is committed by rec.sh/ckpt.sh at each step
refresh() {
  local age=999999; [ -f "$L" ] && age=$(( $(date +%s) - $(stat -c %Y "$L") ))
  if [ "$age" -ge 300 ] || [ "${1:-}" = "force" ]; then { echo "5-min stamp $(TZ=Asia/Karachi date '+%d %b %Y %H:%M:%S PKT')"; git log -1 --format='last commit %h %s' 2>/dev/null; python3 docs/cursor-work/server/qstate.py brief 2>/dev/null | grep -m1 "^NOW:" | cut -c1-300; } > "$L"; python3 docs/cursor-work/server/rules-read.py >/dev/null 2>&1; fi
}
remind() {
  echo "##### AUTO REMINDER $(TZ=Asia/Karachi date '+%d %b %H:%M PKT') (refreshed every 5 min): address him ONLY as Aap / Nauman bhai (never tum). Roman Urdu short, ONE server command one line, end with Rule-70 table + 'Abhi code mein NAHI'."
  echo "FOOTER = AWAM KA VAADA (khuda ke baad sab se zaroori): $(grep -o 'Backend Engine", what: "[^"]*' src/components/site/SiteFooter.tsx | sed 's/.*what: "//'). SYSTEM IS WEBTRANSPORT: WebTransport primary, HTTP/3 fallback; Rust + Tokio + Axum only the engine, never 'X Rust par hai'. Full footer + every rule: bash docs/cursor-work/server/tech-first.sh"
  sed -n 's/^DOING: /DOING: /p;s/^NEXT STEP: /NEXT STEP: /p' "$F" 2>/dev/null | head -2 | cut -c1-400
  python3 docs/cursor-work/server/qstate.py brief 2>/dev/null | grep -m1 "^NOW:" | cut -c1-300
  grep -hE "^(LAST CODE|NEXT CODE|WAITS FOR HIM):" docs/claude/state/LAST-CODE.md 2>/dev/null | cut -c1-420
  echo "CARD LIVE LAW (his 30 Dec 2026 20:11): a feature goes on a card or into Feature Matrix by Plan only after it was seen working live (LIVE-FEATURE-PROOF.json); a card only what sets us apart, never crowded; every Coming soon is built and seen live; no new one."
  echo "PULL COMMAND ONCE (his 25 Dec 2026 09:28 + 27 Dec 23:46): every server command is written ONCE, ONLY in the install list at the end, never in the body; when the install lines are listed, NOTHING is repeated at the end; when nothing is to be installed, NO command and NO install line at all (his 10:38 and 19:14). No AI word in awam replies (his 19:14). STRICT K ORDER: the next K step only after the one before is GREEN."
  echo "EVERY REPLY AFTER A COMMIT (his 26 Dec 2026 04:04, in anger): a DETAILED SUMMARY plus three tables in full: (1) the P SERIES BLUEPRINT with its six columns (Phase, Kaam, Haalat, GREEN hissa, Kya baqi hai, Loophole aur hone wala kaam) for P1..P12 from docs/claude/AWAM-PHASE-STATUS-TABLE-22DEC.md, (2) the PACKAGE TABLE under its road heading 'WebTransport primary, HTTP/3 fallback' (python3 docs/cursor-work/server/package-table.py), (3) the AWAM BLUEPRINT IMPLEMENTATION ORDER rows of the work in hand. Never a short P-series line in place of the table."
  echo "FULL P SERIES (his 26 Dec 2026 07:40): the P SERIES table in every reply is the WHOLE table with every sub-row: P7.1..P7.6, K11.1 with its V14 lines, P7-AUTH, P9.1..P9.4 and the K rows; never only P1..P12."
  echo "P SERIES SHAPE (his 27 Dec 2026 21:11): six columns Phase | Kaam | Haalat | GREEN hissa | Kya baqi hai | Loophole aur hone wala kaam; rows P1..P12 with P7.1..P7.6, K11.1, P7-AUTH, P9.1..P9.4, K3, K4, K5, K11.2, K11.3"
  echo "P SERIES REPLY TABLE (his 26 Dec 2026 08:08): docs/claude/AWAM-P-SERIES-REPLY-TABLE-26DEC.md in full, updated, in every reply until all GREEN. LOOPHOLES (his 08:08): hunt them every step and fix at the root (SQL, Rust, web)."
echo "SERVER = REPO MATCH (his 27 Dec 2026 22:23 law): every install line shows == BRAIN MATCH; never call server and repo matched while diff or missing is above 0"
  echo "WAITING ON OUTSIDE (his 27 Dec 2026 21:53): K2-18, K2-19, K2-22, K2-23 and S6 are reminders, never blockers: docs/claude/AWAM-WAITING-ON-OUTSIDE-REMINDERS-27DEC.md"
echo "LOVABLE FEATURES (his 28 Dec 07:41): every summary says LOVABLE FEATURES (what Lovable did, kept), NEW ADDED (added on top), WEB SEARCH (read and applied)."
echo "LOVABLE AND LOOPHOLES MEANING (his 28 Dec 10:50): LOVABLE FEATURES = the real features of the Lovable code vs the advanced code (good idea kept), never a normal thing; LOOPHOLES = hidden faults that could break the site or let a hacker in, said simply: pehle yeh masla tha, ab theek hai."
echo "INSTALL AT THE VERY BOTTOM (his 28 Dec 07:32): the install lines are the last thing of every reply; questions and next steps go above the closing block."
echo "INSTALL LINES (his 28 Dec 07:23): name each line only Awam WEB install, Founder install, Hub WEB install or SQL install; never root or khirki. LOVABLE GOLD: read every feature and advance it with web search into the live code."
echo "K11.3 SUB-PHASE TABLE (his 28 Dec 2026 07:07): every reply carries Sub-phase | Kaam | Ginti | Haalat for K11.3.A..E until K11.3 is GREEN; Lovable gold codes stay intact."
echo "IMPLEMENTATION ORDER AS A TABLE (his 28 Dec 2026 06:21, in anger): the AWAM BLUEPRINT IMPLEMENTATION ORDER is always a table No. | Kaam | Haalat, never bullet points."
echo "FIXED CLOSING BLOCK (his 27 Dec 2026 21:29, word for word, never reworded): RESUME POINT, WORKING-NOW, CLAUDE.md, package table aur awam blueprint update ho gaye hain. / FOOTER-TRUTH line / RULE 52 COMBO: S=yes M=N/A L=yes. / Open list: docs/claude/AWAM-ALL-REMAINING-ONE-LIST-25DEC.md / install lines with: Install ke baad output bhej dein, phir main live Chrome dekh kar GREEN karunga. NEVER end with Kya Aap ... paste karenge?"
  echo "Read order after compaction: WORKING-NOW.md, RESUME-POINT.md, tech-contracts/CURRENT.md. Commit only via rec.sh."
}
case "${1:-}" in
  --loop) while true; do refresh force; sleep 300; done ;;
  --remind) refresh; remind ;;
  *) refresh force; echo "refreshed $F" ;;
esac
echo "WORK RECEIPT (his 30 Dec 2026 21:06 law): BEFORE code: plan, checklist, web search. AFTER code: attack it like a hacker, at least 3 tries, fix, then docs/claude/state/COMMIT-RECEIPT.json. No receipt, no commit."
echo "REPO = SERVER MATCH LINE (his 28 Dec 12:39 law): every install list ends with the read-only line: bash <(git -C /opt/anexomail-web show origin/main:docs/cursor-work/server/repo-server-match.sh)"
echo "SEND AT ONCE (his 1 Jan 2027 00:44 lock): a whole piece committed on main is sent in the chat at once with its ONE install line, then docs/claude/state/SENT-TO-HIM.json; before it audit and attack."
echo "DEMO LINK (his 29 Dec 2026 06:30 law): every reply about a demo carries its link. TABLE = SOURCE OF TRUTH: the package cards in src/lib/plans.ts; the Business demo is matched with them word for word by the gate."
