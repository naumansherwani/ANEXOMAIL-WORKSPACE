# WORKING NOW (manual checkpoint, 29 Nov 2026 16:13 PKT) - read this FIRST after a compaction; it is where the work stopped
LAW: GATE IS THE FINAL AUTHORITY (his 24 Nov 2026 09:29 PKT): a commit happens ONLY when rules-gate.py approves; never cheat or loosen a gate; docs/claude/GATE-FINAL-AUTHORITY-LAW-24NOV.md
LAW: RULE 52 COMBO (his 24 Nov 2026 11:11 PKT): RFC 9421 + IETF WIMSE HTTP-signature (S signed calls), RFC 7489 (M mail identity), OWASP Logging (L) in EVERY phase of founder, awam and Desk; contract line RULE 52 COMBO: S= M= L=; docs/claude/RULE-52-COMBO-LAW-24NOV.md
DOING: 29 Nov 2026 16:4x PKT B13 T4f CODE WRITTEN + TESTED, NOT INSTALLED: kernel wire.rs signature_headers (RFC 9421 + RFC 9530, F1-F5), server http_sig.rs verifier (F7-F10, F12), signed.rs guard + replay-bound (F11), desk_kernel.ts sends the headers and keeps x-desk-mac (F6), wasm rebuilt, bundle desk-BNZGmFW9.js. Tests: kernel 11, server 169, bun desk 167, tsc clean, kernel-vs-server vector byte-equal. RULE 52 COMBO S=yes M=N/A L=yes. NEXT: his ONE web install, then my live look; T4f GREEN only after his paste.
NEXT STEP: his ONE web install (install-line.sh web), my live Chrome look, then T4f GREEN, then T4I-5
HIS LAST WORD: T4f phase shuru kero codes advance likho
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
- 60c8c801 29 Nov 16:09 ledger line d15d8cc0
- d15d8cc0 29 Nov 16:09 T4f gate checks
- 8247858c 29 Nov 16:03 ledger line 590ce3af
- 590ce3af 29 Nov 16:03 T4f research to gate
- 27c02a09 29 Nov 15:52 ledger line 585f78d6

## Uncommitted files (half-done work if any)
M  admin-desk/kernel/Cargo.lock
M  admin-desk/kernel/Cargo.toml
M  admin-desk/kernel/src/lib.rs
M  admin-desk/kernel/src/wire.rs
A  admin-desk/server/src/http_sig.rs
M  admin-desk/server/src/main.rs
M  admin-desk/server/src/signed.rs
M  docs/claude/admin-desk/kernel/Cargo.lock
M  docs/claude/admin-desk/kernel/Cargo.toml
M  docs/claude/admin-desk/kernel/src/lib.rs
M  docs/claude/admin-desk/kernel/src/wire.rs
A  docs/claude/admin-desk/server/src/http_sig.rs
M  docs/claude/admin-desk/server/src/main.rs
M  docs/claude/admin-desk/server/src/signed.rs
 M docs/claude/state/WORKING-NOW.md
M  docs/cursor-work/server/DEPLOY-MANIFEST.txt
A  founder-web/dist-desk/assets/anexomail_desk_kernel_bg-BimDy0vH.wasm
D  founder-web/dist-desk/assets/anexomail_desk_kernel_bg-Bqxh7CCm.wasm
D  founder-web/dist-desk/assets/desk-B65phnE2.js
A  founder-web/dist-desk/assets/desk-BNZGmFW9.js
M  founder-web/dist-desk/desk.html
M  founder-web/src/desk/desk_kernel.ts
M  founder-web/src/desk/kernel/anexomail_desk_kernel.d.ts
M  founder-web/src/desk/kernel/anexomail_desk_kernel.js
M  founder-web/src/desk/kernel/anexomail_desk_kernel_bg.wasm
M  founder-web/src/desk/kernel/anexomail_desk_kernel_bg.wasm.d.ts

## EDIT IN PROGRESS (docs/claude/state/EDIT-INTENT.md; empty = no edit was cut)

## Uncommitted size
 founder-web/dist-desk/assets/desk-BNZGmFW9.js      | 261 +++++++++++++++++++++
 founder-web/dist-desk/desk.html                    |   2 +-
 founder-web/src/desk/desk_kernel.ts                |   5 +-
 .../src/desk/kernel/anexomail_desk_kernel.d.ts     |   6 +
 .../src/desk/kernel/anexomail_desk_kernel.js       |  60 +++++
 .../src/desk/kernel/anexomail_desk_kernel_bg.wasm  | Bin 120010 -> 132648 bytes
 .../desk/kernel/anexomail_desk_kernel_bg.wasm.d.ts |   1 +
 26 files changed, 881 insertions(+), 283 deletions(-)

## Q state
=== PHASE NOW (docs/claude/PHASE-NOW.md, open it first) ===
> ## >>> 20 Nov 2026 09:58 PKT QC4 plan vs code matched (table in docs/claude/QC4-PLAN-20NOV.md): feature 7 DONE end to end (not installed), feature 3 data DONE, pure logic for 3-6 DONE+tested, screens for 1,2,3,4,5,6 = QC4b NOT in code. <<<
> ## >>> 20 Nov 2026 09:12 PKT HIS QC4 FEATURE LIST (7 features, his paste 09:09) is now verbatim in docs/claude/QC4-PLAN-20NOV.md and founder-commands.md; QC4a done (not installed), QC4b screen next <<<
> ## >>> 20 Nov 2026 09:55 PKT QC4a = DONE, WRITTEN AND TESTED, NOT INSTALLED (20 Nov 2026 09:55 PKT): cargo whole suite 559 passed 0 failed 0 filtered out (was 558, +1 test for References + Reply-To), pure-TS tests 474 pass 0 fail (sandbox runner, not a runtime), tsc clean, vite build OK (index-BcA
> ## >>> 20 Nov 2026 09:34 PKT QC4 SPLIT: QC4a server+data (Rust References + Reply-To in the open summary, mail_api, pure TS done) then QC4b screen (inline panel, Reply/Reply all/Forward buttons+keys, fold chip, selection reply, forward); ONE install. Rust edit waits on
=== Q-SERIES HANDOFF (automatic, SessionStart hook). READ THIS FIRST, then work. ===
<!--QSTATE-->
## Q-SERIES STATE (generated from docs/claude/state/Q-STATE.jsonl by docs/cursor-work/server/qstate.py: do not edit by hand)
WIP snapshot: refs/wip/last (c160b749cadfe47b5a421d4c0114f830b49f90ac)
