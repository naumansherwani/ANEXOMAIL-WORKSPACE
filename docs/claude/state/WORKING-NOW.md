# WORKING NOW (manual checkpoint, no time stamp: his order) - read this FIRST after a compaction; it is where the work stopped
LAW: GATE IS THE FINAL AUTHORITY (his 24 Nov 2026 09:29 PKT): a commit happens ONLY when rules-gate.py approves; never cheat or loosen a gate; docs/claude/GATE-FINAL-AUTHORITY-LAW-24NOV.md
LAW: RULE 52 COMBO (his 24 Nov 2026 11:11 PKT): RFC 9421 + IETF WIMSE HTTP-signature (S signed calls), RFC 7489 (M mail identity), OWASP Logging (L) in EVERY phase of founder, awam and Desk; contract line RULE 52 COMBO: S= M= L=; docs/claude/RULE-52-COMBO-LAW-24NOV.md
DOING: SV-3 Security Vault lock closed (GREEN, live look); unlock route and isOwner naming for the gate
NEXT STEP: Next: his touches
HIS LAST WORD: his order Security Vault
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
- c169a6c4 SV-3: Restricted Vault Perimeter folder, Security Vault card, no technology text on the locked page
- 30684480 SV-3 installed live (SQL 18/18, web SAME), key icon on the folder, waits for his touch
- ebc33942 SV-3 fix: AD52 upgrades an already installed AD52 (CHECK gets dbsc_lost)
- 1d242425 SV-3: AD52 advanced: DBSC enforced in SQL (binding lost = vault closes), device-bound rule with touch, Rust policy door, UI toggle
- 834918a0 SV-3 fix: AD52 open row uses ONE clock reading (5 minute CHECK refused by 1 microsecond on his server)

## Uncommitted files (half-done work if any)
M  admin-desk/state/INSTALL-PENDING.txt
MM docs/claude/B12-FINAL-PLAN-01DEC.md
MM docs/claude/BLUEPRINT-ABC-01NOV.md
M  docs/claude/CLOSE-THE-GAPS-07NOV.md
MM docs/claude/DONE-DO-NOT-REPEAT.md
MM docs/claude/FV-B12-MASTER-CHECKLIST-01DEC.md
MM docs/claude/RESUME-POINT.md
M  docs/claude/TECH-LAW-GATE.json
 M docs/claude/anexomail-command-center/admin-desk/server/src/main.rs
 M docs/claude/anexomail-command-center/admin-desk/server/src/vault_gate.rs
M  docs/claude/anexomail-command-center/admin-desk/state/INSTALL-PENDING.txt
M  docs/claude/anexomail-command-center/admin-desk/state/WORKING-NOW.md
MM docs/claude/founder/PULL-COMMANDS.md
MM docs/claude/state/WORKING-NOW.md
MM docs/claude/tech-contracts/CURRENT.md
MM docs/cursor-work/CLAUDE-CHAT-CONTEXT-WITH-FOUNDER-NAUMAN-SHERWANI.md
MM docs/cursor-work/DONE-DO-NOT-REPEAT.md
MM docs/cursor-work/founder/DONE-DO-NOT-REPEAT.md
MM docs/cursor-work/founder/founder-commands.md
M  docs/cursor-work/server/DEPLOY-MANIFEST.txt
MM docs/cursor-work/server/PULL-COMMANDS.md
 M founder-web/dist-desk/desk.html
 M founder-web/src/desk/DeskShell.tsx
 M founder-web/src/desk/desk_vault_lock.ts
?? founder-web/dist-desk/assets/desk-kUCheksp.js

## EDIT IN PROGRESS (docs/claude/state/EDIT-INTENT.md; empty = no edit was cut)

## Uncommitted size
 docs/cursor-work/founder/DONE-DO-NOT-REPEAT.md     |  4 ++
 docs/cursor-work/founder/founder-commands.md       |  4 ++
 docs/cursor-work/server/DEPLOY-MANIFEST.txt        | 34 +++++------
 docs/cursor-work/server/PULL-COMMANDS.md           |  4 ++
 founder-web/dist-desk/desk.html                    |  2 +-
 founder-web/src/desk/DeskShell.tsx                 |  2 +-
 founder-web/src/desk/desk_vault_lock.ts            |  2 +-
 24 files changed, 124 insertions(+), 95 deletions(-)

## Q state
=== PHASE NOW (docs/claude/PHASE-NOW.md, open it first) ===
> ## >>> 20 Nov 2026 09:58 PKT QC4 plan vs code matched (table in docs/claude/QC4-PLAN-20NOV.md): feature 7 DONE end to end (not installed), feature 3 data DONE, pure logic for 3-6 DONE+tested, screens for 1,2,3,4,5,6 = QC4b NOT in code. <<<
> ## >>> 20 Nov 2026 09:12 PKT HIS QC4 FEATURE LIST (7 features, his paste 09:09) is now verbatim in docs/claude/QC4-PLAN-20NOV.md and founder-commands.md; QC4a done (not installed), QC4b screen next <<<
> ## >>> 20 Nov 2026 09:55 PKT QC4a = DONE, WRITTEN AND TESTED, NOT INSTALLED (20 Nov 2026 09:55 PKT): cargo whole suite 559 passed 0 failed 0 filtered out (was 558, +1 test for References + Reply-To), pure-TS tests 474 pass 0 fail (sandbox runner, not a runtime), tsc clean, vite build OK (index-BcA
> ## >>> 20 Nov 2026 09:34 PKT QC4 SPLIT: QC4a server+data (Rust References + Reply-To in the open summary, mail_api, pure TS done) then QC4b screen (inline panel, Reply/Reply all/Forward buttons+keys, fold chip, selection reply, forward); ONE install. Rust edit waits on
=== Q-SERIES HANDOFF (automatic, SessionStart hook). READ THIS FIRST, then work. ===
<!--QSTATE-->
## Q-SERIES STATE (generated from docs/claude/state/Q-STATE.jsonl by docs/cursor-work/server/qstate.py: do not edit by hand)
WIP snapshot: refs/wip/last (2cbe56d1d482dd5d164160a45c92368f97dd15d2)
