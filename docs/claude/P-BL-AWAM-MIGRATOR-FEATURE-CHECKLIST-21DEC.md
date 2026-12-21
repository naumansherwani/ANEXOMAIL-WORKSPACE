# Migrator (phase P) feature checklist, 21 Dec 2026

SIDE: AWAM. Every line below is found IN CODE by the gate (rules-gate CHECKLIST IN CODE). Research and design: docs/claude/MIGRATOR-PHASE-P-RESEARCH-AND-PLAN-21DEC.md.

P-1 the per-folder verdict: source = copied + duplicate + too large + failed (gate id BL-AWAM-MIGRATOR-P-1, file docs/cursor-work/sql/E255_movein_migrator_work_queue.sql)
P-2 closed list of work states (gate id BL-AWAM-MIGRATOR-P-2, file docs/cursor-work/sql/E255_movein_migrator_work_queue.sql)
P-3 the move chain SHA-256 AND SHA-512 (gate id BL-AWAM-MIGRATOR-P-3, file docs/cursor-work/sql/E255_movein_migrator_work_queue.sql)
P-4 the database recomputes both hashes when a line is written (gate id BL-AWAM-MIGRATOR-P-4, file docs/cursor-work/sql/E255_movein_migrator_work_queue.sql)
P-5 no address is ever written into the chain (gate id BL-AWAM-MIGRATOR-P-5, file docs/cursor-work/sql/E255_movein_migrator_work_queue.sql)
P-6 the customer lists his own mailbox (gate id BL-AWAM-MIGRATOR-P-6, file docs/cursor-work/sql/E255_movein_migrator_work_queue.sql)
P-7 never more mailboxes than the band was paid for (gate id BL-AWAM-MIGRATOR-P-7, file docs/cursor-work/sql/E255_movein_migrator_work_queue.sql)
P-8 a copy is tied to its move by itself (gate id BL-AWAM-MIGRATOR-P-8, file docs/cursor-work/sql/E255_movein_migrator_work_queue.sql)
P-9 a watcher fault never blocks a copy (gate id BL-AWAM-MIGRATOR-P-9, file docs/cursor-work/sql/E255_movein_migrator_work_queue.sql)
P-10 a copy of another organisation is never tied (gate id BL-AWAM-MIGRATOR-P-10, file docs/cursor-work/sql/E255_movein_migrator_work_queue.sql)
P-11 a source count is kept once and never changed (gate id BL-AWAM-MIGRATOR-P-11, file docs/cursor-work/sql/E255_movein_migrator_work_queue.sql)
P-12 counts from the walled garden item rows, never from the worker (gate id BL-AWAM-MIGRATOR-P-12, file docs/cursor-work/sql/E255_movein_migrator_work_queue.sql)
P-13 review fix: planned but uncounted folder is never verified (gate id BL-AWAM-MIGRATOR-P-13, file docs/cursor-work/sql/E255_movein_migrator_work_queue.sql)
P-14 refresh writes real counts into movein_mailboxes (gate id BL-AWAM-MIGRATOR-P-14, file docs/cursor-work/sql/E255_movein_migrator_work_queue.sql)
P-15 the staff queue: case number, mailbox number, clock, no company or address (gate id BL-AWAM-MIGRATOR-P-15, file docs/cursor-work/sql/E255_movein_migrator_work_queue.sql)
P-16 only the SHA-256 of a staff identity is kept (gate id BL-AWAM-MIGRATOR-P-16, file docs/cursor-work/sql/E255_movein_migrator_work_queue.sql)
P-17 the customer's board of his own move (gate id BL-AWAM-MIGRATOR-P-17, file docs/cursor-work/sql/E255_movein_migrator_work_queue.sql)
P-18 too-large messages confirmed by the customer (gate id BL-AWAM-MIGRATOR-P-18, file docs/cursor-work/sql/E255_movein_migrator_work_queue.sql)
P-19 the data-verified wall closes the empty-list loophole (gate id BL-AWAM-MIGRATOR-P-19, file docs/cursor-work/sql/E255_movein_migrator_work_queue.sql)
P-20 review fix: no jump past data verified (gate id BL-AWAM-MIGRATOR-P-20, file docs/cursor-work/sql/E255_movein_migrator_work_queue.sql)
P-21 signed heads kept only after size, root and SHA-512 recomputed, both signatures in shape (gate id BL-AWAM-MIGRATOR-P-21, file docs/cursor-work/sql/E255_movein_migrator_work_queue.sql)
P-22 RFC 9162 receipt of a move line (gate id BL-AWAM-MIGRATOR-P-22, file docs/cursor-work/sql/E255_movein_migrator_work_queue.sql)
P-23 drift census (gate id BL-AWAM-MIGRATOR-P-23, file docs/cursor-work/sql/E255_movein_migrator_work_queue.sql)
P-24 DDL guard (gate id BL-AWAM-MIGRATOR-P-24, file docs/cursor-work/sql/E255_movein_migrator_work_queue.sql)
P-25 property sweep in the selftest (gate id BL-AWAM-MIGRATOR-P-25, file docs/cursor-work/sql/E255_movein_migrator_work_queue.sql)
P-26 parity: old code untouched (gate id BL-AWAM-MIGRATOR-P-26, file docs/cursor-work/sql/E255_movein_migrator_work_queue.sql)
P-27 install line on the E225 ledger (gate id BL-AWAM-MIGRATOR-P-27, file docs/cursor-work/sql/E255_movein_migrator_work_queue.sql)
P-28 CHECK proves the loophole is closed on the live database (gate id BL-AWAM-MIGRATOR-P-28, file docs/cursor-work/sql/CHECK_E255.sql)
P-29 research list by region, inspiration only (gate id BL-AWAM-MIGRATOR-P-29, file docs/claude/MIGRATOR-PHASE-P-RESEARCH-AND-PLAN-21DEC.md)
P-30 the original Anexomail design (gate id BL-AWAM-MIGRATOR-P-30, file docs/claude/MIGRATOR-PHASE-P-RESEARCH-AND-PLAN-21DEC.md)

PLANNED, NO GATE ID YET (an id is added only with its code):
- Rust: report EXISTS per folder to movein_mig_folder_report255, call movein_mig_refresh255, sign the move head Ed25519 AND ML-DSA-65
- attachment files, contacts (CardDAV), calendars (CalDAV)
- Gmail daily download budget planner (2,500 MB a day), post-switch fetch window
- Hub staff queue screen (Hub lane, demo first, Hub freeze)
- Microsoft 365 by OAuth: only on his word (vendor law)
