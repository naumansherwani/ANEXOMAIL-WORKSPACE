
# AWAM BILLING E250 FEATURE CHECKLIST (20 Dec 2026)

This is the gate's checklist file for one SQL (the Universal Law needs one for every new SQL, as E246 to E249 have). It is NOT a blueprint: the blueprint is the existing awam blueprint docs/claude/AWAM-IMPLEMENTATION-ORDER-SOURCE-OF-TRUTH-13DEC.md, section ROWS 10 AND 11.

SIDE: AWAM. Row 11, phase P8 AW-BILL, sub-phase P5 (with the database half of P6, P3.4, P4, G8, G10, G11). His words 20 Dec 2026 03:22 "YEH SAB MERI HAAN HAI" and 03:45 "SHURU KERO ... 1000+LINES SQL ... GATES KO CHECK LIST DO".

| # | Feature | File | Gate id | State |
|---|---|---|---|---|
| E250-1 | G2 verdict: product id, price id, currency, amount in minor units; only an exact match is ok | E250_billing_paid_checks_once_only.sql | BL-AWAM-BILL-E250-1 | IN CODE, not installed |
| E250-2 | G6 once-only: Polar's message id and the order id kept for ever | same | BL-AWAM-BILL-E250-2 | IN CODE, not installed |
| E250-3 | G1, G7 only forward per Polar subscription or order id by Polar's own time | same | BL-AWAM-BILL-E250-3 | IN CODE, not installed |
| E250-4 | The confirm door; the existing billing_intent_confirm stays untouched and does the switch-on | same | BL-AWAM-BILL-E250-4, 14 | IN CODE, not installed |
| E250-5 | P5: a mismatch goes to stuck with an alert, a log line, a failure row and a chain line | same | BL-AWAM-BILL-E250-5 | IN CODE, not installed |
| E250-6 | D2, P3.4: abandon an expired open checkout, dry run by default | same | BL-AWAM-BILL-E250-6 | IN CODE, not installed |
| E250-7 | G8: refund and chargeback recorded once, nothing deleted | same | BL-AWAM-BILL-E250-7 | IN CODE, not installed |
| E250-8 | P4: one chain, SHA-256 AND SHA-512, checked by the database when written | same | BL-AWAM-BILL-E250-8 | IN CODE, not installed |
| E250-9 | G11: verifying census (waiting more than 15 minutes) | same | BL-AWAM-BILL-E250-9 | IN CODE, not installed |
| E250-10 | ISO 4217 minor units by the currency's own exponent | same | BL-AWAM-BILL-E250-10 | IN CODE, not installed |
| E250-11 | RFC 9162 receipt of a payment: inclusion proof and signed head | same | BL-AWAM-BILL-E250-11 | IN CODE, not installed |
| E250-12 | P4, G3: signed heads stored only through the door (Ed25519 AND ML-DSA-65 in shape) | same | BL-AWAM-BILL-E250-12 | IN CODE, not installed |
| E250-13 | The old phase49 state mesh is fed (PAYMENT_CONFIRMED, PAYMENT_REVIEW, CHECKOUT_EXPIRED); a mesh fault never blocks a payment | same | BL-AWAM-BILL-E250-13 | IN CODE, not installed |
| E250-15 | DDL guard | same | BL-AWAM-BILL-E250-15 | IN CODE, not installed |
| E250-16 | G10: sandbox and live never mixed | same | BL-AWAM-BILL-E250-16 | IN CODE, not installed |

Web search (pages read 17 and 20 Dec 2026, own words): Polar delivery docs (up to 10 tries, the receiving address is switched off after 10 failures in a row, order not guaranteed, the same message can come twice, dedupe on the message id); Polar events docs (order.paid, subscription.active, canceled does not end access, revoked does, refund effect not stated); Stripe Fulfill orders and Recover abandoned carts; ISO 4217 minor-unit exponents (currency code pages of Adyen, Datatrans, Mastercard); RFC 9162 Merkle proofs.

Rule 52: S = the chain head is signed by the Polar engine with Ed25519 AND ML-DSA-65 (heads table takes both in shape), the Rust doors answer signed and the WASM kernel checks; every line SHA-256 AND SHA-512 chained and checked by the database; M = not applicable; L = walls ENABLE ALWAYS, forced RLS with RESTRICTIVE deny, advisory locks, drift census, self-audit, DDL guard, rolled-back selftest with refusals and a parity proof.

## Qadam 3 to 7 (20 Dec 2026): P4 journal and seal, P1 activation, P7 readiness, P8 switch and wiring

| Line | What | File | Gate id | State |
|---|---|---|---|---|
| P4-1 | own journal chain SHA-256 AND SHA-512, any change found | server/rust/polar-payment/journal.rs | BL-AWAM-BILL-P4-1 | IN CODE, not installed |
| P4-2 | hybrid seal Ed25519 AND ML-DSA-65, own signature checked again | server/rust/polar-payment/journal.rs | BL-AWAM-BILL-P4-2 | IN CODE, not installed |
| P4-3 | head of the E250 chain signed off the answer path | server/rust/polar-payment/journal.rs | BL-AWAM-BILL-P4-3 | IN CODE, not installed |
| P4-4 | cross vector: the browser kernel verifies the engine seal | server/rust/polar-payment/journal.rs | BL-AWAM-BILL-P4-4 | IN CODE, not installed |
| P4-5 | kernel verifies the Polar entitlement seal, tamper refused | web-wasm/src/answer.rs | BL-AWAM-BILL-P4-5 | IN CODE, not installed |
| P1-1 | Polar order.paid read into one confirm, bad shapes refused before the database | server/rust/polar-payment/activate.rs | BL-AWAM-BILL-P1-1 | IN CODE, not installed |
| P1-2 | the engine calls the E250 door: checks, once-only, then the existing switch-on | server/rust/polar-payment/activate.rs | BL-AWAM-BILL-P1-2 | IN CODE, not installed |
| P1-3 | database asleep or E250 missing: the message stays on disk, never lost | server/rust/polar-payment/activate.rs | BL-AWAM-BILL-P1-3 | IN CODE, not installed |
| P1-4 | refund recorded once, the account runs to the end of its paid time | server/rust/polar-payment/activate.rs | BL-AWAM-BILL-P1-4 | IN CODE, not installed |
| P1-5 | durable marker: nothing handled twice after a restart | server/rust/polar-payment/activate.rs | BL-AWAM-BILL-P1-5 | IN CODE, not installed |
| P7-1 | /ready/activation: queue on disk, journal, keys, counters | server/rust/polar-payment/activate.rs | BL-AWAM-BILL-P7-1 | IN CODE, not installed |
| P7-2 | /metrics/activation | server/rust/polar-payment/activate.rs | BL-AWAM-BILL-P7-2 | IN CODE, not installed |
| P7-3 | /keys/activation: the public seal keys for the kernel | server/rust/polar-payment/activate.rs | BL-AWAM-BILL-P7-3 | IN CODE, not installed |
| P8-1 | off-switch: switch-ons wait on disk, nothing lost | server/rust/polar-payment/activate.rs | BL-AWAM-BILL-P8-1 | IN CODE, not installed |
| P8-2 | only added line in the existing engine: the activation task | server/rust/polar-payment/main.rs | BL-AWAM-BILL-P8-2 | IN CODE, not installed |
| P8-3 | new paths only, old paths untouched | server/rust/polar-payment/main.rs | BL-AWAM-BILL-P8-3 | IN CODE, not installed |
| P8-4 | deploy.sh copy line for the three new files | server/rust/polar-payment/deploy.sh | BL-AWAM-BILL-P8-4 | IN CODE, not installed |
| P8-5 | ML-DSA-65 dependency of the seal | server/rust/polar-payment/Cargo.toml | BL-AWAM-BILL-P8-5 | IN CODE, not installed |

Web search (20 Dec 2026, Polar order object read in own words: amounts in cents, total_amount after discount and tax, checkout_id, subscription_id, product_id, modified_at, metadata): applied in plan_for; Rule 52: Rust, Tokio task, Ed25519 AND ML-DSA-65, SHA-256 AND SHA-512, the Rust WASM kernel verifies the seal; WebTransport to the browser is the later live-feed step, not claimed here.
| P4-6 | a damaged journal never stops the engine: mirror takes over, or a new segment names the damaged files | server/rust/polar-payment/journal.rs | BL-AWAM-BILL-P4-6 | IN CODE, not installed |
| P4-7 | every journal line is written to two files | server/rust/polar-payment/journal.rs | BL-AWAM-BILL-P4-7 | IN CODE, not installed |
| P8-6 | engine install from origin/main without a git pull | docs/cursor-work/server/polar-engine-install.sh | BL-AWAM-BILL-P8-6 | IN CODE, not installed |
| P2-6 | a payment message is never acknowledged unless it is on disk: unwritable journal folder = 503 so Polar delivers again | server/rust/polar-payment/walguard.rs | BL-AWAM-BILL-P2-6 | IN CODE, not installed |
| P2-7 | a spare copy of the refused message (signature headers and exact bytes, mode 600) and its replay into the same door | server/rust/polar-payment/walguard.rs | BL-AWAM-BILL-P2-7 | IN CODE, not installed |
| P2-8 | the guard is wired by added lines only (layer, task, /ready/wal) | server/rust/polar-payment/main.rs | BL-AWAM-BILL-P2-8 | IN CODE, not installed |
| P8-7 | the install hands the journal and key folders to the engine's own user and proves it can write | server/rust/polar-payment/deploy.sh | BL-AWAM-BILL-P8-7 | IN CODE, not installed |
| P8-8 | the install prints the disk state and a WRITABLE or NOT writable verdict | server/rust/polar-payment/deploy.sh | BL-AWAM-BILL-P8-8 | IN CODE, not installed |
| P8-9 | free disk space safely and restart only the Polar engine | docs/cursor-work/server/disk-free.sh | BL-AWAM-BILL-P8-9 | IN CODE, not run |
