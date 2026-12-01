# WORKING NOW (manual checkpoint, no time stamp: his order) - read this FIRST after a compaction; it is where the work stopped
LAW: GATE IS THE FINAL AUTHORITY (his 24 Nov 2026 09:29 PKT): a commit happens ONLY when rules-gate.py approves; never cheat or loosen a gate; docs/claude/GATE-FINAL-AUTHORITY-LAW-24NOV.md
LAW: RULE 52 COMBO (his 24 Nov 2026 11:11 PKT): RFC 9421 + IETF WIMSE HTTP-signature (S signed calls), RFC 7489 (M mail identity), OWASP Logging (L) in EVERY phase of founder, awam and Desk; contract line RULE 52 COMBO: S= M= L=; docs/claude/RULE-52-COMBO-LAW-24NOV.md
DOING: SV-1: rebuild the Desk bundle (dist-desk) so the Security Vault folder is really in the served page
NEXT STEP: Next: his passkeys (step 2), then my live look
HIS LAST WORD: his order 12:34 Security Vault folder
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
- 21f849f4 SV-1 installed on his server (desk-install paste, build d138a8c7b, bundle and kernel SAME); Chrome look next
- d138a8c7 SV-1: Desk Security health moved into a folder SECURITY VAULT at the end of the rail (move only, nothing rebuilt)
- 31b00fe9 FH-2 green: Outbound mail Working in my live Chrome, all 7 heartbeat services working, top-bar dot green
- 5cdbe381 his 14:43/14:45: founder-install OK (E209 probe installed), Desk Security Vault = move Security health into a bottom folder only
- 3a12d0d2 FH-2: E209 SQL green on his server (CHECK_E209 8 of 8, CHECK_E208 7 of 7); Rust install and Chrome look next

## Uncommitted files (half-done work if any)
 M docs/claude/B12-FINAL-PLAN-01DEC.md
 M docs/claude/BLUEPRINT-ABC-01NOV.md
 M docs/claude/DONE-DO-NOT-REPEAT.md
 M docs/claude/FV-B12-MASTER-CHECKLIST-01DEC.md
 M docs/claude/RESUME-POINT.md
 M docs/claude/anexomail-command-center/admin-desk/state/WORKING-NOW.md
 M docs/claude/founder/PULL-COMMANDS.md
 M docs/claude/state/WORKING-NOW.md
 M docs/claude/tech-contracts/CURRENT.md
 M docs/cursor-work/CLAUDE-CHAT-CONTEXT-WITH-FOUNDER-NAUMAN-SHERWANI.md
 M docs/cursor-work/DONE-DO-NOT-REPEAT.md
 M docs/cursor-work/founder/DONE-DO-NOT-REPEAT.md
 M docs/cursor-work/founder/founder-commands.md
 M docs/cursor-work/server/PULL-COMMANDS.md
 D founder-web/dist-desk/assets/desk-DJvtNZfv.js
 D founder-web/dist-desk/assets/kernel.worker-DY4WQ2it.js
 M founder-web/dist-desk/desk.html
 M lovable-gold/README.md
?? founder-web/dist-desk/assets/desk-Dss6BAzk.js
?? founder-web/dist-desk/assets/kernel.worker-CJc0PEm3.js
?? founder-web/dist-desk/kernel/anexo-kernel-0.24.0.wasm

## EDIT IN PROGRESS (docs/claude/state/EDIT-INTENT.md; empty = no edit was cut)

## Uncommitted size
 docs/cursor-work/founder/DONE-DO-NOT-REPEAT.md     |   2 +
 docs/cursor-work/founder/founder-commands.md       |   2 +
 docs/cursor-work/server/PULL-COMMANDS.md           |   2 +
 founder-web/dist-desk/assets/desk-DJvtNZfv.js      | 270 ---------------------
 .../dist-desk/assets/kernel.worker-DY4WQ2it.js     |   1 -
 founder-web/dist-desk/desk.html                    |   2 +-
 lovable-gold/README.md                             |   2 +-
 18 files changed, 36 insertions(+), 296 deletions(-)

## Q state
=== PHASE NOW (docs/claude/PHASE-NOW.md, open it first) ===
> ## >>> 20 Nov 2026 09:58 PKT QC4 plan vs code matched (table in docs/claude/QC4-PLAN-20NOV.md): feature 7 DONE end to end (not installed), feature 3 data DONE, pure logic for 3-6 DONE+tested, screens for 1,2,3,4,5,6 = QC4b NOT in code. <<<
> ## >>> 20 Nov 2026 09:12 PKT HIS QC4 FEATURE LIST (7 features, his paste 09:09) is now verbatim in docs/claude/QC4-PLAN-20NOV.md and founder-commands.md; QC4a done (not installed), QC4b screen next <<<
> ## >>> 20 Nov 2026 09:55 PKT QC4a = DONE, WRITTEN AND TESTED, NOT INSTALLED (20 Nov 2026 09:55 PKT): cargo whole suite 559 passed 0 failed 0 filtered out (was 558, +1 test for References + Reply-To), pure-TS tests 474 pass 0 fail (sandbox runner, not a runtime), tsc clean, vite build OK (index-BcA
> ## >>> 20 Nov 2026 09:34 PKT QC4 SPLIT: QC4a server+data (Rust References + Reply-To in the open summary, mail_api, pure TS done) then QC4b screen (inline panel, Reply/Reply all/Forward buttons+keys, fold chip, selection reply, forward); ONE install. Rust edit waits on
=== Q-SERIES HANDOFF (automatic, SessionStart hook). READ THIS FIRST, then work. ===
<!--QSTATE-->
## Q-SERIES STATE (generated from docs/claude/state/Q-STATE.jsonl by docs/cursor-work/server/qstate.py: do not edit by hand)
WIP snapshot: refs/wip/last (6f25b54cd6a25040cdbab9f729295f2503eeabde)
