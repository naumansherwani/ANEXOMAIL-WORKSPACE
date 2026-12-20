# M3-BL-AWAMMOVEIN FEATURE CHECKLIST (21 Dec 2026)

Gate checklist of step M3 (the customer answers the few questions and replies to the written plan). SIDE: AWAM. Rows 10 and 11, order 2 line 33. Nothing of the Hub is in it (the Hub card M5 comes after M3 and M4, on his haan of 21 Dec 03:25, with its own install). His words 21 Dec 2026 03:25: "M3 SHURU KERO ... DUNIYA KA ADVANCE SQL LIKHO"; 03:29: "RULE 52 KI AUR BHI ADVANCE TECHNOLOGY ADD KERO JAHAN PE FIT HOGI"; 03:36: "GATES SE LIST MATCH KERO". His blueprint line of M3: only the necessary questions: old provider, mailbox count, date window. Web search (pages kept in front, own words): Google Workspace migration guide (scope first, a date window), Microsoft FastTrack (the customer confirms the plan before any copy), W3C WAI forms tutorial (an error names the field and how to fix it), RFC 9162 (inclusion proof). Rule 52: SHA-256 AND SHA-512 chain checked by the database, both hashes of what the customer said on the line, RFC 9162 receipt, the doors on the signed road (Ed25519 AND ML-DSA-65, HMAC, the SHA-256 + SHA-512 seal, checked by the kernel). NOT in M3: the signed head and the receipt on the page (M4), the Hub card (M5).

M3-1 The customer names the old provider from a closed list. File: docs/cursor-work/sql/E252_movein_customer_answers_plan_reply.sql. Gate id: BL-AWAMMOVEIN-M3-1.
M3-2 A mailbox count is taken only inside the paid band; one more is refused, never silently accepted. File: docs/cursor-work/sql/E252_movein_customer_answers_plan_reply.sql. Gate id: BL-AWAMMOVEIN-M3-2.
M3-3 The date window: at least 7 days ahead. File: docs/cursor-work/sql/E252_movein_customer_answers_plan_reply.sql. Gate id: BL-AWAMMOVEIN-M3-3.
M3-4 The date window: 60 days or less, inside one year. File: docs/cursor-work/sql/E252_movein_customer_answers_plan_reply.sql. Gate id: BL-AWAMMOVEIN-M3-4.
M3-5 Every refusal is plain English with no address (W3C forms: name the field and how to fix it). File: docs/cursor-work/sql/E252_movein_customer_answers_plan_reply.sql. Gate id: BL-AWAMMOVEIN-M3-5.
M3-6 The answers chain: SHA-256 AND SHA-512, checked by the database when a line is written (Rule 52). File: docs/cursor-work/sql/E252_movein_customer_answers_plan_reply.sql. Gate id: BL-AWAMMOVEIN-M3-6.
M3-7 The chain walls are ENABLE ALWAYS (replica mode does not bypass). File: docs/cursor-work/sql/E252_movein_customer_answers_plan_reply.sql. Gate id: BL-AWAMMOVEIN-M3-7.
M3-8 What a customer said is append-only and written only through its door. File: docs/cursor-work/sql/E252_movein_customer_answers_plan_reply.sql. Gate id: BL-AWAMMOVEIN-M3-8.
M3-9 ONE accept per deal is a database wall. File: docs/cursor-work/sql/E252_movein_customer_answers_plan_reply.sql. Gate id: BL-AWAMMOVEIN-M3-9.
M3-10 The door re-checks the owner in the database under one lock per deal; a foreign deal answers like a missing one. File: docs/cursor-work/sql/E252_movein_customer_answers_plan_reply.sql. Gate id: BL-AWAMMOVEIN-M3-10.
M3-11 The chain line carries both hashes of the canonical answer text, never the words (Rule 52). File: docs/cursor-work/sql/E252_movein_customer_answers_plan_reply.sql. Gate id: BL-AWAMMOVEIN-M3-11.
M3-12 Every state change goes the one phase38 road (movein_transition): questions answered = Details received. File: docs/cursor-work/sql/E252_movein_customer_answers_plan_reply.sql. Gate id: BL-AWAMMOVEIN-M3-12.
M3-13 A brake: at most five versions of the answers. File: docs/cursor-work/sql/E252_movein_customer_answers_plan_reply.sql. Gate id: BL-AWAMMOVEIN-M3-13.
M3-14 ONE refused line per deal and reason in ten minutes (the chain is never flooded). File: docs/cursor-work/sql/E252_movein_customer_answers_plan_reply.sql. Gate id: BL-AWAMMOVEIN-M3-14.
M3-15 Accept moves the deal to Plan accepted through the phase38 road. File: docs/cursor-work/sql/E252_movein_customer_answers_plan_reply.sql. Gate id: BL-AWAMMOVEIN-M3-15.
M3-16 A move paid in full needs no invoice after the accept (E251 transition, still gated by the paid leg). File: docs/cursor-work/sql/E252_movein_customer_answers_plan_reply.sql. Gate id: BL-AWAMMOVEIN-M3-16.
M3-17 A change request needs words and is written into the deal history for the team. File: docs/cursor-work/sql/E252_movein_customer_answers_plan_reply.sql. Gate id: BL-AWAMMOVEIN-M3-17.
M3-18 A second click on Accept is not an error and writes nothing. File: docs/cursor-work/sql/E252_movein_customer_answers_plan_reply.sql. Gate id: BL-AWAMMOVEIN-M3-18.
M3-19 A receipt of any line with its RFC 9162 inclusion proof (E249 functions reused, web research RFC 9162). File: docs/cursor-work/sql/E252_movein_customer_answers_plan_reply.sql. Gate id: BL-AWAMMOVEIN-M3-19.
M3-20 Drift census: a row changed behind the wall is found by its hashes. File: docs/cursor-work/sql/E252_movein_customer_answers_plan_reply.sql. Gate id: BL-AWAMMOVEIN-M3-20.
M3-21 DDL guard: the mailbox rule may not be loosened, the walls may not be dropped. File: docs/cursor-work/sql/E252_movein_customer_answers_plan_reply.sql. Gate id: BL-AWAMMOVEIN-M3-21.
M3-22 Kill switch for the two doors. File: docs/cursor-work/sql/E252_movein_customer_answers_plan_reply.sql. Gate id: BL-AWAMMOVEIN-M3-22.
M3-23 Install line on the E225 ledger with SHA-256 AND SHA-512. File: docs/cursor-work/sql/E252_movein_customer_answers_plan_reply.sql. Gate id: BL-AWAMMOVEIN-M3-23.
M3-24 CHECK file: the drift census must be empty on live data. File: docs/cursor-work/sql/CHECK_E252.sql. Gate id: BL-AWAMMOVEIN-M3-24.
M3-25 Rust door movein.answers.set. File: server/rust/b5_glue.rs. Gate id: BL-AWAMMOVEIN-M3-25.
M3-26 Rust door movein.plan.reply. File: server/rust/b5_glue.rs. Gate id: BL-AWAMMOVEIN-M3-26.
M3-27 A refusal of the database keeps its code and plain sentence and gets its HTTP status. File: server/rust/b5_glue.rs. Gate id: BL-AWAMMOVEIN-M3-27.
M3-28 Before E252 is installed the door says not ready, never a made-up success. File: server/rust/b5_glue.rs. Gate id: BL-AWAMMOVEIN-M3-28.
M3-29 movein.deal carries what the person may answer or reply now. File: server/rust/b5_glue.rs. Gate id: BL-AWAMMOVEIN-M3-29.
M3-30 Pure shape rule of a calendar day in Rust. File: server/rust/b5_core.rs. Gate id: BL-AWAMMOVEIN-M3-30.
M3-31 The customer Move-In doors travel the signed road: Ed25519 AND ML-DSA-65, HMAC, SHA-256 + SHA-512 seal (Rule 52). File: server/rust/ansign_core.rs. Gate id: BL-AWAMMOVEIN-M3-31.
M3-32 The key page says the engine signs them. File: server/rust/ansign_glue.rs. Gate id: BL-AWAMMOVEIN-M3-32.
M3-33 The browser list of verified Move-In doors equals the server list. File: src/lib/answer-verify.ts. Gate id: BL-AWAMMOVEIN-M3-33.
M3-34 A verified Move-In write is never repeated on another road after a failed check. File: src/lib/rpc.ts. Gate id: BL-AWAMMOVEIN-M3-34.
M3-35 The hooks call the engine doors only (no older road). File: src/lib/movein.ts. Gate id: BL-AWAMMOVEIN-M3-35.
M3-36 A typing slip is told before sending, in the database's own sentences. File: src/lib/movein-m3.ts. Gate id: BL-AWAMMOVEIN-M3-36.
M3-37 Days are read from the text, never the browser clock. File: src/lib/movein-m3.ts. Gate id: BL-AWAMMOVEIN-M3-37.
M3-38 A technical error never reaches the customer. File: src/lib/movein-m3.ts. Gate id: BL-AWAMMOVEIN-M3-38.
M3-39 The page: Your details form with labels on every field and a 44 px Save button. File: src/components/app/movein/MoveInM3Panel.tsx. Gate id: BL-AWAMMOVEIN-M3-39.
M3-40 The page: Accept the plan. File: src/components/app/movein/MoveInM3Panel.tsx. Gate id: BL-AWAMMOVEIN-M3-40.
M3-41 The page: Ask for a change. File: src/components/app/movein/MoveInM3Panel.tsx. Gate id: BL-AWAMMOVEIN-M3-41.
M3-42 The panel is mounted only for a usable block of the caller's own deal. File: src/routes/app.movein.tsx. Gate id: BL-AWAMMOVEIN-M3-42.
