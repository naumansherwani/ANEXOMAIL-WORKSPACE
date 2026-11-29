# WORKING NOW (manual checkpoint, 30 Nov 2026 00:14 PKT) - read this FIRST after a compaction; it is where the work stopped
LAW: GATE IS THE FINAL AUTHORITY (his 24 Nov 2026 09:29 PKT): a commit happens ONLY when rules-gate.py approves; never cheat or loosen a gate; docs/claude/GATE-FINAL-AUTHORITY-LAW-24NOV.md
LAW: RULE 52 COMBO (his 24 Nov 2026 11:11 PKT): RFC 9421 + IETF WIMSE HTTP-signature (S signed calls), RFC 7489 (M mail identity), OWASP Logging (L) in EVERY phase of founder, awam and Desk; contract line RULE 52 COMBO: S= M= L=; docs/claude/RULE-52-COMBO-LAW-24NOV.md
DOING: B11 wired test and Rule 75: guard_message plus real PG16 wire test (cargo mailguard_wired pass: 4 messages clean/spoof/caution/suspicious, ledger 4, audit zero); AD42 proven on his server 11 of 11; Rule 75 in CLAUDE.md top, AGENTS.md, law doc, gate id WIRED-RULE, install-line.sh refuses without WIRED TEST (tested both ways); honest limit: no Desk mail door yet. TESTED: cargo test 232 pass true, wired test pass true, install-line refuse and allow OK true, gate pass
NEXT STEP: B11 wired + Rule 75
HIS LAST WORD: chrome live dekho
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
- 7c258392 30 Nov 00:05 T4I-5 AD36
- f99c79b9 29 Nov 23:56 T4I-5 AD36
- 211e9fa0 29 Nov 23:44 T4I-5 AD36
- 3d672ba2 29 Nov 23:39 T4I-5 AD36
- fad7a69e 29 Nov 23:39 T4I-5 AD36

## Uncommitted files (half-done work if any)
M  AGENTS.md
M  CLAUDE.md
M  admin-desk/ALL-PHASES-IN-ORDER-24NOV.md
M  admin-desk/NOW-LIST-23NOV.md
M  admin-desk/install-line.sh
M  admin-desk/server/src/mailguard.rs
D  admin-desk/state/INSTALL-PENDING.txt
M  docs/claude/DONE-DO-NOT-REPEAT.md
A  docs/claude/NO-PULL-WITHOUT-WIRED-REAL-TEST-LAW-30NOV.md
M  docs/claude/RESUME-POINT.md
M  docs/claude/TECH-LAW-GATE.json
M  docs/claude/anexomail-command-center/admin-desk/ALL-PHASES-IN-ORDER-24NOV.md
M  docs/claude/anexomail-command-center/admin-desk/NOW-LIST-23NOV.md
M  docs/claude/anexomail-command-center/admin-desk/install-line.sh
M  docs/claude/anexomail-command-center/admin-desk/server/src/mailguard.rs
D  docs/claude/anexomail-command-center/admin-desk/state/INSTALL-PENDING.txt
M  docs/claude/anexomail-command-center/admin-desk/state/WORKING-NOW.md
M  docs/claude/founder/PULL-COMMANDS.md
M  docs/claude/state/HEARTBEAT.json
MM docs/claude/state/WORKING-NOW.md
M  docs/claude/tech-contracts/CURRENT.md
M  docs/cursor-work/CLAUDE-CHAT-CONTEXT-WITH-FOUNDER-NAUMAN-SHERWANI.md
M  docs/cursor-work/DONE-DO-NOT-REPEAT.md
M  docs/cursor-work/founder/founder-commands.md
M  docs/cursor-work/server/DEPLOY-MANIFEST.txt
M  docs/cursor-work/server/PULL-COMMANDS.md
R  founder-web/dist/assets/index-CxwbwWfT.js -> founder-web/dist/assets/index-Dw7RQhoD.js
M  founder-web/dist/index.html
M  founder-web/src/system_brain.json
M  lanes/ALL-FILES.csv
M  lanes/docs.txt
M  lanes/founder.txt
M  lanes/shared.txt
M  lovable-gold/README.md

## EDIT IN PROGRESS (docs/claude/state/EDIT-INTENT.md; empty = no edit was cut)

## Uncommitted size
 founder-web/dist/index.html                        |  2 +-
 founder-web/src/system_brain.json                  |  6 +--
 lanes/ALL-FILES.csv                                |  5 +-
 lanes/docs.txt                                     |  2 +-
 lanes/founder.txt                                  |  2 +-
 lanes/shared.txt                                   |  1 -
 lovable-gold/README.md                             |  2 +-
 34 files changed, 231 insertions(+), 78 deletions(-)

## Q state
=== PHASE NOW (docs/claude/PHASE-NOW.md, open it first) ===
> ## >>> 20 Nov 2026 09:58 PKT QC4 plan vs code matched (table in docs/claude/QC4-PLAN-20NOV.md): feature 7 DONE end to end (not installed), feature 3 data DONE, pure logic for 3-6 DONE+tested, screens for 1,2,3,4,5,6 = QC4b NOT in code. <<<
> ## >>> 20 Nov 2026 09:12 PKT HIS QC4 FEATURE LIST (7 features, his paste 09:09) is now verbatim in docs/claude/QC4-PLAN-20NOV.md and founder-commands.md; QC4a done (not installed), QC4b screen next <<<
> ## >>> 20 Nov 2026 09:55 PKT QC4a = DONE, WRITTEN AND TESTED, NOT INSTALLED (20 Nov 2026 09:55 PKT): cargo whole suite 559 passed 0 failed 0 filtered out (was 558, +1 test for References + Reply-To), pure-TS tests 474 pass 0 fail (sandbox runner, not a runtime), tsc clean, vite build OK (index-BcA
> ## >>> 20 Nov 2026 09:34 PKT QC4 SPLIT: QC4a server+data (Rust References + Reply-To in the open summary, mail_api, pure TS done) then QC4b screen (inline panel, Reply/Reply all/Forward buttons+keys, fold chip, selection reply, forward); ONE install. Rust edit waits on
=== Q-SERIES HANDOFF (automatic, SessionStart hook). READ THIS FIRST, then work. ===
<!--QSTATE-->
## Q-SERIES STATE (generated from docs/claude/state/Q-STATE.jsonl by docs/cursor-work/server/qstate.py: do not edit by hand)
WIP snapshot: refs/wip/last (ae6ee9ccb9ee583b54e268dd9b991c2f6f289ec2)
