> ## >>> 2 Dec 2026 19:5x PKT BL-29CC1-D5 (SIDE: ADMIN DESK) REAL BRIDGE SCREEN WRITTEN + TESTED, NOT INSTALLED (his 19:33 order "yeh bridge ka UI codes real likho"): names Administrator + Executive Command (no "owner" in any screen text). SQL AD57 (fadm_bridge_screen read door with as-of history and one audit line per member per 10 minutes) + Rust bridge_screen.rs (route POST /desk/v1/bridge/screen, closed answer shape, cargo bridge_ tests 38 passed) + DeskBridge.tsx + desk_bridge_screen_pure.ts (config-driven tabs, filters, KPI cards, lease lengths, words; 12 unit tests) + Bridge module status LIVE + card id bridge (key 6); Desk tests 228 pass; sandbox render at 390 / 820 / 1280: no sideways scroll, no button under 44 px, word owner absent. Bundle built: desk-BccyC-tI.js. TESTED: sim-twice AD57 (twice-run, CHECK OK, selftest ALL RULES PASSED with audit, advisory lock, as-of, refusal test), cargo bridge_ tests passed, bun test src/desk 228 pass, sandbox render 390/820/1280 (no sideways scroll, no button under 44 px, word owner absent). Checklist D5-1..D5-22 (22 lines in CODE) + OPEN list: Check records button, sidebar badge, availability history, F4 founder page, live proof by his hand (key ceremony, touch, TEST- escalation). Demo v2 kept in the demo folder (D5-BRIDGE-DEMO-02DEC-v2.dc.html). NOT GREEN until his SQL + web installs and my live Chrome look. RULE 52 COMBO: S=yes M=N/A L=yes. TECH-LAW CHECKED. <<<

> ## >>> 2 Dec 2026 19:4x PKT BL-29CC1-D5 (SIDE: ADMIN DESK) HIS ORDER (19:33, STANDING, survives compaction): (1) NAMES, no "owner" in any UI: the human role is ADMINISTRATOR; the sending side of the bridge is EXECUTIVE COMMAND; the employee button is "Escalate to Executive Command"; screen title "Executive Command link". (2) The demo (international Zendesk/Salesforce level, artifact LGmUE9r9FUcXuARXo3rjXU, v2) is taken as APPROVED by his word "yeh bridge ka UI codes real likho"; demo gets the new name. (3) BUILD THE REAL Desk Bridge screen at /dashboard/bridge (status planned -> live in modules/company/bridge/meta.ts), ONE code for 390/820/1200+, role-aware (Agent read only; Administrator controls through the existing doors /desk/v1/bridge/lease/open|close|panic|status), FUTURE-PROOF: data-driven (tabs, filters, KPI cards, lease options, wording all come from ONE config + pure module so new lanes, roles, tabs, columns are added by config, not rewrite). (4) HOW AN EMPLOYEE USES THE OS (told to him 19:30): sign in by passkey, sees only his role screens; Cases with number + answer time; assign/hand-over + internal notes; "Escalate to Executive Command" arrives as a case with SLA; Bridge screen = read only status for agents. EACH EMPLOYEE HAS HIS OWN MAILBOX = LAST PHASE (Desk folder Mailboxes, MAILBOX-ROLES-PLAN-22NOV.md), not built yet. After BL-29CC1: the 26 other sidebar screens (his 19:01 order). RULE 52 COMBO: S=yes M=N/A L=yes. TECH-LAW CHECKED. <<<

# WORKING NOW (manual checkpoint, no time stamp: his order) - read this FIRST after a compaction; it is where the work stopped
LAW: BLUEPRINT SOURCE OF TRUTH (his 1 Dec 2026 18:11 PKT): the blueprint (docs/claude/BLUEPRINT-SOURCE-OF-TRUTH-LAW-01DEC.md, ALL-PHASES-IN-ORDER-24NOV.md REASON + PHASE CARD TABLE, ORDER-LOCK) wins over this file and CLAUDE.md; every phase row carries REASON, Rule 52 advance technology, web-research technology and FEATURES; gates BP-SOT-1..6. Read the blueprint row BEFORE saying what is next. SIDE RULE (his 1 Dec 19:02): every phase names its SIDE FOUNDER / AWAM / ADMIN DESK; a next-phase answer = ONE phase, side + id + reason + features + Rule 52 technology, nothing extra.
LAW: GATE IS THE FINAL AUTHORITY (his 24 Nov 2026 09:29 PKT): a commit happens ONLY when rules-gate.py approves; never cheat or loosen a gate; docs/claude/GATE-FINAL-AUTHORITY-LAW-24NOV.md
LAW: RULE 52 COMBO (his 24 Nov 2026 11:11 PKT): RFC 9421 + IETF WIMSE HTTP-signature (S signed calls), RFC 7489 (M mail identity), OWASP Logging (L) in EVERY phase of founder, awam and Desk; contract line RULE 52 COMBO: S= M= L=; docs/claude/RULE-52-COMBO-LAW-24NOV.md
DOING: BL-29CC1-D1 GREEN (AD53 CHECK 16 of 16)
NEXT STEP: BL-29CC1-F1 FOUNDER: research + contract + founder audit SQL, he says start
HIS LAST WORD: his AD53 paste
LATER (his 23 Nov 05:10, OVERVIEW-S4-LATER): Overview screen (his 22.jpg look) comes at the END, after 1o, 1a, phone/tablet test, Founder Escalation Inbox: docs/claude/anexomail-command-center/admin-desk/OVERVIEW-S4-PLAN-23NOV.md. Also FOUNDER-ESCALATION-INBOX after 1o.
RULE: finish THIS step first (uncommitted files below are the half-done code), then commit with rec.sh. ONE phase, ONE command at a time.

## LIVE PORTS OF HIS SERVER (docs/claude/state/PORTS-LIVE.md, his fresh ss paste; update it whenever he pastes a new one)
Source = HIS fresh paste: `ss -tulnp | head -40` and `ss -tlnp | grep anexomail-rust`, **20 Nov 2026 21:06 PKT** (real clock; re-pasted, same list as 03:30: nothing new listening; anexomail-rust pid 3902845, founder pid 4124221). Printed by
UPDATE RULE: every time he pastes a new `ss`, replace the table below + the date in the same step (rec.sh), and append one line to docs/claude/SERVER-PORTS-RED-LINE-08NOV.md. Never guess a port: no fresh paste = ask for a read-only command.

## HIS FRESH `ss -ulnp | head -60` PASTE 22 Nov 2026 21:20 PKT (real clock 20:59 PKT): UDP listeners = turnserver 3478/5349; anexomail-rust 3501 + 3443; founder-dns 53 (62.238.98.98 + IPv6); axon_core 9200/9300; caddy 18443; anexomail-desk 

## AWAM Rust engine = process `anexomail-rust` (pid 3145875 at 20 Nov 03:30)
| Proto | Address:Port | Meaning |
|---|---|---|
| TCP | 0.0.0.0:3200 | HTTP/RPC `/rpc/*` (behind Caddy) |
| TCP | 127.0.0.1:3500 / 3600 / 3601 | internal (local only) |
| UDP | *:3443 | WebTransport |

## EDIT IN PROGRESS (docs/claude/state/EDIT-INTENT.md; empty = no edit was cut)

## Q state
=== PHASE NOW (docs/claude/PHASE-NOW.md, open it first) ===
> ## >>> 20 Nov 2026 09:58 PKT QC4 plan vs code matched (table in docs/claude/QC4-PLAN-20NOV.md): feature 7 DONE end to end (not installed), feature 3 data DONE, pure logic for 3-6 DONE+tested, screens for 1,2,3,4,5,6 = QC4b NOT in code. <<<
> ## >>> 20 Nov 2026 09:12 PKT HIS QC4 FEATURE LIST (7 features, his paste 09:09) is now verbatim in docs/claude/QC4-PLAN-20NOV.md and founder-commands.md; QC4a done (not installed), QC4b screen next <<<
> ## >>> 20 Nov 2026 09:55 PKT QC4a = DONE, WRITTEN AND TESTED, NOT INSTALLED (20 Nov 2026 09:55 PKT): cargo whole suite 559 passed 0 failed 0 filtered out (was 558, +1 test for References + Reply-To), pure-TS tests 474 pass 0 fail (sandbox runner, not a runtime), tsc clean, vite build OK (index-BcA
> ## >>> 20 Nov 2026 09:34 PKT QC4 SPLIT: QC4a server+data (Rust References + Reply-To in the open summary, mail_api, pure TS done) then QC4b screen (inline panel, Reply/Reply all/Forward buttons+keys, fold chip, selection reply, forward); ONE install. Rust edit waits on
=== Q-SERIES HANDOFF (automatic, SessionStart hook). READ THIS FIRST, then work. ===
<!--QSTATE-->
## Q-SERIES STATE (generated from docs/claude/state/Q-STATE.jsonl by docs/cursor-work/server/qstate.py: do not edit by hand)
