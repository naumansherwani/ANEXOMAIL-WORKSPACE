# WORKING NOW (manual checkpoint, 29 Nov 2026 16:39 PKT) - read this FIRST after a compaction; it is where the work stopped
LAW: GATE IS THE FINAL AUTHORITY (his 24 Nov 2026 09:29 PKT): a commit happens ONLY when rules-gate.py approves; never cheat or loosen a gate; docs/claude/GATE-FINAL-AUTHORITY-LAW-24NOV.md
LAW: RULE 52 COMBO (his 24 Nov 2026 11:11 PKT): RFC 9421 + IETF WIMSE HTTP-signature (S signed calls), RFC 7489 (M mail identity), OWASP Logging (L) in EVERY phase of founder, awam and Desk; contract line RULE 52 COMBO: S= M= L=; docs/claude/RULE-52-COMBO-LAW-24NOV.md
DOING: 29 Nov 2026 17:0x PKT B13 T4I-5 WRITTEN + TESTED, NOT INSTALLED: AD36.sql (advance SQL on top of AD34+AD35: fadm_ident_proposal, guard, partial unique indexes, 6 owner-role doors, payload-hash bound confirmation, ONE writer, app role loses direct set/end, identp.* ledger kinds) + AD36-check (15 rows) + ident_proposal.rs (5 doors, actor = session, Control Plane check) + expiry worker sweep. 15 gate features T4I5-F1..F15 ok. cargo 178 pass; sim-auto twice on scratch PG16 ok. NEXT: his ONE SQL line (desk-sql-install), then T4I-6 screen + ONE web install + live Chrome look.
NEXT STEP: his SQL line (install-line.sh sql); then T4I-6 screen (React) + web install + live look 390/820/1200
HIS LAST WORD: chrome live dekho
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
- 75a8e9cd 29 Nov 16:32 ledger line 1d41c69e
- 1d41c69e 29 Nov 16:32 T4I-5 AD36
- 170f536f 29 Nov 16:27 ledger line d4d3e85c
- d4d3e85c 29 Nov 16:27 T4f chrome look
- c2a12344 29 Nov 16:22 ledger line 6bf71e77

## Uncommitted files (half-done work if any)
M  admin-desk/ALL-PHASES-IN-ORDER-24NOV.md
M  admin-desk/D6-B13-T4I-REGISTRATION-NUMBERS-PLAN-25NOV.md
M  admin-desk/server/src/bind_exception.rs
A  admin-desk/server/src/ident_proposal.rs
M  admin-desk/server/src/main.rs
M  admin-desk/server/src/registry.rs
A  admin-desk/sql/AD36.sql
M  admin-desk/sql/checks/AD35-check.sql
A  admin-desk/sql/checks/AD36-check.sql
M  admin-desk/sql/editor/AD34-editor.sql
M  admin-desk/sql/editor/AD35-editor.sql
A  admin-desk/sql/editor/AD36-editor.sql
M  admin-desk/tests/make-editor-sql.sh
M  docs/claude/TECH-LAW-GATE.json
M  docs/claude/admin-desk/ALL-PHASES-IN-ORDER-24NOV.md
M  docs/claude/admin-desk/D6-B13-T4I-REGISTRATION-NUMBERS-PLAN-25NOV.md
M  docs/claude/admin-desk/server/src/bind_exception.rs
A  docs/claude/admin-desk/server/src/ident_proposal.rs
M  docs/claude/admin-desk/server/src/main.rs
M  docs/claude/admin-desk/server/src/registry.rs
A  docs/claude/admin-desk/sql/AD36.sql
M  docs/claude/admin-desk/sql/checks/AD35-check.sql
A  docs/claude/admin-desk/sql/checks/AD36-check.sql
M  docs/claude/admin-desk/sql/editor/AD34-editor.sql
M  docs/claude/admin-desk/sql/editor/AD35-editor.sql
A  docs/claude/admin-desk/sql/editor/AD36-editor.sql
M  docs/claude/admin-desk/tests/make-editor-sql.sh
 M docs/claude/state/WORKING-NOW.md
M  docs/cursor-work/server/DEPLOY-MANIFEST.txt

## EDIT IN PROGRESS (docs/claude/state/EDIT-INTENT.md; empty = no edit was cut)

## Uncommitted size
 docs/claude/admin-desk/sql/checks/AD36-check.sql   |  29 ++
 docs/claude/admin-desk/sql/editor/AD34-editor.sql  |   2 +-
 docs/claude/admin-desk/sql/editor/AD35-editor.sql  |   4 +-
 docs/claude/admin-desk/sql/editor/AD36-editor.sql  | 425 +++++++++++++++++++++
 docs/claude/admin-desk/tests/make-editor-sql.sh    |   4 +-
 docs/claude/state/WORKING-NOW.md                   |  49 ++-
 docs/cursor-work/server/DEPLOY-MANIFEST.txt        |   6 +-
 29 files changed, 2200 insertions(+), 63 deletions(-)

## Q state
=== PHASE NOW (docs/claude/PHASE-NOW.md, open it first) ===
> ## >>> 20 Nov 2026 09:58 PKT QC4 plan vs code matched (table in docs/claude/QC4-PLAN-20NOV.md): feature 7 DONE end to end (not installed), feature 3 data DONE, pure logic for 3-6 DONE+tested, screens for 1,2,3,4,5,6 = QC4b NOT in code. <<<
> ## >>> 20 Nov 2026 09:12 PKT HIS QC4 FEATURE LIST (7 features, his paste 09:09) is now verbatim in docs/claude/QC4-PLAN-20NOV.md and founder-commands.md; QC4a done (not installed), QC4b screen next <<<
> ## >>> 20 Nov 2026 09:55 PKT QC4a = DONE, WRITTEN AND TESTED, NOT INSTALLED (20 Nov 2026 09:55 PKT): cargo whole suite 559 passed 0 failed 0 filtered out (was 558, +1 test for References + Reply-To), pure-TS tests 474 pass 0 fail (sandbox runner, not a runtime), tsc clean, vite build OK (index-BcA
> ## >>> 20 Nov 2026 09:34 PKT QC4 SPLIT: QC4a server+data (Rust References + Reply-To in the open summary, mail_api, pure TS done) then QC4b screen (inline panel, Reply/Reply all/Forward buttons+keys, fold chip, selection reply, forward); ONE install. Rust edit waits on
=== Q-SERIES HANDOFF (automatic, SessionStart hook). READ THIS FIRST, then work. ===
<!--QSTATE-->
## Q-SERIES STATE (generated from docs/claude/state/Q-STATE.jsonl by docs/cursor-work/server/qstate.py: do not edit by hand)
WIP snapshot: refs/wip/last (7e12327cd22eb695b753665c56915afab7a4e705)
