# WAVE B = AW-FOUNDATION (P7-BASE) FEATURE CHECKLIST (13 Dec 2026). Every line with a gate id BL-AWAM-BASE-n is looked for INSIDE the file named.

| No | Feature | Where | State |
|---|---|---|---|
| BASE-1 | B0 read-only look: the 14 tables of settings, security proof and CRM (shape, rows, row level security, company column, client write rights, due schedules, rows without a company, can_approve, domain tables); prints no secret | docs/cursor-work/server/wave-b-look.sh | IN CODE, tested on a scratch database built from the real snapshot shapes |
| BASE-2 | The technology of the wave (B-T1 to B-T8) is written before any wave B code | docs/claude/AWAM-WAVEB-B0-AUDIT-13DEC.md | WRITTEN |
| BASE-3 | The findings of the three Lovable files (W1..W8, S1..S6, C1..C7) are written, each with its fix | docs/claude/AWAM-WAVEB-B0-AUDIT-13DEC.md | WRITTEN |
| BASE-4 | The four decisions that need his word (D1..D4) are written | docs/claude/AWAM-WAVEB-B0-AUDIT-13DEC.md | WRITTEN |
| BASE-5 | PLANNED B1 settings: E234 (one door per change, ledger SHA-256 AND SHA-512, validation as data, claim of a due schedule, compare-and-set rollback), the Rust timer, settings. in the signed areas, six Rust twins | docs/cursor-work/sql/E234 + server/rust | planned, no gate id until the code exists |
| BASE-6 | PLANNED B2 security proof: E235 (company-verified domain only, brake, one transaction, chain with a lock), two Rust twins | planned | planned |
| BASE-7 | PLANNED B3 CRM: E236 (company filter in the database, approvals door with the four-eyes rule, assign door, ledger), nine Rust twins | planned | planned |
