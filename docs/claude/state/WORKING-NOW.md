# WORKING NOW (manual checkpoint, 29 Nov 2026 22:11 PKT) - read this FIRST after a compaction; it is where the work stopped
LAW: GATE IS THE FINAL AUTHORITY (his 24 Nov 2026 09:29 PKT): a commit happens ONLY when rules-gate.py approves; never cheat or loosen a gate; docs/claude/GATE-FINAL-AUTHORITY-LAW-24NOV.md
LAW: RULE 52 COMBO (his 24 Nov 2026 11:11 PKT): RFC 9421 + IETF WIMSE HTTP-signature (S signed calls), RFC 7489 (M mail identity), OWASP Logging (L) in EVERY phase of founder, awam and Desk; contract line RULE 52 COMBO: S= M= L=; docs/claude/RULE-52-COMBO-LAW-24NOV.md
DOING: DEEP AUDIT 2 (22:2x PKT, his order: every ledger, blueprint, phase, sub-phase): machine cross-check found 7 STALE gate ids still open though the code exists and his ledger closed them (T4-5 offsite checkpoints = T4h, T4-6 definer owner = T4g, T4-7 RFC 9421 headers = T4f, T4i plan, AD35 preflight / naming law / definer report); all 7 set ok with the evidence in the why text. PHASES.json S5 had in_code NO while GREEN with a live proof: now YES (SPA, Router only, his 16 Nov decision). 197 of 218 gate ids ok before, 204 after; the 14 still open are founder or other-lane items with dated deadlines (M-moq, ClamAV, Storage Box attachments, OpenPGP, live WebTransport mail, IMAP migrator, passkey door, virtual list, auto-submitted, premium/max live). SQL: AD39..AD41 have sim receipts; AD01..AD38 predate that law and have none. TESTED: python cross-check of gate json, PHASES.json and every AD sql vs CHECK file and root copy: all 45 AD files have a CHECK file and an identical root copy, json valid, gate pass
NEXT STEP: per-file audit continues: live Chrome look, receipts for old AD files, BL rows vs ledger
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
- 0224c288 29 Nov 22:08 T4I-5 AD36
- 37764af7 29 Nov 22:05 T4I-5 AD36
- d1a02479 29 Nov 21:48 T4I-5 AD36
- 0fe45be4 29 Nov 21:43 T4I-5 AD36
- 376725ed 29 Nov 21:36 T4I-5 AD36

## Uncommitted files (half-done work if any)
M  docs/claude/TECH-LAW-GATE.json
M  docs/claude/anexomail-command-center/admin-desk/state/WORKING-NOW.md
M  docs/claude/state/PHASES.json
MM docs/claude/state/WORKING-NOW.md
M  docs/cursor-work/server/DEPLOY-MANIFEST.txt

## EDIT IN PROGRESS (docs/claude/state/EDIT-INTENT.md; empty = no edit was cut)

## Uncommitted size
 docs/claude/TECH-LAW-GATE.json                     | 28 +++++++++---------
 .../admin-desk/state/WORKING-NOW.md                | 10 ++-----
 docs/claude/state/PHASES.json                      |  2 +-
 docs/claude/state/WORKING-NOW.md                   | 33 ++++------------------
 docs/cursor-work/server/DEPLOY-MANIFEST.txt        |  6 ++--
 5 files changed, 27 insertions(+), 52 deletions(-)

## Q state
=== PHASE NOW (docs/claude/PHASE-NOW.md, open it first) ===
> ## >>> 20 Nov 2026 09:58 PKT QC4 plan vs code matched (table in docs/claude/QC4-PLAN-20NOV.md): feature 7 DONE end to end (not installed), feature 3 data DONE, pure logic for 3-6 DONE+tested, screens for 1,2,3,4,5,6 = QC4b NOT in code. <<<
> ## >>> 20 Nov 2026 09:12 PKT HIS QC4 FEATURE LIST (7 features, his paste 09:09) is now verbatim in docs/claude/QC4-PLAN-20NOV.md and founder-commands.md; QC4a done (not installed), QC4b screen next <<<
> ## >>> 20 Nov 2026 09:55 PKT QC4a = DONE, WRITTEN AND TESTED, NOT INSTALLED (20 Nov 2026 09:55 PKT): cargo whole suite 559 passed 0 failed 0 filtered out (was 558, +1 test for References + Reply-To), pure-TS tests 474 pass 0 fail (sandbox runner, not a runtime), tsc clean, vite build OK (index-BcA
> ## >>> 20 Nov 2026 09:34 PKT QC4 SPLIT: QC4a server+data (Rust References + Reply-To in the open summary, mail_api, pure TS done) then QC4b screen (inline panel, Reply/Reply all/Forward buttons+keys, fold chip, selection reply, forward); ONE install. Rust edit waits on
=== Q-SERIES HANDOFF (automatic, SessionStart hook). READ THIS FIRST, then work. ===
<!--QSTATE-->
## Q-SERIES STATE (generated from docs/claude/state/Q-STATE.jsonl by docs/cursor-work/server/qstate.py: do not edit by hand)
WIP snapshot: refs/wip/last (b5433da3c0cbfda444098537c6cfaccba2a809ed)
