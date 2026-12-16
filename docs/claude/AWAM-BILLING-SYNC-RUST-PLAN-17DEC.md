# Billing-sync: the 5 Bun-only endpoints to Rust (PLAN ONLY, NOT BUILT)

SIDE: AWAM. Phase: Bun zero for Basic (BL-AWAM-BPS), billing part. Written 17 Dec 2026 05:0x PKT.
His words: 16 Dec 07:29 "YEH NEXT HAI BANYE GA, CODES KE ANDAR HASH AYE GA, RULE 52 ADD HOGA, TRAIL KO CHOD KE BAKI SAB HOGA"; 17 Dec 04:47 "AB NEXT PE AAO".
Nothing here is code. Code starts only after his haan on this plan. Polar code (server/rust/polar-payment, pm2 polar-rust-payment) is NEVER touched. The money tables are never changed by hand.

## What is already Rust (read in the repo, docs/claude/ENDPOINT-PACKAGE-MAP.csv rows 110-121)
billing.subscription, billing.invoices, billing.portal, billing.settle (main.rs), billing.state, billing.stateHealth, billing.claimGuest (billx_glue.rs) = 7 of 12 routes of billing-sync.ts.

## The 5 that are still Bun only (server/routes/billing-sync.ts)
| # | Route | What it does | Risk |
|---|---|---|---|
| B1 | GET /api/auth/intent/:id | the "checkout done?" page reads the state of one intent | low, read only |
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
