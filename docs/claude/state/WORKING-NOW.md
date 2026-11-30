# WORKING NOW (manual checkpoint, no time stamp: his order) - read this FIRST after a compaction; it is where the work stopped
LAW: GATE IS THE FINAL AUTHORITY (his 24 Nov 2026 09:29 PKT): a commit happens ONLY when rules-gate.py approves; never cheat or loosen a gate; docs/claude/GATE-FINAL-AUTHORITY-LAW-24NOV.md
LAW: RULE 52 COMBO (his 24 Nov 2026 11:11 PKT): RFC 9421 + IETF WIMSE HTTP-signature (S signed calls), RFC 7489 (M mail identity), OWASP Logging (L) in EVERY phase of founder, awam and Desk; contract line RULE 52 COMBO: S= M= L=; docs/claude/RULE-52-COMBO-LAW-24NOV.md
DOING: B12 step E ML-DSA-65 + Ed25519 hybrid head written and tested, not installed
NEXT STEP: SQL line then web line, then Caddy route step F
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
- 4e0b9f87 T4I-5 AD36
- 8ce692e3 T4I-5 AD36
- d1b24856 T4I-5 AD36
- c81741e9 T4I-5 AD36
- 82ca1b8e T4I-5 AD36

## Uncommitted files (half-done work if any)
M  admin-desk/BILLIONAIRE-SETUP-LIST-23NOV.md
A  admin-desk/D6-B12-STEP-E-MLDSA-HYBRID-RESEARCH-LIST-30NOV.md
M  admin-desk/kernel/Cargo.lock
M  admin-desk/kernel/Cargo.toml
M  admin-desk/kernel/src/keylog.rs
M  admin-desk/kernel/src/lib.rs
M  admin-desk/scripts/desk-install.sh
M  admin-desk/server/Cargo.lock
M  admin-desk/server/Cargo.toml
M  admin-desk/server/src/main.rs
A  admin-desk/server/src/pq.rs
M  admin-desk/server/src/signed.rs
M  admin-desk/server/src/wkd.rs
A  admin-desk/sql/AD47.sql
A  admin-desk/sql/checks/AD47-check.sql
D  admin-desk/state/INSTALL-PENDING.txt
M  admin-desk/tests/SIM-RECEIPT.txt
M  docs/claude/TECH-LAW-GATE.json
M  docs/claude/anexomail-command-center/admin-desk/BILLIONAIRE-SETUP-LIST-23NOV.md
A  docs/claude/anexomail-command-center/admin-desk/D6-B12-STEP-E-MLDSA-HYBRID-RESEARCH-LIST-30NOV.md
M  docs/claude/anexomail-command-center/admin-desk/kernel/Cargo.lock
M  docs/claude/anexomail-command-center/admin-desk/kernel/Cargo.toml
M  docs/claude/anexomail-command-center/admin-desk/kernel/src/keylog.rs
M  docs/claude/anexomail-command-center/admin-desk/kernel/src/lib.rs
M  docs/claude/anexomail-command-center/admin-desk/scripts/desk-install.sh
M  docs/claude/anexomail-command-center/admin-desk/server/Cargo.lock
M  docs/claude/anexomail-command-center/admin-desk/server/Cargo.toml
M  docs/claude/anexomail-command-center/admin-desk/server/src/main.rs
A  docs/claude/anexomail-command-center/admin-desk/server/src/pq.rs
M  docs/claude/anexomail-command-center/admin-desk/server/src/signed.rs
M  docs/claude/anexomail-command-center/admin-desk/server/src/wkd.rs
A  docs/claude/anexomail-command-center/admin-desk/sql/AD47.sql
A  docs/claude/anexomail-command-center/admin-desk/sql/checks/AD47-check.sql
D  docs/claude/anexomail-command-center/admin-desk/state/INSTALL-PENDING.txt
M  docs/claude/anexomail-command-center/admin-desk/state/WORKING-NOW.md
M  docs/claude/anexomail-command-center/admin-desk/tests/SIM-RECEIPT.txt
MM docs/claude/state/WORKING-NOW.md
M  docs/claude/tech-contracts/CURRENT.md
M  docs/cursor-work/server/DEPLOY-MANIFEST.txt
A  founder-web/dist-desk/assets/anexomail_desk_kernel_bg-9QR1H8-j.wasm

## EDIT IN PROGRESS (docs/claude/state/EDIT-INTENT.md; empty = no edit was cut)

## Uncommitted size
 .../src/desk/kernel/anexomail_desk_kernel_bg.wasm  | Bin 163619 -> 180967 bytes
 .../desk/kernel/anexomail_desk_kernel_bg.wasm.d.ts |   2 +-
 lanes/ALL-FILES.csv                                |  17 +-
 lanes/docs.txt                                     |   5 +-
 lanes/founder.txt                                  |   7 +-
 lanes/shared.txt                                   |   5 +-
 lovable-gold/README.md                             |   2 +-
 57 files changed, 1511 insertions(+), 394 deletions(-)

## Q state
=== PHASE NOW (docs/claude/PHASE-NOW.md, open it first) ===
> ## >>> 20 Nov 2026 09:58 PKT QC4 plan vs code matched (table in docs/claude/QC4-PLAN-20NOV.md): feature 7 DONE end to end (not installed), feature 3 data DONE, pure logic for 3-6 DONE+tested, screens for 1,2,3,4,5,6 = QC4b NOT in code. <<<
> ## >>> 20 Nov 2026 09:12 PKT HIS QC4 FEATURE LIST (7 features, his paste 09:09) is now verbatim in docs/claude/QC4-PLAN-20NOV.md and founder-commands.md; QC4a done (not installed), QC4b screen next <<<
> ## >>> 20 Nov 2026 09:55 PKT QC4a = DONE, WRITTEN AND TESTED, NOT INSTALLED (20 Nov 2026 09:55 PKT): cargo whole suite 559 passed 0 failed 0 filtered out (was 558, +1 test for References + Reply-To), pure-TS tests 474 pass 0 fail (sandbox runner, not a runtime), tsc clean, vite build OK (index-BcA
> ## >>> 20 Nov 2026 09:34 PKT QC4 SPLIT: QC4a server+data (Rust References + Reply-To in the open summary, mail_api, pure TS done) then QC4b screen (inline panel, Reply/Reply all/Forward buttons+keys, fold chip, selection reply, forward); ONE install. Rust edit waits on
=== Q-SERIES HANDOFF (automatic, SessionStart hook). READ THIS FIRST, then work. ===
<!--QSTATE-->
## Q-SERIES STATE (generated from docs/claude/state/Q-STATE.jsonl by docs/cursor-work/server/qstate.py: do not edit by hand)
WIP snapshot: refs/wip/last (4ea6136d3b14447384fd2c9c0dceaa16461f4f5a)
