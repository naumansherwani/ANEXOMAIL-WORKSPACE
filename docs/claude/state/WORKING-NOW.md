# WORKING NOW (manual checkpoint, 30 Nov 2026 14:44 PKT) - read this FIRST after a compaction; it is where the work stopped
LAW: GATE IS THE FINAL AUTHORITY (his 24 Nov 2026 09:29 PKT): a commit happens ONLY when rules-gate.py approves; never cheat or loosen a gate; docs/claude/GATE-FINAL-AUTHORITY-LAW-24NOV.md
LAW: RULE 52 COMBO (his 24 Nov 2026 11:11 PKT): RFC 9421 + IETF WIMSE HTTP-signature (S signed calls), RFC 7489 (M mail identity), OWASP Logging (L) in EVERY phase of founder, awam and Desk; contract line RULE 52 COMBO: S= M= L=; docs/claude/RULE-52-COMBO-LAW-24NOV.md
DOING: B12 part 3 kernel key log check + part 4 screen written and tested, not installed
NEXT STEP: his one web install then my live Chrome look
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
- d1b24856 30 Nov 14:28 T4I-5 AD36
- c81741e9 30 Nov 14:20 T4I-5 AD36
- 82ca1b8e 30 Nov 14:17 T4I-5 AD36
- bbeed104 30 Nov 14:07 T4I-5 AD36
- 553c4218 30 Nov 13:57 T4I-5 AD36

## Uncommitted files (half-done work if any)
M  admin-desk/BILLIONAIRE-SETUP-LIST-23NOV.md
A  admin-desk/kernel/src/keylog.rs
M  admin-desk/kernel/src/lib.rs
M  admin-desk/server/src/wkd.rs
M  docs/claude/TECH-LAW-GATE.json
M  docs/claude/anexomail-command-center/admin-desk/BILLIONAIRE-SETUP-LIST-23NOV.md
A  docs/claude/anexomail-command-center/admin-desk/kernel/src/keylog.rs
M  docs/claude/anexomail-command-center/admin-desk/kernel/src/lib.rs
M  docs/claude/anexomail-command-center/admin-desk/server/src/wkd.rs
M  docs/claude/anexomail-command-center/admin-desk/state/WORKING-NOW.md
MM docs/claude/state/WORKING-NOW.md
M  docs/claude/tech-contracts/CURRENT.md
M  docs/cursor-work/server/DEPLOY-MANIFEST.txt
D  founder-web/dist-desk/00-FOUNDER-TECH-RULE.md
D  founder-web/dist-desk/assets/00-FOUNDER-TECH-RULE.md
D  founder-web/dist-desk/assets/anexomail_desk_kernel_bg-BimDy0vH.wasm
A  founder-web/dist-desk/assets/anexomail_desk_kernel_bg-DEs-tPXc.wasm
D  founder-web/dist-desk/assets/desk-DcpOH_bQ.js
A  founder-web/dist-desk/assets/desk-DtKPK1yZ.js
M  founder-web/dist-desk/desk.html
D  founder-web/dist-desk/kernel/00-FOUNDER-TECH-RULE.md
M  founder-web/src/desk/DeskCards.tsx
A  founder-web/src/desk/DeskKeyLog.tsx
M  founder-web/src/desk/desk_kernel.ts
A  founder-web/src/desk/desk_keylog_pure.test.ts
A  founder-web/src/desk/desk_keylog_pure.ts
M  founder-web/src/desk/kernel/anexomail_desk_kernel.d.ts
M  founder-web/src/desk/kernel/anexomail_desk_kernel.js
M  founder-web/src/desk/kernel/anexomail_desk_kernel_bg.wasm
M  founder-web/src/desk/kernel/anexomail_desk_kernel_bg.wasm.d.ts

## EDIT IN PROGRESS (docs/claude/state/EDIT-INTENT.md; empty = no edit was cut)

## Uncommitted size
 founder-web/src/desk/desk_kernel.ts                |  31 +-
 founder-web/src/desk/desk_keylog_pure.test.ts      |  30 ++
 founder-web/src/desk/desk_keylog_pure.ts           |  63 ++++
 .../src/desk/kernel/anexomail_desk_kernel.d.ts     |   8 +
 .../src/desk/kernel/anexomail_desk_kernel.js       |  48 +++
 .../src/desk/kernel/anexomail_desk_kernel_bg.wasm  | Bin 132648 -> 163619 bytes
 .../desk/kernel/anexomail_desk_kernel_bg.wasm.d.ts |   1 +
 30 files changed, 1355 insertions(+), 344 deletions(-)

## Q state
=== PHASE NOW (docs/claude/PHASE-NOW.md, open it first) ===
> ## >>> 20 Nov 2026 09:58 PKT QC4 plan vs code matched (table in docs/claude/QC4-PLAN-20NOV.md): feature 7 DONE end to end (not installed), feature 3 data DONE, pure logic for 3-6 DONE+tested, screens for 1,2,3,4,5,6 = QC4b NOT in code. <<<
> ## >>> 20 Nov 2026 09:12 PKT HIS QC4 FEATURE LIST (7 features, his paste 09:09) is now verbatim in docs/claude/QC4-PLAN-20NOV.md and founder-commands.md; QC4a done (not installed), QC4b screen next <<<
> ## >>> 20 Nov 2026 09:55 PKT QC4a = DONE, WRITTEN AND TESTED, NOT INSTALLED (20 Nov 2026 09:55 PKT): cargo whole suite 559 passed 0 failed 0 filtered out (was 558, +1 test for References + Reply-To), pure-TS tests 474 pass 0 fail (sandbox runner, not a runtime), tsc clean, vite build OK (index-BcA
> ## >>> 20 Nov 2026 09:34 PKT QC4 SPLIT: QC4a server+data (Rust References + Reply-To in the open summary, mail_api, pure TS done) then QC4b screen (inline panel, Reply/Reply all/Forward buttons+keys, fold chip, selection reply, forward); ONE install. Rust edit waits on
=== Q-SERIES HANDOFF (automatic, SessionStart hook). READ THIS FIRST, then work. ===
<!--QSTATE-->
## Q-SERIES STATE (generated from docs/claude/state/Q-STATE.jsonl by docs/cursor-work/server/qstate.py: do not edit by hand)
WIP snapshot: refs/wip/last (542e7793ed89f6d8c865cdae8dbc223781437812)
