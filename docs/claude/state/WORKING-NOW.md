# WORKING NOW (manual checkpoint, 29 Nov 2026 18:11 PKT) - read this FIRST after a compaction; it is where the work stopped
LAW: GATE IS THE FINAL AUTHORITY (his 24 Nov 2026 09:29 PKT): a commit happens ONLY when rules-gate.py approves; never cheat or loosen a gate; docs/claude/GATE-FINAL-AUTHORITY-LAW-24NOV.md
LAW: RULE 52 COMBO (his 24 Nov 2026 11:11 PKT): RFC 9421 + IETF WIMSE HTTP-signature (S signed calls), RFC 7489 (M mail identity), OWASP Logging (L) in EVERY phase of founder, awam and Desk; contract line RULE 52 COMBO: S= M= L=; docs/claude/RULE-52-COMBO-LAW-24NOV.md
DOING: Admin Desk folder moved INTO anexomail-command-center (Claude -> ANEXOMAIL Command Center -> Admin Desk); every path updated
NEXT STEP: T6 consent bound to case + company
HIS LAST WORD: chrome live dekho
LATER (his 23 Nov 05:10, OVERVIEW-S4-LATER): Overview screen (his 22.jpg look) comes at the END, after 1o, 1a, phone/tablet test, Founder Escalation Inbox: docs/claude/anexomail-command-center/admin-desk/OVERVIEW-S4-PLAN-23NOV.md. Also FOUNDER-ESCALATION-INBOX after 1o.
RULE: finish THIS step first (uncommitted files below are the half-done code), then commit with rec.sh. ONE phase, ONE command at a time.

## LIVE PORTS OF HIS SERVER (docs/claude/state/PORTS-LIVE.md, his fresh ss paste; update it whenever he pastes a new one)
Source = HIS fresh paste: `ss -tulnp | head -40` and `ss -tlnp | grep anexomail-rust`, **20 Nov 2026 21:06 PKT** (real clock; re-pasted, same list as 03:30: nothing new listening; anexomail-rust pid 3902845, founder pid 4124221). Printed by
UPDATE RULE: every time he pastes a new `ss`, replace the table below + the date in the same step (rec.sh), and append one line to docs/claude/SERVER-PORTS-RED-LINE-08NOV.md. Never guess a port: no fresh paste = ask for a read-only command.
## AWAM Rust engine = process `anexomail-rust` (pid 3145875 at 20 Nov 03:30)
| Proto | Address:Port | Meaning |
|---|---|---|
| TCP | 0.0.0.0:3200 | HTTP/RPC `/rpc/*` (behind Caddy) |
| TCP | 127.0.0.1:3500 / 3600 / 3601 | internal (local only) |
| UDP | *:3443 | WebTransport |
| UDP | 0.0.0.0:3501 | awam Rust UDP (internal channel) |

## RESERVED BY HIS WORD 21 Nov 2026 07:5x PKT: TCP 127.0.0.1:4400 = ADMIN DESK (own Rust process `anexomail-desk`, loopback only; Caddy has the admindesk block since 21 Nov 07:51 PKT: reverse_proxy 127.0.0.1:4400, validated + reloaded; noth

## Last 5 commits
- 31bea71f 29 Nov 18:10 ledger line bcd4f753
- bcd4f753 29 Nov 18:10 T4I-5 AD36
- b769b005 29 Nov 18:07 ledger line 31c48430
- 31c48430 29 Nov 18:07 T4I-5 AD36
- f8994f4a 29 Nov 17:58 ledger line 0d414d46

## Uncommitted files (half-done work if any)
M  CLAUDE.md
M  DESK-D-SERIES-BLUEPRINT-22NOV.md
R  docs/claude/admin-desk/00-FOUNDER-TECH-RULE.md -> admin-desk/00-FOUNDER-TECH-RULE-CC.md
M  admin-desk/AFTER-COMPACTION-POINTS-23NOV.md
M  admin-desk/ALL-PHASES-IN-ORDER-24NOV.md
M  admin-desk/BILLIONAIRE-SETUP-LIST-23NOV.md
M  admin-desk/BLUEPRINT-ADMIN-DESK.md
M  admin-desk/BRIDGE-TRANSPORT-DECISION-22NOV.md
M  admin-desk/BUILD-SPEED-PROFILE-PATCH-25NOV.patch
M  admin-desk/D6-B13-AD35-RESEARCH-LIST-25NOV.md
M  admin-desk/D6-B13-T0-SCHEMA-THREAT-ROLLBACK-24NOV.md
M  admin-desk/D6-B13-T1-GATE-CHECKLIST-24NOV.md
M  admin-desk/D6-B13-T3-RESOLUTION-LIST-24NOV.md
M  admin-desk/D6-B13-T4-MANUAL-EXCEPTION-PLAN-25NOV.md
M  admin-desk/D6-B13-T4I-REGISTRATION-NUMBERS-PLAN-25NOV.md
M  admin-desk/D6-CARDS-LIST-23NOV.md
M  admin-desk/DESK-D-SERIES-BLUEPRINT-22NOV.md
M  admin-desk/DESK-PHASES-22NOV.md
M  admin-desk/FOUNDER-TO-DESK-AUDIT-22NOV.md
M  admin-desk/NEXT-PHASE-B9-23NOV.md
M  admin-desk/NOW-LIST-23NOV.md
A  admin-desk/README-COMMAND-CENTER-LINK.md
M  admin-desk/README.md
M  admin-desk/REPO-AUDIT-FOR-DESK-22NOV.md
M  admin-desk/RULE-BOOK.md
M  admin-desk/TWO-COMMANDS.md
M  admin-desk/scripts/gen-pkg-seed.py
M  admin-desk/server/src/bridge.rs
M  admin-desk/server/src/dbsc.rs
M  admin-desk/sql/AD02.sql
M  admin-desk/sql/AD03.sql
M  admin-desk/sql/AD04.sql
M  admin-desk/sql/AD04b.sql
M  admin-desk/sql/AD08.sql
M  admin-desk/sql/AD09.sql
M  admin-desk/sql/AD09b.sql
M  admin-desk/sql/AD10.sql
M  admin-desk/sql/AD13.sql
M  admin-desk/sql/AD14.sql
M  admin-desk/sql/AD15.sql

## EDIT IN PROGRESS (docs/claude/state/EDIT-INTENT.md; empty = no edit was cut)

## Uncommitted size
 founder-web/src/desk/desk_runbook_pure.test.ts     |   2 +-
 founder-web/src/system_brain.json                  |   6 +-
 lanes/ALL-FILES.csv                                | 706 +++++++++++----------
 lanes/docs.txt                                     | 702 ++++++++++----------
 lanes/founder.txt                                  |   2 +-
 lanes/shared.txt                                   |   2 +
 lovable-gold/README.md                             |   2 +-
 469 files changed, 1743 insertions(+), 1663 deletions(-)

## Q state
=== PHASE NOW (docs/claude/PHASE-NOW.md, open it first) ===
> ## >>> 20 Nov 2026 09:58 PKT QC4 plan vs code matched (table in docs/claude/QC4-PLAN-20NOV.md): feature 7 DONE end to end (not installed), feature 3 data DONE, pure logic for 3-6 DONE+tested, screens for 1,2,3,4,5,6 = QC4b NOT in code. <<<
> ## >>> 20 Nov 2026 09:12 PKT HIS QC4 FEATURE LIST (7 features, his paste 09:09) is now verbatim in docs/claude/QC4-PLAN-20NOV.md and founder-commands.md; QC4a done (not installed), QC4b screen next <<<
> ## >>> 20 Nov 2026 09:55 PKT QC4a = DONE, WRITTEN AND TESTED, NOT INSTALLED (20 Nov 2026 09:55 PKT): cargo whole suite 559 passed 0 failed 0 filtered out (was 558, +1 test for References + Reply-To), pure-TS tests 474 pass 0 fail (sandbox runner, not a runtime), tsc clean, vite build OK (index-BcA
> ## >>> 20 Nov 2026 09:34 PKT QC4 SPLIT: QC4a server+data (Rust References + Reply-To in the open summary, mail_api, pure TS done) then QC4b screen (inline panel, Reply/Reply all/Forward buttons+keys, fold chip, selection reply, forward); ONE install. Rust edit waits on
=== Q-SERIES HANDOFF (automatic, SessionStart hook). READ THIS FIRST, then work. ===
<!--QSTATE-->
## Q-SERIES STATE (generated from docs/claude/state/Q-STATE.jsonl by docs/cursor-work/server/qstate.py: do not edit by hand)
WIP snapshot: refs/wip/last (a0e21aa28d6cee87097ca30672378064b36618e6)
