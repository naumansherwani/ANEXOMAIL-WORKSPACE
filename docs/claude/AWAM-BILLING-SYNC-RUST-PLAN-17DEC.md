# Billing-sync: the 5 Bun-only endpoints to Rust (PLAN ONLY, NOT BUILT)

SIDE: AWAM. Phase: Bun zero for Basic (BL-AWAM-BPS), billing part. Written 17 Dec 2026 05:0x PKT.
His words: 16 Dec 07:29 "YEH NEXT HAI BANYE GA, CODES KE ANDAR HASH AYE GA, RULE 52 ADD HOGA, TRAIL KO CHOD KE BAKI SAB HOGA"; 17 Dec 04:47 "AB NEXT PE AAO".
Nothing here is code. Code starts only after his haan on this plan. Polar code (server/rust/polar-payment, pm2 polar-rust-payment) is NEVER touched. The money tables are never changed by hand.

## What is already Rust (read in the repo, docs/claude/ENDPOINT-PACKAGE-MAP.csv rows 110-121)
billing.subscription, billing.invoices, billing.portal, billing.settle (main.rs), billing.state, billing.stateHealth, billing.claimGuest (billx_glue.rs) = 7 of 12 routes of billing-sync.ts.

## The 5 that are still Bun only (server/routes/billing-sync.ts)
| # | Route | What it does | Risk |
|---|---|---|---|
| B1 | GET /api/billing/intent/:id | the "checkout done?" page reads one intent (owner only); if it is still open it scans the Polar receipt events, else asks Polar for the checkout, then billing_intent_confirm (CORRECTED 17 Dec: not read only) | medium, money step |
| B2 | POST /api/billing/sync | every minute: claims open intents (billing_sync_claim), asks Polar for the truth, confirms or retries (billing_intent_confirm, billing_sync_touch, billing_sync_fail, billing_sync_abandon_stale) | medium, money truth |
| B3 | POST /api/auth/intent | writes the intent row FIRST (billing_intent_open), then opens a Polar checkout (/v1/checkouts/), attaches it (billing_intent_attach_checkout) | high, starts a payment |
| B4 | POST /api/billing/guest-intent | the same for a visitor without an account (billing_guest_intent_open) | high |
| B5 | POST /api/auth/change-plan | upgrade or downgrade: reads polar_subscriptions, makes a replacing checkout and a polar_plan_replacements row so the old plan ends only after the new one is paid | highest |

## How each becomes Rust (the same SQL doors, no new SQL unless the read-only look shows a gap)
1. One module billx (billx_core.rs pure rules + billx_glue.rs), PROCS grows by billing.intentState, billing.syncRun, billing.intent, billing.guestIntent, billing.changePlan.
2. The SQL doors stay exactly the ones Bun calls today (named above). Parity test: Rust and Bun give the same rows on a scratch database with a Polar stub.
3. HASH (his word): every intent carries an idempotency key = SHA-256 of (account, product, browser request id); a second press of Pay returns the SAME checkout, never a second charge. Every state change of an intent writes one line on the E225 ledger with SHA-256 AND SHA-512 of the canonical intent text (no address, account only as SHA-256). If the live database has no such line today, the fix is one E-file (E250) written at the world-advanced level, only after his word.
4. RULE 52: the five answers join the signed doors (Ed25519 AND ML-DSA-65, HMAC-SHA256, SHA-256 + SHA-512 seal) and the browser kernel checks them; a failed check shows Data unavailable and the browser NEVER opens a checkout from an unverified answer. The checkout address is opened only when it is https and on Polar's own checkout host (exact host list, written in code).
5. The minute job (B2) runs inside the Rust engine (the setx timer pattern: FOR UPDATE SKIP LOCKED, one engine runs a row once), the Bun cron is switched off only after the Rust job is GREEN.
6. Bun stays as the fallback for each route until its twin is GREEN live; then off on his word (Max already has no Bun fallback).
7. Trial routes are NOT in this plan (old trial, rebuilt from zero at the end).

## Order (lowest risk first, each its own install and live look)
1. Read-only look on his server: how many intents per state, whether POLAR_TOKEN and the product ids are set (names only, never values), whether a ledger line exists per intent.
2. B1 intent state.
3. B2 minute job.
4. B3 and B4 open a checkout (tested with Polar's sandbox stub only in the sandbox; on his server proven by one real test checkout that he makes himself, never by Claude).
5. B5 change plan, last.

## Proof for GREEN
His SQL and WEB pastes, parity test pass, my live Chrome look (read only; I never press Pay), and one test checkout made by him.

## His 17 Dec 2026 04:57 word: every line below to the gates (each line = one checklist line BILL-n, gate id BL-AWAM-BILL-n)
His words: "YEH LIST EK EK LINE EK EK WORD GATES KO DO"; on the SQL doors: "BUN TAB RETIRE HOTA HAIN JAB WEBSITE TOOTAY NAHI AUR SAB KUCH SAHI CHAL RAHA HAI".
- BILL-1 The five routes: B1 "Checkout ho gaya?" page (CORRECTED 17 Dec 05:4x after reading the Bun code: not read only; for an intent still open it asks the payment truth and confirms the payment, so it is a money step, medium risk); B2 every minute asks Polar for the truth (medium); B3 checkout for a signed-in user (high); B4 checkout for a visitor without an account (high); B5 plan upgrade or downgrade (highest).
- BILL-2 SAME SQL DOORS: the Rust twins call exactly the SQL doors Bun calls today (billing_intent_open, billing_intent_attach_checkout, billing_intent_confirm, billing_sync_claim, billing_sync_touch, billing_sync_fail, billing_sync_abandon_stale, billing_guest_intent_open, billing_guest_intent_claim, get_billing_subscription, get_billing_invoices).
- BILL-3 BUN RETIRE RULE (his word): a Bun route is retired only when the website does not break and everything runs right: its Rust twin is GREEN live (his paste + my live look) AND he says so. Until then Bun stays the fallback.
- BILL-4 HASH: a second press of Pay returns the SAME checkout, a second charge never happens (idempotency key = SHA-256 of account, product and the browser request id).
- BILL-5 LEDGER: every change of an intent's state writes one ledger line carrying SHA-256 AND SHA-512.
- BILL-6 RULE 52: every answer is signed (Ed25519 AND ML-DSA-65, HMAC-SHA256, SHA-256 + SHA-512 seal) and the browser kernel checks it; no checkout opens from an answer without proof.
- BILL-7 POLAR UNTOUCHED: Polar code (server/rust/polar-payment, pm2 polar-rust-payment) is never touched. Trial is not in this plan.
- BILL-8 ORDER: lowest risk first: read-only look, B1, B2, B3 and B4, then B5; each step its own install and its own live look.
- BILL-9 REAL CHECKOUT TEST BY HIM ONLY: Claude never presses Pay; one test checkout is made by him.

## CORRECTION 17 Dec 2026 05:4x PKT (read in server/routes/billing-sync.ts lines 500-525 and 611-680, his "MERI HAAN" to step 1)
B1 is NOT read only, as written above before. For an intent that is still open with a checkout it runs pullTruthForIntent: it scans the
newest 50 Polar receipt events, else asks Polar for the checkout, refuses a product that does not match, and calls billing_intent_confirm.
So B1 is a money step (medium risk), the same family as B2. The Rust billing.settle door already exists (main.rs) for paid and stuck intents
but does not ask Polar. B1 code therefore waits for the read-only look (step 1, billing-look.sh) and his word on the B1 design; nothing coded.

## STEP 1 RESULT: his paste of billing-look.sh (17 Dec 2026 05:50 PKT), read line by line
- billing intents: 55, all state open, all with a checkout, all older than 1 day (10 of a signed-in account, 45 of a visitor). None paid, none entitled through this table.
- NO cron line calls the Bun minute job (/api/public/billing/sync): B2 does not run on his server today; open intents are never swept by Bun.
- No billing line in the E225 system ledger yet (BILL-5 needs its own line when B1..B5 are built).
- Env names set: POLAR_ACCESS_TOKEN, CRON_SECRET, POLAR_SUCCESS_URL, the receipt secret, 18 product ids (plan, move-in, priority support), incl. old personal plan products. Values never printed.
- Rust engine up (401 without a sign-in; that does not prove each door, see the corrected legend). polar-rust-payment online, 0 restarts (never touched).
- Meaning (no guess presented as fact): the 55 look like checkouts that were opened and not paid; whether any of them was paid at Polar is NOT known from this look. B1 / B2 design is shown to him before any code.

## B SERIES BROUGHT FORWARD 20 Dec 2026 (his word: "B SERIES SAMNE LEKE AAO"), DESIGN AFTER P1..P8 ARE LIVE, NOT BUILT
- B2 is DONE by P3 (the sweep asks Polar every 60 s for young checkouts, hourly for old ones, and every 15 min reads the orders); the Bun minute route is never built in Rust and goes off on his word.
- B1 (GET intent state): read only in Rust through the E250 door. It never asks Polar and never confirms; the engine (P1 message, P3 poll) is the only road that switches an account on. It answers the intent state (owner only) and the G4 line "Verifying payment" when E250 says paid but not yet entitled. This closes the open finding (Bun page confirmed through the old door without the P5 checks).
- B3 and B4 (open a checkout): intent row first, hash key SHA-256(account, product, browser request id), second press returns the same checkout, price id and exact pence stored on the intent so P5 can compare (G2), checkout address opened only from a signed answer. Real test checkout by him only.
- B5 (change plan): last; replacing checkout, old plan ends only after the new one is paid. NO REFUND is offered anywhere in it.
- Order: B1, B3 and B4, B5; each its own install and live look; Bun fallback stays until its twin is GREEN and he says so.

## B1 WRITTEN 20 Dec 2026 (rec855), NOT INSTALLED, NOT GREEN
Read in the code: the frontend never calls Bun GET /api/billing/intent/:id; the "checkout done?" page (checkout.done.tsx) calls Polar's checkout state and then Rust billing.settle (Bun /api/billing/settle only as a fallback). The old door was inside billing.settle: for a paid or stuck intent it called billing_intent_confirm (none of the E250 checks), and for an open intent it fell back to Bun, which pulled Polar's truth and confirmed through the same old door. FIX in server/rust/main.rs (billing.settle only): the door is READ ONLY: it answers {settled, state, verifying} from the intent state; no billing_intent_confirm, no Polar call, no Bun fallback for open; the account is switched on only by the Polar engine (P1 signed message, P3 poll) through E250. The Bun routes /intent/:id and /settle stay untouched (NO TOUCH) and go off on his word. The frontend page needs no change (it already shows "being activated" when settled is false); the G4 wording line on the screen waits for his wording.

## B1 CORRECTION 20 Dec 2026 (rec856): THE FIRST B1 NEVER REACHED HIS SERVER, NOW IN THE billx MODULE
His engine paste after the first B1 said "kuch badla nahi" and uptime 3D: rust-engine-install.sh never replaces the live src/main.rs with the repo copy, it only patches MODULES into it. So the billing.settle change written in repo main.rs could not reach the server (my wrong install line; B1 was NOT live, not green). FIX: main.rs is back as it was; billing.settle is now an arm of the billx module (billx_core.rs PROCS has 4 names, settle_view and checkout_id_ok; billx_glue.rs arm READ ONLY), billx is already attached on his server so the module owns the name before the old main.rs arm, and the installer's billx list names billing.settle. The old main.rs arm stays on the server as a dead fallback.

## B1 INSTALLED AND RUNNING = GREEN BY HIS PASTE 20 Dec 2026 (rec857)
His rust-engine-install.sh paste: pm2 anexomail-rust online, restarts 19 -> 20, uptime 23s (the engine was rebuilt and restarted, unlike the first paste: restarts 19, uptime 3D, "kuch badla nahi"), rollback script /root/rust-rollback-1797783368.sh written, every module probe answered (401 or 400 as right), billx in the list of modules on Rust. WIRED: YES (billx owns billing.settle before the old main.rs arm). REAL: the first real settle answer with the verifying field appears with his one real test payment (planned step 9); until then billing.settle has only been answered for tokens that fail, honest, not a fault. Next: B3 and B4.

## B3 AND B4 WRITTEN AND TESTED, NOT INSTALLED, NOT GREEN (20 Dec 2026, rec858; his words: "B3 aur B4 (checkout kholna) ka code likh ho AUR DUNIYA KA ADVANCE LIKHO"; "YEH PHASE DONO EK SAATH CHAL RAHAY HAIN ... LOOPHOLE AUTOFIX KERO")

- B3 = `billing.intent` (signed-in user), in the billx module. B4 = `billing.guestIntent` (visitor), in the NEW public module billpub.
- Both: the intent row FIRST (billing_intent_open / billing_guest_intent_open, price book checked in SQL), then ONE signed call to the Polar engine door `POST /api/v1/checkout/intent` (new file server/rust/polar-payment/intentcheckout.rs; main.rs only two added lines, deploy.sh one added name).
- The engine door trusts only the intent row: product id must equal the engine's own list; one lock per intent; an open checkout is given back (no second one); an expired one abandons the intent (D2) and the awam door opens a fresh intent once; a used one is refused; the price id Polar answers and the world (live or sandbox) are stored on the intent (E250 G2, G10); return path encoded; only a polar.sh address goes back.
- After the intent exists no answer is 404, 501, 502 or 503, so the browser never also runs the Bun route (no double checkout).
- B4 brake: 5 per network address and 300 for the whole site in ten minutes (the Bun route had none).
- Review fixes: the visitor's claim token is no longer sent to Polar; Polar's answer about an existing checkout must carry the same id.
- Screen: PlanCheckoutButton asks the Rust door first (rpcOrRest); the Bun routes stay untouched as the fallback while the Rust door is not installed; change-plan stays until B5.
- Tested: polar engine 58 unit tests; real engine binary + stand-in Polar + scratch PostgreSQL (first call, double click reuse, visitor, product mismatch, not open, expired -> abandoned, used, bad id, forged signature, paused); billx 7 and billpub 3 core tests standalone; whole awam engine compiles; bun product-list equality 14 tests.
- COUNT AUDIT (his question): the table counts an endpoint at the package where it STARTS. Basic's 6 Bun-only (billing-sync 5 + old trial 1) are used by EVERY package, so each one that moves lowers Bun for Pro, Business, Business Pro, Premium and Max at the same time; Business's own 153 (ANEXOChat 141, files 11, Org export 1) do not change. After B3 and B4 are installed and seen: Basic 137 / 133 / 4. After B5: 3 left on paper (B1's and B2's Bun routes have Rust replacements and wait only for his retire word), then the old trial at the very end = 0.
- Install: 1 the Polar engine line, 2 the WEB line (Rust inside).
