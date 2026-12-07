# BL-HUB-TIMEMACHINE (SIDE: ADMIN DESK (RESOLUTION HUB)) FEATURE CHECKLIST, 7 Dec 2026
Name given by Claude on his word ("phase ka naam do aur shuru kero"). Written BEFORE code (Universal Law). UI law: demo first, his pick, his word code kero. Gate ids BL-HUB-TIMEMACHINE-n are added WITH the code. Rule 52 hybrid (Ed25519 AND ML-DSA-65, kernel checked) on every answer.

## WEB SEARCH (read from the pages, 7 Dec 2026; search result lists gave titles only, three pages were read)
1. PostgreSQL manual, temporal tables: application time = range column with WITHOUT OVERLAPS (no two rows overlap for one key); system time is NOT supported by PostgreSQL, it can be emulated with triggers.
2. eclecticlight.co on macOS document versions: a version is saved on every save, browsed with Browse All Versions; LESSON: a Time Machine restore deletes the file and orphans its versions, so the restored file has no history. Our restore must never do that.
3. axiom-graph history page: history is append-only, never edited; diff against any baseline; drift is shown as entries; checkpoints mark a point and a report shows changes since it. The page describes no restore, so our restore is our own decision.

## FEATURES (his wish: the most advanced time machine in the world, plain words)
- TM-1 One account-wide history on the SERVER (new SQL AD68, schema-first on AD60 level grants, AD53 append-only pattern): every settings change is one append-only row (who, which device, when by server clock, setting, old value, new value, optional reason), forced RLS, SHA-256 hash chain, no edit, delete or truncate. (PostgreSQL has no system time, so a trigger and the chain are our emulation, search 1.)
- TM-2 Restore is a NEW row that points to the old one; history is never deleted or orphaned (search 2).
- TM-3 Go to a moment: pick a date and time, see every setting as it stood then (as-of door), with a difference list against now (search 1 and 3).
- TM-4 Named checkpoints: the Chairman names a moment (for example Before launch); one click shows changes since it, one click puts it all back (search 3).
- TM-5 Try for 60 seconds: a risky change can be applied with an automatic return if not confirmed in time (our own decision, not from a search).
- TM-6 Proof: RFC 9162 Merkle root and inclusion proof over the history, signed head Ed25519 AND ML-DSA-65, verified in the browser kernel, shown as a plain Verified mark.
- TM-7 Evidence export: the history of a period as a signed file with its Merkle head.
- TM-8 Scope: each setting is marked This device or Whole team; only whole-team rows go to the server; a Chairman-only setting needs a fresh touch.
- TM-9 Screen: a timeline with a slider, change cards with plain words, Undo and Restore buttons 44 px, one code for 390 / 820 / 1200+, Hub colours, own settings law, no outside product name.
- TM-10 Retention: never deleted (append-only); old rows are summarised on screen only.
- TM-11 Rule 52 COMBO: RFC 9421 + WIMSE on the doors (S), OWASP logging of every read and restore (L).

## HIS LIST (attachment of 7 Dec 22:37, Time machine 5 features + 5 more) SORTED BY WHAT CAN REALLY WORK (Claude's honest reading)
Rule: only what has real data behind it becomes a checklist line; no promise without a ledger. Gate ids come WITH the code.

| # | His feature | Practical? | How it becomes real | Line |
|---|---|---|---|---|
| T1 | Millisecond state replay | YES, per area that has an append-only record | read-only as-of door per area (settings, policy, bridge, levels, later cases, SLA, queue samples); server clock precision; areas without a record (for example who was online) show Not recorded, never a guess; "the whole OS alive" is NOT promised | TM-12 |
| T2 | Cryptographic before and after diff + Merkle proof | YES | before/after row, RFC 9162 inclusion proof, signed head (Ed25519 AND ML-DSA-65) checked in the kernel; the signature sits on the Merkle head, not on every row (honest: one signature per row would be heavy and add no proof) | TM-6, TM-13 |
| T3 | Scoped instant rollback with compensating entries | YES for settings and policy now; for bulk case moves only when the case screens and their event log exist | new compensating row pointing at the old one, old row never deleted, scope chosen (one setting, one rule, one time window) | TM-2, TM-14 |
| T4 | What-if shadow simulation on the last 7 days | LATER (needs a real case and delivery log, so after Mailboxes) | read-only dry run of a new routing or SLA rule on recorded events, nothing sent; the result says how many cases would have moved | TM-15 (planned) |
| T5 | Dual-vault snapshot, 2 of 2 places | YES (the same pattern as the bridge head copy: database plus Storage Box under separate keys) | each checkpoint head sealed in PostgreSQL and in the Desk folder of the Storage Box, page says Saved in 2 of 2 places | TM-16 |
| S1 | Deterministic command engine, no black box | YES, as a rule | every decision screen shows the rule and the ledger row behind it; no guessing engine | TM-17 |
| S2 | WASM edge verification | ALREADY IN CODE (kernel verifies Ed25519 AND ML-DSA-65 on every Hub answer); the Time machine uses it | TM-6 |
| S3 | Self-healing protocol and circuit breaker | PARTLY (breakers exist in the bridge reader and the live stream); customer domain TLS self-heal is an awam job, later | not a Time machine line |
| S4 | Insider radar, off-shift login freeze | LATER (needs staff accounts and shifts, Mailboxes and Team phases) | not a Time machine line |
| S5 | Quantum-safe forever archive (ML-DSA-65 + RFC 9980) | PARTLY (signing exists; sealing mail needs the mailbox) | later, with Mailboxes |

His T1 to T5 note: 500 wrong cases back to one second before needs an event log of case moves; it is the first thing the Cases screen must write so the Time machine can use it.

## PACKAGE AND GOLD-CODE LAW BY HIS WORD (7 Dec 2026, STANDING)
- Every Time machine feature is for AWAM (the public customers) too, but ONLY in the packages Business Premium and Business Max (names as in docs/claude/AWAM-PACKAGES-PROPOSAL-07NOV.md). Not in Basic, Pro, Business or Business Pro.
- The codes of this phase are GOLD CODES: preserved, never rewritten, built so that awam RE-USES them (copied through the existing inherit system, never imported across the Desk, founder and awam domains: Desk isolation law, awam inherits founder tech law). The awam use waits for his word and the awam phase; the awam package gate (Premium and Max only) is written at that time, schema-first.
- So the code is written pure and portable: one pure TypeScript module and one SQL pattern with no Hub-only names inside the logic, the Hub wording kept in a thin layer.

## ORDER BY HIS WORD (7 Dec 2026 22:4x PKT, STANDING): THIS PHASE IS PLANNED, NOT OPEN
BL-HUB-TIMEMACHINE starts ONLY AFTER the remaining parts of D5c (parts 4 to 9) are finished and GREEN by his word. Until then nothing of this phase is written (ONE PHASE LAW): no demo, no SQL AD68, no Rust, no gate ids. The STARTED line of 7 Dec 22:30 was taken back out of docs/claude/state/PHASE-START.txt for this reason; a new STARTED line is written only on his shuru kero after D5c is GREEN. D5c parts 4 to 9 are un-parked again.

## RULE 52 ADVANCE TECHNOLOGY NEXT TO EVERY LINE (what will be used; applied at once when the phase starts, by the Rule 52 apply-at-once law)
| Line | Rule 52 advance technology that will carry it |
|---|---|
| TM-1 history | PostgreSQL append-only SHA-256 hash chain, forced RLS, advisory lock, AS-OF multirange reads (AD60/AD53/AD58 pattern); Rust Tokio door under timeout |
| TM-2 restore as new row | compensating entry, never delete (eclecticlight versioning finding); one fresh hardware touch for Chairman-only rows (NIST AAL3 pattern of D4) |
| TM-3 go to a moment | AS-OF door, difference list computed in SQL; kernel shows only answers verified Ed25519 AND ML-DSA-65 |
| TM-4 checkpoints | named row in the chain, RFC 9162 consistency proof between checkpoint and now |
| TM-5 try for 60 seconds | server-clock lease like AD56 (clock_timestamp, closes itself), Tokio timer |
| TM-6 proof | RFC 9162 inclusion and consistency, C2SP tlog-cosignature style signed head, composite Ed25519 AND ML-DSA-65 (LAMPS), WASM kernel verify |
| TM-7 evidence export | signed file with Merkle head (D5c U13 evidence pack pattern), CSV injection guard (OWASP) |
| TM-8 scope | own-settings law, per-device local plus whole-team server rows |
| TM-9 screen | React 19 TypeScript, WCAG 2.2 AA (4.1.3 status messages, 2.5.8 target size), one code for 390/820/1200+ |
| TM-11 combo | RFC 9421 + IETF WIMSE HTTP signature on every door, OWASP logging of every read and restore |
| TM-12 replay | per-area append-only records only, "Not recorded" otherwise; AS-OF reads |
| TM-13 crypto diff | Merkle proof, signature on the head only |
| TM-14 scoped rollback | compensating entries, settings and policy first |
| TM-16 2 of 2 places | PostgreSQL plus Storage Box, witness file pattern of E216 (C2SP tlog-witness: never a smaller tree) |
| TM-17 deterministic engine | each decision stores its rule id and ledger row |
All of it is inside the existing stack (Rust Tokio, HTTP/3 QUIC, WASM kernel, PostgreSQL, React 19). Before the start a NEW web search is done and its findings are added here and to Rule 52 at once.
