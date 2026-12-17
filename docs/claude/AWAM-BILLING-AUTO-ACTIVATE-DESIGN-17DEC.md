# Auto-activate an account the moment Polar says PAID (B2 redesign) — design, NOT built

Side: AWAM. Rows 10 (Bun zero, billing part) and 11 (Polar) of the source-of-truth order.
His word (17 Dec 2026 06:03 PKT): "B2 SERIOUS MASLA HAI YEH AUTO USER KA ACCOUNT JAISE PAYMENT GREEN HOGI USER KA ACCOUNT CHALNA SHURU HO JAYE REAL AUR PAISE POLAR KE PASS MERE YEH EXISTING SYSTEM MAIN HUMKO DALNA HOGA AUR USE KO SMART AUR ADVANCE BANANA HOGA WEBSEARCH SE LEKE AAO AUR DISCUSS KERO".
State: DISCUSSION ONLY. No code until his word. Polar engine code (server/rust/polar-payment, pm2 polar-rust-payment) is NOT touched. Money stays with Polar.

## 1. What already exists (read in code, 17 Dec)

| Part | Where | What it does today |
|---|---|---|
| Polar engine (Rust, :3400) | server/rust/polar-payment/main.rs | Receives Polar's signed payment events, checks the signature, writes each to a local append-only file first (fsync), answers Polar 200, then a worker copies it into the Polar inbox table (phase50) with retries 30s..24h and a dead folder; a reconcile task asks Polar every 15 minutes for subscriptions and repairs missing ones. |
| Inbox trigger | sql/phase50 polar_inbox_apply | Writes polar_subscriptions (status active / past_due / canceled / revoked) and the receipt mail. It does NOT activate a Business plan. |
| Personal bridge | E13 personal_entitlement_sync | polar_subscriptions -> entitlement_state, ONLY for the retired Personal products. |
| The ONE fulfil function | SQL billing_intent_confirm -> billing_apply_entitlement -> entitlement_state; E23 trigger -> activate_paid_account | The only road that turns a Business plan ON. Checks amount, currency and product. |
| Who calls it | Bun billing-sync.ts (B1 checkout-done page, B2 minute job); Rust billing.settle only for an intent already 'paid' or 'stuck' | |
| Intent link | Bun puts anexomail_intent_id into the Polar checkout metadata | So every Polar event of that checkout carries the intent id. |

## 2. The gap (why it is serious)

- On his server NO cron calls the Bun minute job (billing-look 17 Dec), and the Polar engine never calls billing_intent_confirm for a Business plan.
- So a customer who pays and closes the tab before the checkout-done page loads is charged by Polar but his account is NOT switched on. Only a return to that page (B1) switches it on.
- 55 intents are open today, older than a day. Whether any of them paid is unknown until Polar is asked (step S0 below).
- Second gap: the reconcile task looks only at subscriptions (first 100, no next page) and not at one-time orders (Move-In, Priority Support).

## 3. What the world does (pages read 17 Dec 2026, own words)

- Stripe, Fulfill orders: one fulfil function, safe to run many times and at the same time for the same checkout; it is called by the payment event AND by the landing page; the landing page alone is never enough because the customer may not reach it; record that fulfilment was done.
- Polar, events page: order.paid = a one-time order is paid; subscription.active = a new paid subscription (subscription.created may come before the money); customer.state_changed carries active subscriptions and granted benefits; never trust arrival order, check status and time in each payload; canceled does not end access, revoked does.

## 4. Proposed design (fits the existing system, Polar engine untouched)

| # | Piece | How |
|---|---|---|
| AA-1 | Instant activation in the database | NEW extension SQL: a trigger AFTER the inbox row is applied. For event types order.paid and subscription.active (and the reconcile synthetic subscription.active) it reads anexomail_intent_id (or the checkout id) from the payload and calls the SAME billing_intent_confirm (source 'polar_event'), never a second fulfil road. Never blocks the Polar inbox; on any fault it writes a gap line and the sweep retries. |
| AA-2 | One fulfil, many triggers, once only | billing_intent_confirm stays the only door; an advisory lock per intent and the existing 'entitled' state make a second call a no-op (Stripe rule). |
| AA-3 | Checks before ON | product id, amount and currency of the event must equal the intent; a mismatch is a refusal row and an alert, never an ON. Payload trusted only because the Polar engine already verified Polar's signature. |
| AA-4 | Safety sweep in Rust (replaces Bun B2) | A task in the main Rust engine, every 2 minutes: open intents with a checkout, newer than 30 days, ask Polar GET /v1/checkouts/{id} (status succeeded = paid), then the same billing_intent_confirm. Paginated, rate-limited, backoff. Bun B2 retired only after this is GREEN live and his word. |
| AA-5 | Landing page stays fast | B1 (checkout-done page) keeps calling settle, so a customer who stays sees his account ON at once. |
| AA-6 | Ledger and proof | Every ON, refusal and gap is one line on the E225 SHA-256 AND SHA-512 chain (no address, no amount in clear, ids as hashes); the receipt answer to the screen is signed (Ed25519 AND ML-DSA-65, kernel-checked, Rule 52). |
| AA-7 | Founder and test accounts | E222 money wall unchanged: test, family and founder never counted as revenue. |
| AA-8 | Old 55 intents | S0 read-only look asks Polar for each (state only, no amount or address printed). Paid ones are switched ON through the same door only on his word; unpaid ones older than 30 days marked expired (never deleted) on his word. |
| AA-9 | Off-switch and rollback | One env line turns AA-1 and AA-4 off; the Bun page road keeps working meanwhile. |

Order: S0 read-only Polar look of the 55 -> his word -> AA-1..3 + AA-6 (SQL) -> AA-4 (Rust) -> his install, a real test payment by HIS hands -> GREEN -> Bun B2 retired on his word.

## 5. Not decided, his word

- Whether yearly and Move-In one-time orders also switch ON automatically (proposed yes, same door).
- What to do with paid-but-old intents found by S0.
- Sweep interval (proposed 2 minutes).
