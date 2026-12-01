# WORKING NOW (manual checkpoint, no time stamp: his order) - read this FIRST after a compaction; it is where the work stopped
LAW: GATE IS THE FINAL AUTHORITY (his 24 Nov 2026 09:29 PKT): a commit happens ONLY when rules-gate.py approves; never cheat or loosen a gate; docs/claude/GATE-FINAL-AUTHORITY-LAW-24NOV.md
LAW: RULE 52 COMBO (his 24 Nov 2026 11:11 PKT): RFC 9421 + IETF WIMSE HTTP-signature (S signed calls), RFC 7489 (M mail identity), OWASP Logging (L) in EVERY phase of founder, awam and Desk; contract line RULE 52 COMBO: S= M= L=; docs/claude/RULE-52-COMBO-LAW-24NOV.md
DOING: B12 FINAL PLAN written (docs/claude/B12-FINAL-PLAN-01DEC.md): DONE items are DO NOT TOUCH (SQL E203-E206, doors, kernel 0.24.0, Security folder, frame, copy system, audit); FH-1 E208 + probes written, E207 + FV-15 installed but not proven live with real passkeys
NEXT STEP: P1: give him ONE read-only server command (git fetch + log origin/main) because sql-run said no new SQL; then P2 his passkeys, P3 live proof, P4 heartbeat rest, P5 Security health card, P6 WKD, P7 ciphertext decision. Read ONLY B12-FINAL-PLAN-01DEC.md, never re-plan, never touch DONE items, Desk code never edited
HIS LAST WORD: AB EK PLAN BANAO PHASES FINAL, SIRF STRICTLY US KO FOLLOW KERO, JITNA KAAM HUA LIKHO DO NOT TOUCH AGAIN, GREEN LIKHO (1 Dec 10:59); carbon copy = Desk code MOULDED to the founder, not a link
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
- 73c0a35b B12 audit: deep SQL comparison Desk AD35/AD45-AD51 against founder E203-E207
- d1f42e12 B12 audit: every Desk B12 file against its founder file with live look; missing list recorded in checklist, gate FV-ORDER, ledgers
- cd49ba9f FH-1: E208 founder heartbeat SQL + CHECK, probes.rs worker + signed door (not installed); audit in the B12 checklist
- 8a1bbabf FV-14: vault recovery: E207 72 hour time lock (SQL + CHECK), signed Rust doors, hourly phone alerts, Security card; never opens the vault
- 2a6d456b FV-15: RFC 9421 hmac-sha512 vault doors: server http_sig.rs (copy layer), write_ok guard, kernel 0.24.0 httpsig@1, browser signer; two Desk loopholes fixed on the founder side

## Uncommitted files (half-done work if any)
 M CLAUDE.md
 M docs/claude/BLUEPRINT-ABC-01NOV.md
 M docs/claude/FV-B12-MASTER-CHECKLIST-01DEC.md
 M docs/claude/TECH-LAW-GATE.json
 M docs/claude/anexomail-command-center/admin-desk/state/WORKING-NOW.md
 M docs/claude/state/WORKING-NOW.md
 M docs/cursor-work/sql/index.md
?? docs/claude/B12-FINAL-PLAN-01DEC.md

## EDIT IN PROGRESS (docs/claude/state/EDIT-INTENT.md; empty = no edit was cut)

## Uncommitted size
 CLAUDE.md                                          |  2 +-
 docs/claude/BLUEPRINT-ABC-01NOV.md                 |  1 +
 docs/claude/FV-B12-MASTER-CHECKLIST-01DEC.md       |  2 ++
 docs/claude/TECH-LAW-GATE.json                     |  2 +-
 .../admin-desk/state/WORKING-NOW.md                |  2 +-
 docs/claude/state/WORKING-NOW.md                   | 32 +++++++++-------------
 docs/cursor-work/sql/index.md                      |  1 +
 7 files changed, 20 insertions(+), 22 deletions(-)

## Q state
=== PHASE NOW (docs/claude/PHASE-NOW.md, open it first) ===
> ## >>> 20 Nov 2026 09:58 PKT QC4 plan vs code matched (table in docs/claude/QC4-PLAN-20NOV.md): feature 7 DONE end to end (not installed), feature 3 data DONE, pure logic for 3-6 DONE+tested, screens for 1,2,3,4,5,6 = QC4b NOT in code. <<<
> ## >>> 20 Nov 2026 09:12 PKT HIS QC4 FEATURE LIST (7 features, his paste 09:09) is now verbatim in docs/claude/QC4-PLAN-20NOV.md and founder-commands.md; QC4a done (not installed), QC4b screen next <<<
> ## >>> 20 Nov 2026 09:55 PKT QC4a = DONE, WRITTEN AND TESTED, NOT INSTALLED (20 Nov 2026 09:55 PKT): cargo whole suite 559 passed 0 failed 0 filtered out (was 558, +1 test for References + Reply-To), pure-TS tests 474 pass 0 fail (sandbox runner, not a runtime), tsc clean, vite build OK (index-BcA
> ## >>> 20 Nov 2026 09:34 PKT QC4 SPLIT: QC4a server+data (Rust References + Reply-To in the open summary, mail_api, pure TS done) then QC4b screen (inline panel, Reply/Reply all/Forward buttons+keys, fold chip, selection reply, forward); ONE install. Rust edit waits on
=== Q-SERIES HANDOFF (automatic, SessionStart hook). READ THIS FIRST, then work. ===
<!--QSTATE-->
## Q-SERIES STATE (generated from docs/claude/state/Q-STATE.jsonl by docs/cursor-work/server/qstate.py: do not edit by hand)
WIP snapshot: refs/wip/last (292078f712050d2750f5ffb2635b25506ab26830)
