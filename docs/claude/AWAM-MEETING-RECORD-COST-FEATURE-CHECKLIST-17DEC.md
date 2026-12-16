# AWAM C4 signed meeting record and C5 company meeting cost: FEATURE CHECKLIST, 17 Dec 2026

Side: AWAM. Phase: BL-AWAM-TI (strict tier isolation) under BL-AWAM-BPS / P10. No new number.

His words (17 Dec 2026 02:34 PKT): "SHURU KERO REAL CODES RULE 52 APPLY KERO GATES KO CHECK LIST DO EK BHI NAHI CHODO." (02:47) "E249 SQL DUINIYA KO HILA DAI YEH ITNA ADVANCE SQL LIKHO." (02:53) "WIRE KERO REAL WORKING BANAO YEH PHASE GREEN KERO."

Packages: Business Premium and Business Max only. Basic, Pro, Business, Business Pro see nothing of it (strict tier isolation, no preview, no lock).

Code files: docs/cursor-work/sql/E249_meeting_record_and_cost.sql, docs/cursor-work/sql/CHECK_E249.sql, server/rust/calrec_core.rs, server/rust/calrec_glue.rs, src/lib/meeting-record.ts, src/components/app/calendar/MeetingRecord.tsx, src/components/app/calendar/MeetingCostView.tsx, src/routes/app.analytics.meeting-cost.tsx. Gate ids BL-AWAM-TI-48..87 (every line found in code; the long line list is in docs/claude/AWAM-TIER-ISOLATION-CHECKLIST-17DEC.md).

| Line | Feature | State |
|---|---|---|
| MR-1 | Every meeting change of a Premium or Max company is one line of an append-only record, chained with SHA-256 AND SHA-512, checked by the database on write (E249 calendar_record249, guard P0E49, ENABLE ALWAYS) | IN CODE, not installed |
| MR-2 | A meeting is never blocked by the record: a fault writes a gap line (calendar_record_gap249) | IN CODE, not installed |
| MR-3 | RFC 9162 Merkle inclusion proof for one line (calendar_proof249) and consistency proof between two heads (calendar_consistency249) | IN CODE, not installed |
| MR-4 | Signed head: Ed25519 AND ML-DSA-65 over the record root and size, stored once per size (calrec_glue.rs signed_head, ansign sign_statement) | IN CODE, not installed |
| MR-5 | The browser's Rust WASM kernel checks the line hashes, the proof and both head signatures; four ticks only when every check passes, a failed check shows no tick (src/lib/meeting-record.ts) | IN CODE, not installed |
| MR-6 | Receipt download (line, proof, signed head) the company can check offline | IN CODE, not installed |
| MC-1 | Company meeting cost: hours, cost, recurring meetings, by department; owner or admin only; 366 days and 5,000 meetings at most; no addresses in the answer (calendar_cost_rows249, calendar.cost.report) | IN CODE, not installed |
| MC-2 | Export CSV with the OWASP formula guard (csvCell) | IN CODE, not installed |
| MC-3 | Hours without a rate are counted apart as unpriced, never invented | IN CODE, not installed |

WEB SEARCH features used: RFC 9162 (Certificate Transparency 2.0) tree hash, inclusion and consistency proofs; FIPS 204 ML-DSA-65; RFC 8032 Ed25519; OWASP CSV injection guidance.

RULE 52 advance technology: Rust engine doors, Ed25519 AND ML-DSA-65 signed head, SHA-256 AND SHA-512 chain, RFC 9162 proofs, the Rust WASM kernel verifies in the browser before anything is shown; signed answers on the WebTransport road with the signed HTTP/3 fallback.
