# M1-BL-AWAMMOVEIN FEATURE CHECKLIST (21 Dec 2026)

Gate checklist of step M1 (SQL E251). SIDE: AWAM. Rows 10 and 11, order 2 line 33. Nothing of the Hub is in it (the Hub card is M5, its own install, on his word). His words 21 Dec 2026 02:24 "YEH DUNIYA KA ADVANCE SQL LIKHO RULE 52 KI KAUN SI TECHNOLOGY ADD HOGI" and 02:34 "YEH EK BHI LINE MISS NAHI EK BHI WORD MISS NAHI HOGA. YEH EK EK LINE GATES KO DO". The gate (CHECKLIST IN CODE, strict) finds every line below in a CODE line of the named file, never in a comment; status ok only after the scratch PostgreSQL 16 proof (run twice, selftest twice, CHECK 20 of 20, reverse test, wall probes).

His ten lines (word for word in the reply of 21 Dec 02:30): 1 trigger, ENABLE ALWAYS, advisory lock, unique index; 2 pence check with billing_to_minor250, no deal on a wrong amount, review alert; 3 both legs paid by the old movein_sync_payments, unchanged; 4 first free month by the old movein_book_slot, unchanged, else the waitlist position said plainly; 5 Step N of 11 in plain English, the steps as data; 6 SHA-256 AND SHA-512 chain, RFC 9162 Merkle receipt with E249, Ed25519 AND ML-DSA-65 signed heads; 7 guest checkout joins the account, second trigger branch; 8 repair sweep, dry run first, drift census; 9 forced RLS, RESTRICTIVE deny, DDL guard, no line changed or removed; 10 parity proof, selftest with refusals, the file runs twice, reverse test.

M1-1 A paid Move-In opens its deal by itself: the trigger on billing_intents (his line 1). File: docs/cursor-work/sql/E251_movein_paid_deal_opens_itself.sql. Gate id: BL-AWAMMOVEIN-M1-1.
M1-2 The trigger is ENABLE ALWAYS: replica mode does not bypass it (his line 1). File: docs/cursor-work/sql/E251_movein_paid_deal_opens_itself.sql. Gate id: BL-AWAMMOVEIN-M1-2.
M1-3 One advisory lock per intent (his line 1). File: docs/cursor-work/sql/E251_movein_paid_deal_opens_itself.sql. Gate id: BL-AWAMMOVEIN-M1-3.
M1-4 ONE deal per paid intent: unique index, a database wall (his line 1). File: docs/cursor-work/sql/E251_movein_paid_deal_opens_itself.sql. Gate id: BL-AWAMMOVEIN-M1-4.
M1-5 The payment is matched to the band price in pence: E250 billing_to_minor250 (ISO 4217) reused (his line 2). File: docs/cursor-work/sql/E251_movein_paid_deal_opens_itself.sql. Gate id: BL-AWAMMOVEIN-M1-5.
M1-6 A wrong amount opens no deal: a critical review alert (his line 2). File: docs/cursor-work/sql/E251_movein_paid_deal_opens_itself.sql. Gate id: BL-AWAMMOVEIN-M1-6.
M1-7 Both phase37 legs paid by the one payment through the existing movein_sync_payments, unchanged (his line 3). File: docs/cursor-work/sql/E251_movein_paid_deal_opens_itself.sql. Gate id: BL-AWAMMOVEIN-M1-7.
M1-8 The final leg says the same full payment covered it (phase38 one-intent-per-leg kept) (his line 3). File: docs/cursor-work/sql/E251_movein_paid_deal_opens_itself.sql. Gate id: BL-AWAMMOVEIN-M1-8.
M1-9 Slot: the first free month inside 12 months (his line 4). File: docs/cursor-work/sql/E251_movein_paid_deal_opens_itself.sql. Gate id: BL-AWAMMOVEIN-M1-9.
M1-10 Slot booked by the existing movein_book_slot, unchanged (his line 4). File: docs/cursor-work/sql/E251_movein_paid_deal_opens_itself.sql. Gate id: BL-AWAMMOVEIN-M1-10.
M1-11 Else the waitlist with its position, said plainly (his line 4). File: docs/cursor-work/sql/E251_movein_paid_deal_opens_itself.sql. Gate id: BL-AWAMMOVEIN-M1-11.
M1-12 Step N of 11 for the customer: the steps live as DATA (E226 way) (his line 5). File: docs/cursor-work/sql/E251_movein_paid_deal_opens_itself.sql. Gate id: BL-AWAMMOVEIN-M1-12.
M1-13 The customer read shows step N of 11 in plain English (his line 5). File: docs/cursor-work/sql/E251_movein_paid_deal_opens_itself.sql. Gate id: BL-AWAMMOVEIN-M1-13.
M1-14 Every step one line on a chain checked with SHA-256 AND SHA-512 (his line 6). File: docs/cursor-work/sql/E251_movein_paid_deal_opens_itself.sql. Gate id: BL-AWAMMOVEIN-M1-14.
M1-15 RFC 9162 Merkle receipt with the E249 functions reused (his line 6). File: docs/cursor-work/sql/E251_movein_paid_deal_opens_itself.sql. Gate id: BL-AWAMMOVEIN-M1-15.
M1-16 Signed heads stored only with Ed25519 AND ML-DSA-65 in shape (his line 6). File: docs/cursor-work/sql/E251_movein_paid_deal_opens_itself.sql. Gate id: BL-AWAMMOVEIN-M1-16.
M1-17 Guest checkout: the deal joins the account when it is claimed, a second trigger branch (his line 7). File: docs/cursor-work/sql/E251_movein_paid_deal_opens_itself.sql. Gate id: BL-AWAMMOVEIN-M1-17.
M1-18 No payment is lost: the repair sweep, dry run first (his line 8). File: docs/cursor-work/sql/E251_movein_paid_deal_opens_itself.sql. Gate id: BL-AWAMMOVEIN-M1-18.
M1-19 Drift census (his line 8). File: docs/cursor-work/sql/E251_movein_paid_deal_opens_itself.sql. Gate id: BL-AWAMMOVEIN-M1-19.
M1-20 Walls: forced RLS (his line 9). File: docs/cursor-work/sql/E251_movein_paid_deal_opens_itself.sql. Gate id: BL-AWAMMOVEIN-M1-20.
M1-21 Walls: RESTRICTIVE deny for client roles (his line 9). File: docs/cursor-work/sql/E251_movein_paid_deal_opens_itself.sql. Gate id: BL-AWAMMOVEIN-M1-21.
M1-22 Walls: DDL guard (his line 9). File: docs/cursor-work/sql/E251_movein_paid_deal_opens_itself.sql. Gate id: BL-AWAMMOVEIN-M1-22.
M1-23 Walls: no line is ever changed or removed (his line 9). File: docs/cursor-work/sql/E251_movein_paid_deal_opens_itself.sql. Gate id: BL-AWAMMOVEIN-M1-23.
M1-24 Parity proof: phase37, phase39 and billing_intent_confirm stay exactly as they were (his line 10). File: docs/cursor-work/sql/E251_movein_paid_deal_opens_itself.sql. Gate id: BL-AWAMMOVEIN-M1-24.
M1-25 Selftest with refusal tests (his line 10). File: docs/cursor-work/sql/E251_movein_paid_deal_opens_itself.sql. Gate id: BL-AWAMMOVEIN-M1-25.
M1-26 The file runs twice: once only by the intake record (his line 10). File: docs/cursor-work/sql/E251_movein_paid_deal_opens_itself.sql. Gate id: BL-AWAMMOVEIN-M1-26.
M1-27 Reverse test: the CHECK demands an empty drift census (his line 10). File: docs/cursor-work/sql/CHECK_E251.sql. Gate id: BL-AWAMMOVEIN-M1-27.
M1-28 Kill switch (Rule 52 L). File: docs/cursor-work/sql/E251_movein_paid_deal_opens_itself.sql. Gate id: BL-AWAMMOVEIN-M1-28.
M1-29 A paid deal and its money link never change (Rule 52 L). File: docs/cursor-work/sql/E251_movein_paid_deal_opens_itself.sql. Gate id: BL-AWAMMOVEIN-M1-29.
M1-30 A fault never blocks the payment (Rule 52 L). File: docs/cursor-work/sql/E251_movein_paid_deal_opens_itself.sql. Gate id: BL-AWAMMOVEIN-M1-30.
M1-31 Install line on the E225 ledger with SHA-256 AND SHA-512 (Rule 52 S). File: docs/cursor-work/sql/E251_movein_paid_deal_opens_itself.sql. Gate id: BL-AWAMMOVEIN-M1-31.
M1-32 Web search, Stripe Fulfill orders and Polar order.paid: fulfil once, a second call answers the first. File: docs/cursor-work/sql/E251_movein_paid_deal_opens_itself.sql. Gate id: BL-AWAMMOVEIN-M1-32.
M1-33 Web search, Google Workspace migration guide: scope first, the mailbox count starts at the band floor until the customer answers. File: docs/cursor-work/sql/E251_movein_paid_deal_opens_itself.sql. Gate id: BL-AWAMMOVEIN-M1-33.
M1-34 Web search, Microsoft FastTrack: the customer sees the step and the next action. File: docs/cursor-work/sql/E251_movein_paid_deal_opens_itself.sql. Gate id: BL-AWAMMOVEIN-M1-34.

Web search (pages read 21 Dec 2026, own words): Stripe Fulfill orders (one fulfil function, safe to call many times, never fulfil twice); Polar order docs (order.paid for a one-time product, the same order id on every retry); Microsoft FastTrack data migration (Plan, Configure, Schedule, Migrate, Monitor and report; the customer sees the step); Google Workspace migration guide (scope first, a date window, the old system stays readable); RFC 9162 (inclusion and consistency proofs); ISO 4217 (minor units).

Rule 52: S = SHA-256 AND SHA-512 chain checked by the database, RFC 9162 receipts, heads signed Ed25519 AND ML-DSA-65 by the Polar engine signer, install line on E225 with both hashes; M = not applicable; L = ENABLE ALWAYS walls, forced RLS, RESTRICTIVE deny, advisory lock, kill switch, drift census, self-audit, DDL guard, selftest with refusals, property sweep, parity proof.

Proof (scratch PostgreSQL 16, real phase37, phase38, phase39, phase46 price, E250, E249 Merkle functions, E225 ledger stub): E251 ran twice, selftest passed twice; CHECK_E251 20 of 20 true; reverse test: trigger dropped with the guard off, a paid intent got no deal, the drift census showed it and the self-audit went false; the file was run again, the repair sweep (dry run 1, then apply) opened the deal, drift empty, CHECK 20 of 20; wall probes: dropping the trigger refused by the DDL guard, replica mode could not change a paid deal, the authenticated role could not read the chain.

State: IN CODE and proven in the sandbox; NOT run on his server; NOT GREEN until his sql-run paste and CHECK_E251 all true.
