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
