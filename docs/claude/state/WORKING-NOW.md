# WORKING NOW (manual checkpoint, 29 Nov 2026 19:45 PKT) - read this FIRST after a compaction; it is where the work stopped
LAW: GATE IS THE FINAL AUTHORITY (his 24 Nov 2026 09:29 PKT): a commit happens ONLY when rules-gate.py approves; never cheat or loosen a gate; docs/claude/GATE-FINAL-AUTHORITY-LAW-24NOV.md
LAW: RULE 52 COMBO (his 24 Nov 2026 11:11 PKT): RFC 9421 + IETF WIMSE HTTP-signature (S signed calls), RFC 7489 (M mail identity), OWASP Logging (L) in EVERY phase of founder, awam and Desk; contract line RULE 52 COMBO: S= M= L=; docs/claude/RULE-52-COMBO-LAW-24NOV.md
DOING: Z4c F1-F3 written and tested, Z4c-4 relay next
NEXT STEP: Z4c-4 relay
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
- 894ac625 29 Nov 19:34 T4I-5 AD36
- 74294a40 29 Nov 19:25 T4I-5 AD36
- 2ae7b770 29 Nov 19:20 WORKING-NOW stamp after audit
- 2ad87b4b 29 Nov 19:20 T4I-5 AD36
- ca2ea7f5 29 Nov 19:12 WORKING-NOW stamp after Z4b-3 GREEN (rules read 19:12 PKT)

## Uncommitted files (half-done work if any)
M  admin-desk/ALL-PHASES-IN-ORDER-24NOV.md
M  admin-desk/D6-B13-Z4C-CUSTOMER-DECISION-RESEARCH-LIST-29NOV.md
A  admin-desk/customer-screen/00-FOUNDER-TECH-RULE.md
A  admin-desk/customer-screen/app.consent.tsx
M  admin-desk/scripts/awam-sql.sh
A  admin-desk/scripts/customer-screen-sync.sh
A  admin-desk/sql/AD41.sql
A  admin-desk/sql/checks/AD41-check.sql
M  admin-desk/tests/SIM-RECEIPT.txt
A  admin-desk/tests/sim-awam.sh
M  admin-desk/tests/sim-twice.sh
M  control-plane/src/answer.rs
M  control-plane/src/core.rs
A  control-plane/src/customer.rs
M  control-plane/src/db.rs
M  control-plane/src/h3srv.rs
M  control-plane/src/main.rs
M  docs/claude/DONE-DO-NOT-REPEAT.md
M  docs/claude/RESUME-POINT.md
M  docs/claude/TECH-LAW-GATE.json
M  docs/claude/anexomail-command-center/admin-desk/ALL-PHASES-IN-ORDER-24NOV.md
M  docs/claude/anexomail-command-center/admin-desk/D6-B13-Z4C-CUSTOMER-DECISION-RESEARCH-LIST-29NOV.md
A  docs/claude/anexomail-command-center/admin-desk/customer-screen/00-FOUNDER-TECH-RULE.md
A  docs/claude/anexomail-command-center/admin-desk/customer-screen/app.consent.tsx
M  docs/claude/anexomail-command-center/admin-desk/scripts/awam-sql.sh
A  docs/claude/anexomail-command-center/admin-desk/scripts/customer-screen-sync.sh
A  docs/claude/anexomail-command-center/admin-desk/sql/AD41.sql
A  docs/claude/anexomail-command-center/admin-desk/sql/checks/AD41-check.sql
M  docs/claude/anexomail-command-center/admin-desk/state/WORKING-NOW.md
M  docs/claude/anexomail-command-center/admin-desk/tests/SIM-RECEIPT.txt
A  docs/claude/anexomail-command-center/admin-desk/tests/sim-awam.sh
M  docs/claude/anexomail-command-center/admin-desk/tests/sim-twice.sh
M  docs/claude/founder/PULL-COMMANDS.md
M  docs/claude/state/HEARTBEAT.json
MM docs/claude/state/WORKING-NOW.md
M  docs/claude/tech-contracts/CURRENT.md
M  docs/cursor-work/CLAUDE-CHAT-CONTEXT-WITH-FOUNDER-NAUMAN-SHERWANI.md
M  docs/cursor-work/DONE-DO-NOT-REPEAT.md
M  docs/cursor-work/founder/founder-commands.md
M  docs/cursor-work/server/DEPLOY-MANIFEST.txt

## EDIT IN PROGRESS (docs/claude/state/EDIT-INTENT.md; empty = no edit was cut)

## Uncommitted size
 lanes/founder.txt                                  |   2 +-
 lanes/lovable-awam.txt                             |   1 +
 lanes/shared.txt                                   |   7 +
 lovable-gold/MANIFEST.sha256                       |   1 +
 lovable-gold/README.md                             |   4 +-
 lovable-gold/awam/src/routes/app.consent.tsx       |  75 ++++++
 src/routes/app.consent.tsx                         |  75 ++++++
 54 files changed, 1304 insertions(+), 88 deletions(-)

## Q state
=== PHASE NOW (docs/claude/PHASE-NOW.md, open it first) ===
> ## >>> 20 Nov 2026 09:58 PKT QC4 plan vs code matched (table in docs/claude/QC4-PLAN-20NOV.md): feature 7 DONE end to end (not installed), feature 3 data DONE, pure logic for 3-6 DONE+tested, screens for 1,2,3,4,5,6 = QC4b NOT in code. <<<
> ## >>> 20 Nov 2026 09:12 PKT HIS QC4 FEATURE LIST (7 features, his paste 09:09) is now verbatim in docs/claude/QC4-PLAN-20NOV.md and founder-commands.md; QC4a done (not installed), QC4b screen next <<<
> ## >>> 20 Nov 2026 09:55 PKT QC4a = DONE, WRITTEN AND TESTED, NOT INSTALLED (20 Nov 2026 09:55 PKT): cargo whole suite 559 passed 0 failed 0 filtered out (was 558, +1 test for References + Reply-To), pure-TS tests 474 pass 0 fail (sandbox runner, not a runtime), tsc clean, vite build OK (index-BcA
> ## >>> 20 Nov 2026 09:34 PKT QC4 SPLIT: QC4a server+data (Rust References + Reply-To in the open summary, mail_api, pure TS done) then QC4b screen (inline panel, Reply/Reply all/Forward buttons+keys, fold chip, selection reply, forward); ONE install. Rust edit waits on
=== Q-SERIES HANDOFF (automatic, SessionStart hook). READ THIS FIRST, then work. ===
<!--QSTATE-->
## Q-SERIES STATE (generated from docs/claude/state/Q-STATE.jsonl by docs/cursor-work/server/qstate.py: do not edit by hand)
WIP snapshot: refs/wip/last (dc77a81762cc7f659da7c36d484eaefa28225a8e)
