# M4 checklist (BL-AWAMMOVEIN-M4): signed receipts of every Move-In step

SIDE: AWAM, rows 10 and 11, order 2 line 33, step M4 (21 Dec 2026). His line: Har stage badalne par customer ko Ed25519 aur ML-DSA-65 se sign ki hui raseed.

Web search (21 Dec 2026, pages read and kept in front): RFC 9162 signed tree head and inclusion proof; C2SP tlog-checkpoint (a signer never signs a smaller tree); FIPS 204 ML-DSA-65 and RFC 8032 Ed25519 (hybrid: both must verify).
Rule 52: S = chain SHA-256 AND SHA-512, head signed Ed25519 AND ML-DSA-65, RFC 9162 proof, kernel check on the device; M = N/A; L = walls ENABLE ALWAYS, forced RLS, DDL guard, drift census, selftest, parity.

M4-1 every step change is one line of its own chain (gate id BL-AWAMMOVEIN-M4-1, file docs/cursor-work/sql/E253_movein_signed_stage_receipts.sql)
M4-2 SHA-256 AND SHA-512 checked by the database when a line is written (gate id BL-AWAMMOVEIN-M4-2, file docs/cursor-work/sql/E253_movein_signed_stage_receipts.sql)
M4-3 the step of a line is the step of its state in the 11-step map (gate id BL-AWAMMOVEIN-M4-3, file docs/cursor-work/sql/E253_movein_signed_stage_receipts.sql)
M4-4 the watcher writes a line for every move of the deal (gate id BL-AWAMMOVEIN-M4-4, file docs/cursor-work/sql/E253_movein_signed_stage_receipts.sql)
M4-5 the watcher is ENABLE ALWAYS (gate id BL-AWAMMOVEIN-M4-5, file docs/cursor-work/sql/E253_movein_signed_stage_receipts.sql)
M4-6 a watcher fault never blocks a move; it is kept as a gap row (gate id BL-AWAMMOVEIN-M4-6, file docs/cursor-work/sql/E253_movein_signed_stage_receipts.sql)
M4-7 snapshot and repair: a step without its line gets one honest snapshot line (gate id BL-AWAMMOVEIN-M4-7, file docs/cursor-work/sql/E253_movein_signed_stage_receipts.sql)
M4-8 a head is kept only with BOTH signatures in shape (gate id BL-AWAMMOVEIN-M4-8, file docs/cursor-work/sql/E253_movein_signed_stage_receipts.sql)
M4-9 the database recomputes the root before it keeps a head (gate id BL-AWAMMOVEIN-M4-9, file docs/cursor-work/sql/E253_movein_signed_stage_receipts.sql)
M4-10 heads only grow (gate id BL-AWAMMOVEIN-M4-10, file docs/cursor-work/sql/E253_movein_signed_stage_receipts.sql)
M4-11 heads for the two customer chains: steps and answers (M3) (gate id BL-AWAMMOVEIN-M4-11, file docs/cursor-work/sql/E253_movein_signed_stage_receipts.sql)
M4-12 the receipt proof is at the newest SIGNED size (proof and head always agree) (gate id BL-AWAMMOVEIN-M4-12, file docs/cursor-work/sql/E253_movein_signed_stage_receipts.sql)
M4-13 RFC 9162 inclusion proof with the E249 functions (gate id BL-AWAMMOVEIN-M4-13, file docs/cursor-work/sql/E253_movein_signed_stage_receipts.sql)
M4-14 the owner is re-checked in the database; a foreign deal answers like a missing one (gate id BL-AWAMMOVEIN-M4-14, file docs/cursor-work/sql/E253_movein_signed_stage_receipts.sql)
M4-15 drift census: a step without its line, a head that does not fit (gate id BL-AWAMMOVEIN-M4-15, file docs/cursor-work/sql/E253_movein_signed_stage_receipts.sql)
M4-16 DDL guard (gate id BL-AWAMMOVEIN-M4-16, file docs/cursor-work/sql/E253_movein_signed_stage_receipts.sql)
M4-17 parity proof (gate id BL-AWAMMOVEIN-M4-17, file docs/cursor-work/sql/E253_movein_signed_stage_receipts.sql)
M4-18 CHECK file (gate id BL-AWAMMOVEIN-M4-18, file docs/cursor-work/sql/CHECK_E253.sql)
M4-19 the head statement path (gate id BL-AWAMMOVEIN-M4-19, file server/rust/b5_core.rs)
M4-20 the head text, equal to SQL and browser (gate id BL-AWAMMOVEIN-M4-20, file server/rust/b5_core.rs)
M4-21 the engine signs the head with Ed25519 AND ML-DSA-65 (gate id BL-AWAMMOVEIN-M4-21, file server/rust/b5_glue.rs)
M4-22 the signed head is kept through the database door (gate id BL-AWAMMOVEIN-M4-22, file server/rust/b5_glue.rs)
M4-23 door movein.receipts (gate id BL-AWAMMOVEIN-M4-23, file server/rust/b5_glue.rs)
M4-24 door movein.receipt (steps and answers) (gate id BL-AWAMMOVEIN-M4-24, file server/rust/b5_glue.rs)
M4-25 the receipt doors travel the signed road (gate id BL-AWAMMOVEIN-M4-25, file server/rust/ansign_core.rs)
M4-26 browser list equals server list (gate id BL-AWAMMOVEIN-M4-26, file src/lib/answer-verify.ts)
M4-27 the browser rebuilds the line text itself (gate id BL-AWAMMOVEIN-M4-27, file src/lib/movein-receipt.ts)
M4-28 RFC 9162 proof checked on the device (gate id BL-AWAMMOVEIN-M4-28, file src/lib/movein-receipt.ts)
M4-29 BOTH signatures checked by the kernel (gate id BL-AWAMMOVEIN-M4-29, file src/lib/movein-receipt.ts)
M4-30 the panel on the customer page (gate id BL-AWAMMOVEIN-M4-30, file src/components/app/movein/MoveInReceipts.tsx)
M4-31 mounted for every package (no plan limit) (gate id BL-AWAMMOVEIN-M4-31, file src/routes/app.movein.tsx)
M4-32 cross vector: a real head signed by the server code, checked by the kernel (gate id BL-AWAMMOVEIN-M4-32, file web-wasm/src/movein_vector.txt)
