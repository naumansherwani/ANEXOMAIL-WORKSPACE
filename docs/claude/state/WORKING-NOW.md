# WORKING NOW (manual checkpoint, 29 Nov 2026 15:29 PKT) - read this FIRST after a compaction; it is where the work stopped
LAW: GATE IS THE FINAL AUTHORITY (his 24 Nov 2026 09:29 PKT): a commit happens ONLY when rules-gate.py approves; never cheat or loosen a gate; docs/claude/GATE-FINAL-AUTHORITY-LAW-24NOV.md
LAW: RULE 52 COMBO (his 24 Nov 2026 11:11 PKT): RFC 9421 + IETF WIMSE HTTP-signature (S signed calls), RFC 7489 (M mail identity), OWASP Logging (L) in EVERY phase of founder, awam and Desk; contract line RULE 52 COMBO: S= M= L=; docs/claude/RULE-52-COMBO-LAW-24NOV.md
DOING: 29 Nov 2026 15:4x PKT T4h CODE WRITTEN + TESTED, NOT INSTALLED: ledger_cp.rs (ledger-export, ledger-verify), timer lines in audit-export-install.sh, 9 Rust tests incl. real PostgreSQL scratch db; research points 8-10 told to the gate first. RULE 52 COMBO S=yes M=N/A L=yes.
NEXT STEP: his ONE web install (install-line.sh web), my live look, then T4h GREEN, then T4f
HIS LAST WORD: gates ko research list + advance technology codes pehle batao phir commit
LATER (his 23 Nov 05:10, OVERVIEW-S4-LATER): Overview screen (his 22.jpg look) comes at the END, after 1o, 1a, phone/tablet test, Founder Escalation Inbox: docs/claude/admin-desk/OVERVIEW-S4-PLAN-23NOV.md. Also FOUNDER-ESCALATION-INBOX after 1o.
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
- 8f948619 29 Nov 15:22 ledger line c4cbf7c6
- c4cbf7c6 29 Nov 15:22 Desk: T4i green by order; T4h research to the gate
- 8b4f46c9 29 Nov 15:17 ledger line 31b7ac3c
- 31b7ac3c 29 Nov 15:17 Desk: T4i seen live at 1536; footer one line
- dfd6abf6 29 Nov 15:11 ledger line bfbb3e4d

## Uncommitted files (half-done work if any)
M  admin-desk/D6-B13-T4H-SIGNER-RESEARCH-LIST-29NOV.md
M  admin-desk/NOW-LIST-23NOV.md
M  admin-desk/scripts/audit-export-install.sh
A  admin-desk/server/src/ledger_cp.rs
M  admin-desk/server/src/main.rs
M  docs/claude/TECH-LAW-GATE.json
M  docs/claude/admin-desk/D6-B13-T4H-SIGNER-RESEARCH-LIST-29NOV.md
M  docs/claude/admin-desk/NOW-LIST-23NOV.md
M  docs/claude/admin-desk/scripts/audit-export-install.sh
A  docs/claude/admin-desk/server/src/ledger_cp.rs
M  docs/claude/admin-desk/server/src/main.rs
 M docs/claude/state/WORKING-NOW.md
M  docs/claude/tech-contracts/CURRENT.md
M  docs/cursor-work/server/DEPLOY-MANIFEST.txt

## EDIT IN PROGRESS (docs/claude/state/EDIT-INTENT.md; empty = no edit was cut)

## Uncommitted size
 docs/claude/admin-desk/NOW-LIST-23NOV.md           |   1 +
 .../admin-desk/scripts/audit-export-install.sh     |   8 +-
 docs/claude/admin-desk/server/src/ledger_cp.rs     | 273 +++++++++++++++++++++
 docs/claude/admin-desk/server/src/main.rs          |   3 +
 docs/claude/state/WORKING-NOW.md                   |  36 +--
 docs/claude/tech-contracts/CURRENT.md              |   3 +
 docs/cursor-work/server/DEPLOY-MANIFEST.txt        |   8 +-
 14 files changed, 606 insertions(+), 29 deletions(-)

## Q state
=== PHASE NOW (docs/claude/PHASE-NOW.md, open it first) ===
> ## >>> 20 Nov 2026 09:58 PKT QC4 plan vs code matched (table in docs/claude/QC4-PLAN-20NOV.md): feature 7 DONE end to end (not installed), feature 3 data DONE, pure logic for 3-6 DONE+tested, screens for 1,2,3,4,5,6 = QC4b NOT in code. <<<
> ## >>> 20 Nov 2026 09:12 PKT HIS QC4 FEATURE LIST (7 features, his paste 09:09) is now verbatim in docs/claude/QC4-PLAN-20NOV.md and founder-commands.md; QC4a done (not installed), QC4b screen next <<<
> ## >>> 20 Nov 2026 09:55 PKT QC4a = DONE, WRITTEN AND TESTED, NOT INSTALLED (20 Nov 2026 09:55 PKT): cargo whole suite 559 passed 0 failed 0 filtered out (was 558, +1 test for References + Reply-To), pure-TS tests 474 pass 0 fail (sandbox runner, not a runtime), tsc clean, vite build OK (index-BcA
> ## >>> 20 Nov 2026 09:34 PKT QC4 SPLIT: QC4a server+data (Rust References + Reply-To in the open summary, mail_api, pure TS done) then QC4b screen (inline panel, Reply/Reply all/Forward buttons+keys, fold chip, selection reply, forward); ONE install. Rust edit waits on
=== Q-SERIES HANDOFF (automatic, SessionStart hook). READ THIS FIRST, then work. ===
<!--QSTATE-->
## Q-SERIES STATE (generated from docs/claude/state/Q-STATE.jsonl by docs/cursor-work/server/qstate.py: do not edit by hand)
WIP snapshot: refs/wip/last (0bf7b6a0800c5395426675b44859b25c4a54e9d6)
