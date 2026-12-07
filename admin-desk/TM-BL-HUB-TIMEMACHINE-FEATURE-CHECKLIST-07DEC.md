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
