
# AWAM BILLING FINAL BLUEPRINT (20 Dec 2026, his haan 03:22 PKT)

SIDE: AWAM. Rows 10 (Bun zero, billing part) and 11 (Polar) of docs/claude/AWAM-IMPLEMENTATION-ORDER-SOURCE-OF-TRUTH-13DEC.md. No new phase number: P1..P8 and B1..B5 are SUB-PHASES of rows 10 and 11, and the old G1..G11 are now sub-steps INSIDE the P sub-phase they belong to.

THIS FILE IS THE ONE WE WORK FROM. It merges and replaces, for the work order, AWAM-BILLING-AUTO-ACTIVATE-DESIGN-17DEC.md (sections 1 to 8 stay as history) and AWAM-BILLING-SYNC-RUST-PLAN-17DEC.md (B rows stay as history).

## 0. His words (verbatim meaning, STANDING)

- 20 Dec 03:22: "YEH SAB MERI HAAN HAI" = G1 and G2 corrections, G6..G11, and P1..P8 code inside polar-rust-payment are approved.
- 20 Dec 03:22: "MERE EXISTING SYSTEM POLAR RUST PAYMENT PM2 MAIN BANA HUWA HAI IS KO NO TOUCH BUS KO HUMNE ADVANCE EXTEND KERNA HAI YEHI HUMRA ULTIMATE GOAL HAI."
- 17 Dec 06:13: the server keeps working while Supabase sleeps; everything new is built inside the same pm2 polar-rust-payment (server/rust/polar-payment, port 3400), never in Bun, never a new program.
- 20 Dec 03:06: D1 yearly plans and Move-In switch on by themselves; D2 Claude's final decision on old checkouts; D3 the safety sweep every 60 seconds.
- The banned word of the gate is never written in this work; the Polar message is called "Polar's signed payment message" and its table "the Polar inbox table (phase50)".

## 1. NO TOUCH, EXTEND ONLY (how it is kept, checkable)

| What | Rule |
|---|---|
| Every existing line of main.rs and pcp.rs | never changed, never deleted |
| New work | NEW files only: activate.rs, journal.rs, sweep.rs, checks.rs (pure rules with tests) |
| main.rs | only ADDED lines: `mod` lines, one `tokio::spawn` line per new loop, new `.route` lines for new paths |
| /health, /ready, /metrics | stay as they are; the new numbers get NEW paths /ready/activation and /metrics/activation |
| The existing worker | not changed: the new activation loop READS the finished files in wal/done (kept 14 days) and writes its own marker folder wal/activated |
| deploy.sh | one ADDED line so it copies the new .rs files too (today it copies only Cargo.toml, main.rs, pcp.rs; without this the new files would never reach the server) |
| Proof | a gate check compares the old main.rs lines: every old line must still be there in the same order |

## 2. THE P SUB-PHASES, WITH THEIR G STEPS INSIDE

### P1 Switch the account on by itself
- P1.1 New activation loop reads finished payment messages (order.paid for one-time, subscription.active for a new or recovered subscription) from wal/done; Supabase asleep = the work waits on disk and runs when it wakes.
- P1.2 It calls the existing SQL door billing_intent_confirm (phase43, lock, already-entitled check) with the intent id from the checkout metadata.
- P1.3 (D1) Yearly plans and Move-In go the same road. Move-In then follows section 5.
- P1.4 (G4) Until P5 and P6 pass, the screen says "Verifying payment", features stay locked.
- P1.5 (G7) Order of events by Polar's own timestamps and status, never our clock, never arrival order.
- P1.6 (G11) Verifying longer than 15 minutes: a contact line for the customer and a count alert to the Hub.

### P2 Never lose a payment
- P2.1 Files in wal/dead are retried once a day for 30 days (today they stop after 8 tries), then they stay in dead for ever with an alert, never deleted.
- P2.2 (G5) A file that came back from dead gets the marker recovered_from_dead.

### P3 Ask Polar for the truth (replaces Bun B2)
- P3.1 (D3) Checkouts younger than 24 hours are asked every 60 seconds; older ones hourly.
- P3.2 Also one-time orders (Move-In, Priority Support) and paging past 100 (today: subscriptions only, first 100).
- P3.3 (G9) Stays under Polar's 500 requests a minute, waits as long as Retry-After says on 429.
- P3.4 (D2) An expired checkout becomes state abandoned: row kept, one ledger line, marker expired_at_polar. The 56 old ones are marked by this step. Later a "finish your plan" line on the Billing page of the 17 account holders opens a NEW checkout; the 39 visitors are not contacted.
- P3.5 (G5) A payment found only by asking gets the marker recovered_via_poll; a normal one arrived_via_event.
- P3.6 (NEW, web 20 Dec) Polar switches our receiving address off after 10 failed messages in a row and skips the rest. P3 still finds those payments by asking, and an alert says: switch it on in the Polar dashboard and redeliver.

### P4 Our own record on our own disk (Rule 52)
- P4.1 Every switch-on, refusal and retry is a line on a SHA-256 AND SHA-512 chain in a local file.
- P4.2 (G3) The head of the chain is signed with Ed25519 AND ML-DSA-65 with this program's own keys (key id in every head), OFF the answer path, with an alert if signing stops.
- P4.3 Later the heads are copied to the E225 system ledger.

### P5 Check before switching on
- P5.1 (G2) First product id AND price id, then the order's real amount in minor units (pence) and currency GBP (discount and tax make the list price wrong).
- P5.2 (G2) A mismatch goes to state stuck for review with an alert; never switched on quietly, never refused quietly.
- P5.3 This needs one SQL extension E250 (billing_intent_confirm today raises an error on a mismatch instead of stuck, and knows no price id): written at SQL Super Advance level, his SQL line.

### P6 Only once, and the right order
- P6.1 (G6) The once-only key is the message id Polar sends (the same on every retry; the engine already stores it as event_id) plus the Polar order id, kept for ever.
- P6.2 (G1) "Only forward" per Polar subscription or order id by Polar's modified time (never per account for ever, so a customer who cancels and subscribes again is switched on).
- P6.3 (G8) A refund or chargeback ends the account at its paid-up end, ledger line, no data deleted. The Polar docs do not say a refund ends access by itself, so this is our rule.
- P6.4 Access ends on subscription.revoked, not on subscription.canceled (Polar docs).

### P7 See it at once
- P7.1 New /ready/activation and /metrics/activation: how many payments wait, how old the oldest is, dead count, last sweep time.

### P8 Safe way back
- P8.1 One env line switches all of P1..P7 off; the old page road keeps working.
- P8.2 (G10) Sandbox and live keys are never mixed; the program refuses to start if they are.

## 3. THE B SUB-PHASES (the 5 Bun-only billing routes)

| # | Route | Where it goes |
|---|---|---|
| B1 | "Checkout done?" page | main Rust engine (server/rust), same SQL doors, signed answer checked by the kernel |
| B2 | every-minute Bun job | REPLACED by P3 inside polar-rust-payment; Bun B2 retired only after P3 is GREEN and his word |
| B3 | checkout for an account | main Rust engine: intent row first (billing_intent_open), then the Polar checkout through the engine's existing sealed internal road on 3400 (the b6 portal pattern); if that road cannot carry the intent id, the same call Bun makes today, decided by reading at B3 start |
| B4 | checkout for a visitor | same as B3 with billing_guest_intent_open |
| B5 | plan up or down | last; old plan ends only after the new one is paid (existing polar_plan_replacements and the engine's replace loop) |

Every B answer is signed (Ed25519 AND ML-DSA-65 plus the session seal) and checked by the Rust WASM kernel; no proof = no checkout opened. Same Pay pressed twice = the same checkout (idempotency key), never a second charge. Trial is not in this plan.

## 4. ORDER OF WORK (each its own install and live look)

1. E250 (SQL): stuck on mismatch, price id, amount in minor units. His SQL line.
2. P5 + P6 rules as pure Rust with tests (checks.rs).
3. P4 journal (journal.rs).
4. P1 activation loop (activate.rs).
5. P2 dead retry.
6. P3 sweep (sweep.rs); then the 56 are marked abandoned.
7. P7 new paths, P8 off switch.
8. Install: his existing line `cd /opt/anexomail-web && git pull && bash server/rust/polar-payment/deploy.sh`, then /health, /ready, /ready/activation pasted.
9. One real test payment by HIS hands (I never press Pay). GREEN only after it switches on by itself with the page closed.
10. B1, B3, B4, B5 in the main Rust engine (WEB line), each with his live test.
11. Bun B2 and the 5 Bun routes retired only after GREEN and his word.

## 5. MOVE-IN AFTER PAYMENT (D1)

P1 confirms the Move-In intent; the payment gate and the monthly slot happen by themselves (waitlist said plainly); the customer's Move-In page goes "Step 1 of N"; the Hub Managed Move-In card shows only count and stage, staff look inside only after the customer's passkey consent (existing door), every look is a chain line, staff never write company tables; a signed receipt at every stage; refund by Polar's message. Hub card wiring = a separate step on his word.

## 6. WEB FACTS USED (all in the plan above)

| Source | Fact | Used in |
|---|---|---|
| Stripe, Fulfill orders (17 Dec) | one fulfil function, safe to repeat, called by the event AND the landing page; the landing page alone is never enough | P1 |
| Stripe, Recover abandoned carts (20 Dec) | a checkout expires (24 h default); expired = abandoned; recovery = a NEW checkout; contact only with consent | P3.4 |
| Polar checkout API (20 Dec) | 500 requests a minute live, 100 sandbox, 429 with Retry-After | P3.3 |
| Polar delivery docs (20 Dec, NEW) | 10 tries, at most 20 minutes apart, answer within 10 s; switched off after 10 failed in a row, then events skipped; order not guaranteed; duplicates happen; dedupe on the message id | P3.6, P6.1, P1.5 |
| Polar events docs (20 Dec, NEW) | order.paid for one-time; subscription.active new or recovered; canceled does not end access, revoked does; cycled for renewals; customer.state_changed for access; refund effect not stated | P1.1, P6.3, P6.4 |

## 7. GREEN

GREEN only when WIRED: YES / REAL: YES: his paste of the engine and a real payment by his hands that switches on with the page closed, and my live Chrome look of the account.
