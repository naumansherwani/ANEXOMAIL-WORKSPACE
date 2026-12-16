# AWAM calendar counts by package: FEATURE CHECKLIST (C series), 17 Dec 2026

Side: AWAM. Phase: BL-AWAM-TI (strict tier isolation) under BL-AWAM-BPS / P10. No new number.

His words (17 Dec 2026 01:33 PKT, on the advice table): "100 (aaj unlimited, IS KO CHNAGE KERO 50)"; "BUSINESS AUR BUSINESS PRO KO UNLIMITED NAHI MILE GA UNLIMITED SIRF BUSINESS PREMIUM AUR BUSINESS MAX MAIN HOGA. TUMHARA GRAPH MUJHE LIKE KIYA HAI TABLE APPROVED HAI CODES LIKHO. REAL CODES LIKHO."

The full table and the state of each line: docs/claude/AWAM-TIER-ISOLATION-CHECKLIST-17DEC.md (section C series).

| Line | Feature | Code files | Gate ids | State |
|---|---|---|---|---|
| C1 | Public booking links: Business 20, Business Pro 50, unlimited only Business Premium and Business Max | docs/cursor-work/sql/E248_calendar_counts_by_package.sql, CHECK_E248.sql, src/lib/plan-surface.ts, src/lib/plans.ts | BL-AWAM-TI-39, 43, 47 | IN CODE, not installed |
| C2 | Meeting rooms: Business 10, Business Pro 50, unlimited only Business Premium and Business Max | E248_calendar_counts_by_package.sql, server/rust/rooms_glue.rs, src/lib/rooms.ts, src/components/app/calendar/RoomsSettings.tsx | BL-AWAM-TI-40, 41, 42, 44, 45, 46 | IN CODE, not installed |
| C3 | Find a time / Overlap: 60, 570, whole company | none (the user caps of E201 / E238 already hold it) | - | already true |
| C4 | Signed record of every meeting change (Ed25519 + ML-DSA-65 receipt), Premium and Max only | E249_meeting_record_and_cost.sql, server/rust/calrec_core.rs, server/rust/calrec_glue.rs, src/lib/meeting-record.ts | BL-AWAM-TI-48..87 | IN CODE, not installed (AWAM-MEETING-RECORD-COST-FEATURE-CHECKLIST-17DEC.md) |
| C5 | Company-wide meeting cost report, Premium and Max only | E249_meeting_record_and_cost.sql, server/rust/calrec_glue.rs, src/components/app/calendar/MeetingCostView.tsx | BL-AWAM-TI-48..87 | IN CODE, not installed |

Web search: none for C1 and C2: the numbers are his own word; the pattern is the repo's own (E246 one rule over three places, E238 the package of a company, E82 an advisory lock per room).

Rule 52: every real change of a number is one line on the E225 governance chain (SHA-256 AND SHA-512, head signed Ed25519 AND ML-DSA-65); walls ENABLE ALWAYS with their own SQLSTATE (P0E46 links, P0E48 rooms); advisory lock per company; DDL guards; rolled-back selftest with refusals; the engine answer of rooms.list travels the signed calendar road.
