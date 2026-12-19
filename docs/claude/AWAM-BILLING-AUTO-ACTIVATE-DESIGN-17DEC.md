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

## 6. His 17 Dec 2026 06:13 PKT word (supersedes "Polar engine untouched" for this work only)

His words: "MAINAY POLAR KI ... KO GHULAM BANYA HUWA HAI YEH WALA MERA WORKING KERTA HAI SYSTEM YANI INTACT SYSTEM KE ANDAR HUMNE AUR BHI ZEDIA ADVANCE KERNA HAI LEKIN KOI TOH TAREEKA HOGA KE POLAR KO GHULAM BANAYA JAYE ... AGAR SUPABASE SOYA HOGA MERA SERVER KARAY GA ALREADY PM2 POLAR RUST PAYMENT BANAA HUWA HAI AUR ISI PM2 KE ANDAR HI BANYE GA."
Meaning taken: every existing line of the Polar engine stays as it is (intact); the new work is ADDED inside the same program (pm2 polar-rust-payment, :3400), not in Bun and not in a new program; the server must keep working while Supabase is asleep. Still discussion only, code only after his word.

### How his existing system works today (read in server/rust/polar-payment/main.rs)

1. Polar sends a signed paid/changed event to polarpayments.anexomail.com -> Caddy -> :3400.
2. The engine checks Polar's signature (keys pulled from Polar itself); a bad signature is refused and kept as evidence, never counted.
3. The event is written to a local file on HIS disk first (fsync), and only then Polar gets 200. Supabase is not needed for this step.
4. A worker copies each file to the database every 2 seconds; on failure it retries 30s, 2m, 10m, 1h, 6h, then 24h; after 8 tries the file goes to dead/ (kept, replay by hand).
5. Every 15 minutes the engine ASKS Polar for its subscriptions and repairs any it missed (this is the "Polar is our servant" part: we do not wait, we pull the truth).
6. A watchdog writes an alert when the queue is older than 10 minutes.

### What is added INSIDE the same program (proposal P1..P8)

| # | Add | Why |
|---|---|---|
| P1 | Activation job: after the event reaches the database, the engine itself calls billing_intent_confirm (the one fulfil door). If Supabase is asleep, the activation waits as its own job file on disk and runs by itself the moment Supabase answers. | Account ON without the customer returning. Nothing lost while the database sleeps. |
| P2 | Never give up on money: dead/ files are retried by themselves once a day for 30 days (today they stop after 8 tries). | A long Supabase outage cannot silently drop a payment. |
| P3 | Pull more from Polar: reconcile also one-time orders and open checkouts, with paging past 100; open intents every 2 minutes, the rest every 15. | Polar's push is only a hint; our pull is the truth. |
| P4 | Own proof on HIS disk: every ON, refusal and retry is a line in a local append-only journal with SHA-256 AND SHA-512 chain; its head is signed with Ed25519 AND ML-DSA-65 (own keys of this program, chmod 600); later mirrored to the E225 chain. | Proof exists even while Supabase sleeps (Rule 52). |
| P5 | Checks before ON: product, amount, currency and intent id must match; mismatch = refusal line + alert, never ON. | Nobody gets a plan he did not pay for. |
| P6 | Once only: a lock per intent plus the existing entitled state; a second event or a second sweep does nothing. | Stripe rule: one fulfil, many triggers. |
| P7 | /ready and /metrics also show activation queue depth and oldest waiting payment. | He sees a stuck payment at once. |
| P8 | One env line turns P1..P3 off; the old checkout-done page road keeps working. | Safe rollback. |

Honest limit: an account cannot be switched ON while Supabase is asleep, because the plan row lives in Supabase and sign-in also needs it; what this design guarantees is that the payment is never lost and the account switches ON by itself the moment Supabase wakes, with proof on his disk the whole time.

## 7. HIS INSTRUCTIONS FOR P1..P8 (his 17 Dec 2026 words, written line by line, STANDING; "YEH EK EK LINE LIKHO REPO MAIN JO MERI INSTRUCTIONS HAI YEH ADD KERO")

Practical check (when P1..P8 are built):
- G1 OUT-OF-ORDER EVENTS: the 15 minute pull, the 2 minute open-checkout check and the 2 second disk worker run together, so the P6 lock and state change is STRICTLY MONOTONIC: after revoked or canceled an older paid event never turns the state back.
- G2 MONEY IN EXACT MINOR UNITS: amount and currency are compared in exact minor units (pence / cents, whole numbers), never floating point.
- G3 KEY ROTATION AND SIGNING SPEED: the Ed25519 + ML-DSA-65 signing of P4 is done on the ledger HEAD, never on the hot path that answers Polar's signed payment event (the answer is never slowed); every key has a clear key id (kid); a failed signature check or a key rotation problem raises an alert.

Guardrail "No Lost User, No False Unlock":
- G4 PENDING / VERIFYING STATE IS SHOWN: when a payment has arrived but checks or reconciliation still take seconds or minutes, the customer is never left in a silent black hole: the screen says plainly "Verifying payment / provisioning"; the features stay locked until the P5 and P6 checks pass, but the customer knows the payment is recorded.
- G5 CLEAR RECONCILIATION TRAIL: when the 15 minute pull or the dead/ retry recovers a late or missed event and switches an account on, the ledger line carries a clear marker: recovered_via_poll or recovered_from_dead (and arrived_via_event for the normal road), so support and audit can see how it was recovered.

S0 written (his haan "DO COMMAAND"): docs/cursor-work/server/polar-paid-look.sh = READ ONLY, asks Polar per open intent only "paid or not" (GET only, no write anywhere), prints a short SHA-256 reference, age, kind/plan, account yes/no, local state, Polar status and product same yes/no; never prints the token, checkout id, intent id, amount or email. Acting on a paid row only on his word.

## 8. S0 RESULT AND HIS ANSWERS (his 20 Dec 2026 03:06 PKT words, written line by line, STANDING)

S0 RESULT (his paste, polar-paid-look.sh, read only): Polar asked about 56 checkouts; ALL 56 = expired; product_same yes on all; 0 confirmed, 0 succeeded, 0 open. Ages 2 to 127 days; 17 with an account, 39 visitors.
MEANING: NO customer paid and was left switched off. No money is waiting. S0 = GREEN (WIRED: YES / REAL: YES, his paste, 20 Dec 2026).
(55 on 17 Dec, 56 now: one new visitor checkout 2 days old, also expired.)

HIS ANSWERS:
D1 "haan hai yeh hona chaiye hai": yearly plans AND Move-In also switch on by themselves after payment.
D1b Move-In: "MOVE IN KA TAREEKA KYA HOGA USER NE PAISA DIYA PHR NEXT KYA HOGA HUB KAISE IS MAIN USER KO HELP KARAY GA YEH MASHWARA DO" (advice in 8b, his word decides).
D2 "FILHAL WEBSITE READY NAHI HAI TOH PHIR BHI IN KO BAAD MAIN ACCOMODATE KERO LEKIN FAISAL TUMHARA FINAL HAI WEBSEARCH SE TAREEKA DEKHO" -> Claude's FINAL decision in 8a.
D3 "YEH 1MIN BAAD KA CHAKAR KERO": the safety sweep runs EVERY 60 SECONDS (was proposed 2 minutes).

### 8a. Old intents, Claude's final decision (web: Stripe "Recover abandoned carts", Polar API rate limits, pages read 20 Dec 2026)
- World way: a checkout that passes its expiry is ABANDONED; it is never paid later; the seller keeps the record and may bring the person back with a NEW checkout (Stripe: a recovery link makes a new session copied from the old one; emails only with consent; never spam).
- DECISION: (1) every intent whose Polar checkout is expired becomes state abandoned in P3, row KEPT, never deleted, one ledger line each (marker expired_at_polar), SHA-256 AND SHA-512 chain; (2) nothing is charged, nothing is switched on; (3) when the website is ready, an account holder among them (17) can be offered ONE plain "finish your plan" line on his own Billing page that opens a NEW checkout (the old one is never reused); visitors (39) are not contacted (no consent was asked); (4) if Polar ever answers paid for an old intent, P1/P3 switch it on with marker recovered_via_poll (G5) after P5 and P6.
- This is a write to billing_intents (state only) and comes with the P3 code, after his haan on the code.

### 8b. Move-In after payment (advice, his word decides; Move-In machinery already exists: phase 37 state machine, capacity months, payment gates, server/rust/b5_core.rs movein_request)
1. Customer pays the Move-In product on Polar -> Polar's signed event lands in the engine -> P1 confirms the intent kind movein (P5 product, amount in minor units G2, P6 once only).
2. The move-in row passes its payment gate by itself and gets a capacity slot (or the waitlist, said plainly); the customer sees "Move-In booked, step 1 of N" on his own Move-In page (G4: "Verifying payment" until P5 and P6 pass).
3. Next screen asks the customer only what his move needs (old provider, mailbox count, a date window); DNS proof uses the existing live check, never a fake tick.
4. HUB: the Managed Move-In card (exists, not wired) shows the case as a number and a stage; staff may look inside ONLY after the customer approves with his passkey through the existing support-access door (consent); every Hub look is a line on the company chain (ORG-S4 pattern); staff never write company tables directly.
5. Every stage change is a signed receipt to the customer (Ed25519 AND ML-DSA-65); blocked or customer-action-needed stages tell him in plain words what to do.
6. Done: a final receipt; a refund path follows Polar's refund event (G8).

### 8c. Claude's review of G1..G5 (asked by him: "KOI MISTAKE HAI AUR KYA TUM KUCH AUR BHI ADD KERNA CHATHAY HO")
CORRECTIONS (proposed, his word):
- G1 fix: "monotonic" must be PER Polar subscription or order id, ordered by Polar's own modified time, not per account for ever; otherwise a customer who cancels and later subscribes again (new subscription id) could never be switched on again.
- G2 fix: exact pence is right, but a discount code or tax makes the paid amount differ from the list price; so check product_id AND price_id first, then the amount Polar says the order was for, in minor units, with the currency (GBP); a mismatch goes to stuck for review, never switched on silently and never refused silently.
ADDITIONS (proposed, his word):
- G6 once-only key = Polar event id and order id (P6), kept for ever in the journal.
- G7 time order from Polar's own timestamps, never our server clock.
- G8 refund and chargeback: Polar's refund or revoke event moves the account to its paid-up end in plain words, with a ledger line; never deletes data.
- G9 the 60-second sweep stays far under Polar's limit (500 requests a minute in production; on 429 it waits the Retry-After time): every 60 s only intents younger than 24 hours; older open ones once an hour.
- G10 sandbox and live keys never mixed: the engine refuses a sandbox event on live and the other way round.
- G11 "Verifying payment" longer than 15 minutes: the customer sees a contact line and an alert reaches the Hub as a count.
NOT BUILT. Code of P1..P8 only after his haan.
