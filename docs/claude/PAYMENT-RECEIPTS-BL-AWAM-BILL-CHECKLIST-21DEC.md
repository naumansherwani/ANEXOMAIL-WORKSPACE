# Payment receipts checklist (BL-AWAM-BILL-RCPT): every package, straight from the Polar engine (E250 edit, 21 Dec 2026)

SIDE: AWAM, rows 10 and 11 (P8 AW-BILL). His words 04:11, 04:27, 04:39: three gaps only (customer door on the signed road, Billing page Payment receipts, browser checks both signatures with the Polar engine keys), SQL E250 edited, E251 and E252 not overshadowed, plus web search.

Web search (21 Dec 2026, pages read): IETF draft-martinalli-open-purchase-receipts-00 (Aug 2026): hybrid Ed25519 AND ML-DSA-65, both must verify, offline against the issuer's published key manifest with key status; Chrome WebCrypto guide: ML-DSA in one browser engine only, pin trusted key ids, retire old anchors. Applied: both signatures in the Rust WASM kernel, key registry with retire, key id pinned and recomputed.

Rule 52: S = chain SHA-256 AND SHA-512, head signed Ed25519 AND ML-DSA-65 by the Polar engine, RFC 9162 proof, kernel check on the device, signed awam answer; M = N/A; L = walls ENABLE ALWAYS, forced RLS, DDL guard, drift census, selftest with refusals, run twice, reverse test.

RCPT-1 the Polar engine's public keys are kept in their own registry (gap 3) (gate id BL-AWAM-BILL-RCPT-1, file docs/cursor-work/sql/E250_billing_paid_checks_once_only.sql)
RCPT-2 the key id is the database's own (SHA-256 over both keys) (gate id BL-AWAM-BILL-RCPT-2, file docs/cursor-work/sql/E250_billing_paid_checks_once_only.sql)
RCPT-3 the key door: registered only through it (gate id BL-AWAM-BILL-RCPT-3, file docs/cursor-work/sql/E250_billing_paid_checks_once_only.sql)
RCPT-4 each new key is one line on the E225 ledger with SHA-256 AND SHA-512 (gate id BL-AWAM-BILL-RCPT-4, file docs/cursor-work/sql/E250_billing_paid_checks_once_only.sql)
RCPT-5 a key never changes, only retired once (gate id BL-AWAM-BILL-RCPT-5, file docs/cursor-work/sql/E250_billing_paid_checks_once_only.sql)
RCPT-6 the key wall is ENABLE ALWAYS (gate id BL-AWAM-BILL-RCPT-6, file docs/cursor-work/sql/E250_billing_paid_checks_once_only.sql)
RCPT-7 L1: the head wall refuses a head of an unknown key (gate id BL-AWAM-BILL-RCPT-7, file docs/cursor-work/sql/E250_billing_paid_checks_once_only.sql)
RCPT-8 L1: the head door refuses a head of an unknown key (gate id BL-AWAM-BILL-RCPT-8, file docs/cursor-work/sql/E250_billing_paid_checks_once_only.sql)
RCPT-9 L5: drift census names a head of an unknown key (gate id BL-AWAM-BILL-RCPT-9, file docs/cursor-work/sql/E250_billing_paid_checks_once_only.sql)
RCPT-10 gap 1: the customer's own receipt list (gate id BL-AWAM-BILL-RCPT-10, file docs/cursor-work/sql/E250_billing_paid_checks_once_only.sql)
RCPT-11 gap 1: one receipt, owner re-checked (L3) (gate id BL-AWAM-BILL-RCPT-11, file docs/cursor-work/sql/E250_billing_paid_checks_once_only.sql)
RCPT-12 L3: a foreign payment answers like a missing one (gate id BL-AWAM-BILL-RCPT-12, file docs/cursor-work/sql/E250_billing_paid_checks_once_only.sql)
RCPT-13 L2: the proof only at a SIGNED head (gate id BL-AWAM-BILL-RCPT-13, file docs/cursor-work/sql/E250_billing_paid_checks_once_only.sql)
RCPT-14 L4: refund lines get a receipt too (gate id BL-AWAM-BILL-RCPT-14, file docs/cursor-work/sql/E250_billing_paid_checks_once_only.sql)
RCPT-15 selftest refusal of an unknown key (gate id BL-AWAM-BILL-RCPT-15, file docs/cursor-work/sql/E250_billing_paid_checks_once_only.sql)
RCPT-16 CHECK row for L1 (gate id BL-AWAM-BILL-RCPT-16, file docs/cursor-work/sql/CHECK_E250.sql)
RCPT-17 the Polar engine registers its own public keys (gate id BL-AWAM-BILL-RCPT-17, file server/rust/polar-payment/activate.rs)
RCPT-18 the two customer doors in the billing module (gate id BL-AWAM-BILL-RCPT-18, file server/rust/billx_core.rs)
RCPT-19 the signed path of the engine head (gate id BL-AWAM-BILL-RCPT-19, file server/rust/billx_core.rs)
RCPT-20 the receipt door asks E250 with the caller's own id (gate id BL-AWAM-BILL-RCPT-20, file server/rust/billx_glue.rs)
RCPT-21 gap 1: the doors are on the signed road (gate id BL-AWAM-BILL-RCPT-21, file server/rust/ansign_core.rs)
RCPT-22 browser list equals the server list (gate id BL-AWAM-BILL-RCPT-22, file src/lib/answer-verify.ts)
RCPT-23 gap 3: the kernel checks BOTH signatures with the Polar engine's key (gate id BL-AWAM-BILL-RCPT-23, file src/lib/payment-receipt.ts)
RCPT-24 the RFC 9162 proof is checked on the device (gate id BL-AWAM-BILL-RCPT-24, file src/lib/payment-receipt.ts)
RCPT-25 SHA-256 AND SHA-512 recomputed on the device (gate id BL-AWAM-BILL-RCPT-25, file src/lib/payment-receipt.ts)
RCPT-26 gap 2: the Billing page section (gate id BL-AWAM-BILL-RCPT-26, file src/components/app/billing/PaymentReceipts.tsx)
RCPT-27 mounted on the Billing page for every package (gate id BL-AWAM-BILL-RCPT-27, file src/routes/app.billing.tsx)
RCPT-28 cross vector: a real E250 receipt, head signed by the Polar engine code (gate id BL-AWAM-BILL-RCPT-28, file web-wasm/src/polar_receipt_vector.txt)
