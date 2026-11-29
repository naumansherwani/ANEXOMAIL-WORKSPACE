# WORKING NOW (manual checkpoint, 29 Nov 2026 15:05 PKT) - read this FIRST after a compaction; it is where the work stopped
LAW: GATE IS THE FINAL AUTHORITY (his 24 Nov 2026 09:29 PKT): a commit happens ONLY when rules-gate.py approves; never cheat or loosen a gate; docs/claude/GATE-FINAL-AUTHORITY-LAW-24NOV.md
LAW: RULE 52 COMBO (his 24 Nov 2026 11:11 PKT): RFC 9421 + IETF WIMSE HTTP-signature (S signed calls), RFC 7489 (M mail identity), OWASP Logging (L) in EVERY phase of founder, awam and Desk; contract line RULE 52 COMBO: S= M= L=; docs/claude/RULE-52-COMBO-LAW-24NOV.md
DOING: HIS 29 NOV 2026 15:04 PKT ORDERS (he is in hospital, diabetes diagnosed; work context was left Wednesday 25 Nov morning): 1) title line Senior Executive now reads Resolution Hub (text only, DeskTitle.tsx; not Workplace HUB); 2) the 11 founder-side tech dates before 2027 (M-moq, D-clamav, D-hetzner-storagebox, Q-att-wt, Q-pqmail, Q-live-wt, D-virtual-list, D-auto-submitted, D-imap-migrator, D-attachments-shared, D-passkey-door) moved to 31 Jan 2027, work completes Feb 2027, gate code unchanged; 3) Desk final date 5 Dec NOT yet re-confirmed by him; 4) his install 25 Nov 03:07 of 18b22d412 SAME; my live look of the open dropdown still owed (his session ended, he must sign in)
NEXT STEP: his web install of the Resolution Hub text, his sign-in, my live look of the dropdown, then T4h ledger signer
HIS LAST WORD: his 29 Nov 15:04: Resolution Hub text, dates moved to Jan/Feb 2027, health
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
- 18b22d41 25 Nov 08:07 ledger line 0580c7fc
- 0580c7fc 25 Nov 08:07 Desk: cinematic searchable dropdown + banned note
- fc6c3041 25 Nov 08:05 ledger line 1a48e266
- 1a48e266 25 Nov 08:05 Desk: cinematic searchable dropdown + banned note
- 183d78c4 25 Nov 08:00 ledger line a5a5d9ff

## Uncommitted files (half-done work if any)
M  docs/claude/DONE-DO-NOT-REPEAT.md
M  docs/claude/RESUME-POINT.md
M  docs/claude/TECH-LAW-GATE.json
M  docs/claude/admin-desk/state/WORKING-NOW.md
M  docs/claude/founder/PULL-COMMANDS.md
M  docs/claude/state/HEARTBEAT.json
MM docs/claude/state/WORKING-NOW.md
M  docs/claude/tech-contracts/CURRENT.md
M  docs/cursor-work/CLAUDE-CHAT-CONTEXT-WITH-FOUNDER-NAUMAN-SHERWANI.md
M  docs/cursor-work/DONE-DO-NOT-REPEAT.md
M  docs/cursor-work/founder/founder-commands.md
M  docs/cursor-work/server/DEPLOY-MANIFEST.txt
M  docs/cursor-work/server/PULL-COMMANDS.md
R  founder-web/dist-desk/assets/desk-CwIeCDcu.js -> founder-web/dist-desk/assets/desk-DuoOijPp.js
M  founder-web/dist-desk/desk.html
R  founder-web/dist/assets/index-CzY-R8Q3.js -> founder-web/dist/assets/index-BQp5CewV.js
M  founder-web/dist/index.html
M  founder-web/src/desk/DeskTitle.tsx
M  founder-web/src/system_brain.json
M  lanes/ALL-FILES.csv
M  lanes/founder.txt

## EDIT IN PROGRESS (docs/claude/state/EDIT-INTENT.md; empty = no edit was cut)

## Uncommitted size
 founder-web/dist-desk/desk.html                    |  2 +-
 .../{index-CzY-R8Q3.js => index-BQp5CewV.js}       |  2 +-
 founder-web/dist/index.html                        |  2 +-
 founder-web/src/desk/DeskTitle.tsx                 |  4 +-
 founder-web/src/system_brain.json                  |  6 +--
 lanes/ALL-FILES.csv                                |  4 +-
 lanes/founder.txt                                  |  4 +-
 21 files changed, 118 insertions(+), 69 deletions(-)

## Q state
=== PHASE NOW (docs/claude/PHASE-NOW.md, open it first) ===
> ## >>> 20 Nov 2026 09:58 PKT QC4 plan vs code matched (table in docs/claude/QC4-PLAN-20NOV.md): feature 7 DONE end to end (not installed), feature 3 data DONE, pure logic for 3-6 DONE+tested, screens for 1,2,3,4,5,6 = QC4b NOT in code. <<<
> ## >>> 20 Nov 2026 09:12 PKT HIS QC4 FEATURE LIST (7 features, his paste 09:09) is now verbatim in docs/claude/QC4-PLAN-20NOV.md and founder-commands.md; QC4a done (not installed), QC4b screen next <<<
> ## >>> 20 Nov 2026 09:55 PKT QC4a = DONE, WRITTEN AND TESTED, NOT INSTALLED (20 Nov 2026 09:55 PKT): cargo whole suite 559 passed 0 failed 0 filtered out (was 558, +1 test for References + Reply-To), pure-TS tests 474 pass 0 fail (sandbox runner, not a runtime), tsc clean, vite build OK (index-BcA
> ## >>> 20 Nov 2026 09:34 PKT QC4 SPLIT: QC4a server+data (Rust References + Reply-To in the open summary, mail_api, pure TS done) then QC4b screen (inline panel, Reply/Reply all/Forward buttons+keys, fold chip, selection reply, forward); ONE install. Rust edit waits on
=== Q-SERIES HANDOFF (automatic, SessionStart hook). READ THIS FIRST, then work. ===
<!--QSTATE-->
## Q-SERIES STATE (generated from docs/claude/state/Q-STATE.jsonl by docs/cursor-work/server/qstate.py: do not edit by hand)
WIP snapshot: refs/wip/last (5db82b64f89105069de654671c10bc3df365adee)
