# WORKING NOW (manual checkpoint, no time stamp: his order) - read this FIRST after a compaction; it is where the work stopped
LAW: GATE IS THE FINAL AUTHORITY (his 24 Nov 2026 09:29 PKT): a commit happens ONLY when rules-gate.py approves; never cheat or loosen a gate; docs/claude/GATE-FINAL-AUTHORITY-LAW-24NOV.md
LAW: RULE 52 COMBO (his 24 Nov 2026 11:11 PKT): RFC 9421 + IETF WIMSE HTTP-signature (S signed calls), RFC 7489 (M mail identity), OWASP Logging (L) in EVERY phase of founder, awam and Desk; contract line RULE 52 COMBO: S= M= L=; docs/claude/RULE-52-COMBO-LAW-24NOV.md
DOING: FH-1 UI written + built + unit-tested (5/5): founder-web/src/heartbeat/*, mounted in SystemMap + top bar dot; committing
NEXT STEP: Gate, commit Phase FH; his sql-run E208 question (ledger grep) then web install in a separate reply; my live look at 390/820/1200; probes tls/mail/clamav/ledger still open
HIS LAST WORD: ADMIN DESK SECURITY INTACT (15 files checked), UI PHASE AJJ KA KAAM SHURU KERO, WORKING NOW CLAUDE MD UPDATE KERO (1 Dec 11:42)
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

## Last 5 commits
- 46b3f03b B12: FV-17 WKD closed, Desk wkd process already serves the directory (his Caddy paste)
- 967f66b5 B12 plan: Security health card dropped by his word (not B12); B12 goal written in the plan
- c22384b1 B12 final order = his 03:26 order (steps 1..8); plan file, gate FV-ORDER, WORKING-NOW aligned
- c9693b3e B12 FINAL PLAN: done list (do not touch), strict phases P1..P7, pointers in CLAUDE.md, WORKING-NOW, blueprint, gate FV-ORDER, E208 in sql index
- 73c0a35b B12 audit: deep SQL comparison Desk AD35/AD45-AD51 against founder E203-E207

## Uncommitted files (half-done work if any)
 M docs/claude/anexomail-command-center/admin-desk/state/WORKING-NOW.md
 M docs/claude/state/WORKING-NOW.md
D  founder-web/dist/assets/index-BpNSU_jm.css
A  founder-web/dist/assets/index-ClxHB8lS.css
R  founder-web/dist/assets/index-B7dK5iwI.js -> founder-web/dist/assets/index-DQw_rhef.js
M  founder-web/dist/index.html
M  founder-web/src/App.tsx
M  founder-web/src/SystemMap.tsx
A  founder-web/src/heartbeat/FounderHeartbeat.tsx
A  founder-web/src/heartbeat/founder_heartbeat.css
A  founder-web/src/heartbeat/heartbeat_api.ts
A  founder-web/src/heartbeat/heartbeat_pure.test.ts
A  founder-web/src/heartbeat/heartbeat_pure.ts

## EDIT IN PROGRESS (docs/claude/state/EDIT-INTENT.md; empty = no edit was cut)

## Uncommitted size
 founder-web/src/App.tsx                            |   3 +-
 founder-web/src/SystemMap.tsx                      |   2 +
 founder-web/src/heartbeat/FounderHeartbeat.tsx     |  34 ++++++
 founder-web/src/heartbeat/founder_heartbeat.css    |   4 +
 founder-web/src/heartbeat/heartbeat_api.ts         |  11 ++
 founder-web/src/heartbeat/heartbeat_pure.test.ts   |  22 ++++
 founder-web/src/heartbeat/heartbeat_pure.ts        |  34 ++++++
 13 files changed, 195 insertions(+), 88 deletions(-)

## Q state
=== PHASE NOW (docs/claude/PHASE-NOW.md, open it first) ===
> ## >>> 20 Nov 2026 09:58 PKT QC4 plan vs code matched (table in docs/claude/QC4-PLAN-20NOV.md): feature 7 DONE end to end (not installed), feature 3 data DONE, pure logic for 3-6 DONE+tested, screens for 1,2,3,4,5,6 = QC4b NOT in code. <<<
> ## >>> 20 Nov 2026 09:12 PKT HIS QC4 FEATURE LIST (7 features, his paste 09:09) is now verbatim in docs/claude/QC4-PLAN-20NOV.md and founder-commands.md; QC4a done (not installed), QC4b screen next <<<
> ## >>> 20 Nov 2026 09:55 PKT QC4a = DONE, WRITTEN AND TESTED, NOT INSTALLED (20 Nov 2026 09:55 PKT): cargo whole suite 559 passed 0 failed 0 filtered out (was 558, +1 test for References + Reply-To), pure-TS tests 474 pass 0 fail (sandbox runner, not a runtime), tsc clean, vite build OK (index-BcA
> ## >>> 20 Nov 2026 09:34 PKT QC4 SPLIT: QC4a server+data (Rust References + Reply-To in the open summary, mail_api, pure TS done) then QC4b screen (inline panel, Reply/Reply all/Forward buttons+keys, fold chip, selection reply, forward); ONE install. Rust edit waits on
=== Q-SERIES HANDOFF (automatic, SessionStart hook). READ THIS FIRST, then work. ===
<!--QSTATE-->
## Q-SERIES STATE (generated from docs/claude/state/Q-STATE.jsonl by docs/cursor-work/server/qstate.py: do not edit by hand)
WIP snapshot: refs/wip/last (4595d5a3d84a870e65bfa06b452e2e954aede403)
