# WORKING NOW (manual checkpoint, 29 Nov 2026 15:11 PKT) - read this FIRST after a compaction; it is where the work stopped
LAW: GATE IS THE FINAL AUTHORITY (his 24 Nov 2026 09:29 PKT): a commit happens ONLY when rules-gate.py approves; never cheat or loosen a gate; docs/claude/GATE-FINAL-AUTHORITY-LAW-24NOV.md
LAW: RULE 52 COMBO (his 24 Nov 2026 11:11 PKT): RFC 9421 + IETF WIMSE HTTP-signature (S signed calls), RFC 7489 (M mail identity), OWASP Logging (L) in EVERY phase of founder, awam and Desk; contract line RULE 52 COMBO: S= M= L=; docs/claude/RULE-52-COMBO-LAW-24NOV.md
DOING: HIS 29 NOV 2026 15:11 PKT: FINAL DATE FOR THE ADMIN DESK = 15 DEC 2026 (replaces 5 Dec; health: diabetes, hospital; he works 12 hours a day); AFTER the Admin Desk comes AWAM. Plan with a date per phase: docs/claude/admin-desk/DATES-15DEC-PLAN-29NOV.md. His install 29 Nov 10:09 UTC of a66189206 = SAME (Resolution Hub text + dropdown installed). Founder-side tech dates were moved to 31 Jan 2027 by his word. NEXT PHASE = T4h ledger signer (research line to the gate FIRST), then T4f, T3d, T4I-5 write door. My live look owed: he must sign in
NEXT STEP: T4h research line to the gate, then Rust ledger signer (Storage Box mount exists)
HIS LAST WORD: his 29 Nov 15:11: Desk last day 15 Dec, awam after; installs SAME a66189206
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
- a6618920 29 Nov 15:05 ledger line 0912adb0
- 0912adb0 29 Nov 15:05 Desk: Resolution Hub text; dates moved by his order
- 18b22d41 25 Nov 08:07 ledger line 0580c7fc
- 0580c7fc 25 Nov 08:07 Desk: cinematic searchable dropdown + banned note
- fc6c3041 25 Nov 08:05 ledger line 1a48e266

## Uncommitted files (half-done work if any)
M  admin-desk/ALL-PHASES-IN-ORDER-24NOV.md
A  admin-desk/DATES-15DEC-PLAN-29NOV.md
M  docs/claude/admin-desk/ALL-PHASES-IN-ORDER-24NOV.md
A  docs/claude/admin-desk/DATES-15DEC-PLAN-29NOV.md
 M docs/claude/state/WORKING-NOW.md
M  docs/cursor-work/server/DEPLOY-MANIFEST.txt

## EDIT IN PROGRESS (docs/claude/state/EDIT-INTENT.md; empty = no edit was cut)

## Uncommitted size
 admin-desk/ALL-PHASES-IN-ORDER-24NOV.md            |  1 +
 admin-desk/DATES-15DEC-PLAN-29NOV.md               | 26 ++++++++++++++++++++
 .../claude/admin-desk/ALL-PHASES-IN-ORDER-24NOV.md |  1 +
 docs/claude/admin-desk/DATES-15DEC-PLAN-29NOV.md   | 26 ++++++++++++++++++++
 docs/claude/state/WORKING-NOW.md                   | 28 ++++++++--------------
 docs/cursor-work/server/DEPLOY-MANIFEST.txt        |  4 ++--
 6 files changed, 66 insertions(+), 20 deletions(-)

## Q state
=== PHASE NOW (docs/claude/PHASE-NOW.md, open it first) ===
> ## >>> 20 Nov 2026 09:58 PKT QC4 plan vs code matched (table in docs/claude/QC4-PLAN-20NOV.md): feature 7 DONE end to end (not installed), feature 3 data DONE, pure logic for 3-6 DONE+tested, screens for 1,2,3,4,5,6 = QC4b NOT in code. <<<
> ## >>> 20 Nov 2026 09:12 PKT HIS QC4 FEATURE LIST (7 features, his paste 09:09) is now verbatim in docs/claude/QC4-PLAN-20NOV.md and founder-commands.md; QC4a done (not installed), QC4b screen next <<<
> ## >>> 20 Nov 2026 09:55 PKT QC4a = DONE, WRITTEN AND TESTED, NOT INSTALLED (20 Nov 2026 09:55 PKT): cargo whole suite 559 passed 0 failed 0 filtered out (was 558, +1 test for References + Reply-To), pure-TS tests 474 pass 0 fail (sandbox runner, not a runtime), tsc clean, vite build OK (index-BcA
> ## >>> 20 Nov 2026 09:34 PKT QC4 SPLIT: QC4a server+data (Rust References + Reply-To in the open summary, mail_api, pure TS done) then QC4b screen (inline panel, Reply/Reply all/Forward buttons+keys, fold chip, selection reply, forward); ONE install. Rust edit waits on
=== Q-SERIES HANDOFF (automatic, SessionStart hook). READ THIS FIRST, then work. ===
<!--QSTATE-->
## Q-SERIES STATE (generated from docs/claude/state/Q-STATE.jsonl by docs/cursor-work/server/qstate.py: do not edit by hand)
WIP snapshot: refs/wip/last (4211cc0d67291506d9c1386e8a29552426216ee3)
