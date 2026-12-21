# G11 FEATURE CHECKLIST (SIDE: AWAM, rows 10 and 11, P8 AW-BILL, 21 Dec 2026; his words: "G11 SHURU KERO WORLDS ADVANCE LEVEL PE GATES KO CHECK LIST DO ... ONE GO MAIN G11 GREEN KERO")

G11 = a payment that waits more than 15 minutes for its switch-on: (1) engine alert, (2) customer contact line, (3) Hub count.
The gate looks INTO THE CODE for every line below (ids BL-AWAM-BILL-G11-n in docs/claude/TECH-LAW-GATE.json). A line not found in code = no commit.

## Part 1, engine alert (already installed, kept as is)
G11-1 activate.rs asks billing_paid_verifying250(15) every minute and keeps the number for /ready/activation (verifying_over_15_min).
G11-2 activate.rs writes one high alert polar_payment_verifying_15m, at most once an hour.

## Part 2, customer line (this step, awam only, nothing of the Hub)
G11-3 billx_core.rs VERIFYING_LATE_MINUTES = 15, the same limit as the engine alert. (gate id BL-AWAM-BILL-G11-1)
G11-4 billx_core.rs rfc3339_epoch reads a database timestamp std-only, refuses every other shape (a stamp it cannot read is never late). (gate id BL-AWAM-BILL-G11-2)
G11-5 billx_core.rs waiting_minutes counts whole minutes ONLY for state paid or stuck (the two states of billing_paid_verifying250); open, entitled, abandoned never wait. (gate id BL-AWAM-BILL-G11-3)
G11-6 billx_core.rs is_late: late from exactly 15 minutes, never before. (gate id BL-AWAM-BILL-G11-4)
G11-7 billx_glue.rs billing.settle selects state and updated_at of the caller's OWN intent only (user_id filter kept) and answers waiting_minutes and late next to settled, state, verifying; READ ONLY stays (no confirm, no Polar call). (gate id BL-AWAM-BILL-G11-5)
G11-8 billx_core.rs test g11_late_rule: known instants, offsets, leap day, refusals, 14 minutes no, 15 yes, clock before the stamp = 0, limit equal to the engine alert. (gate id BL-AWAM-BILL-G11-6)
G11-9 src/lib/checkout-late.ts isLate trusts the answer only when the flag AND the minutes agree (whole number, 15 or more), and never when settled. (gate id BL-AWAM-BILL-G11-7)
G11-10 src/lib/checkout-late.ts holds the plain English words and the support address resolved@anexomail.com once, no technology word, no customer data in the mail link. (gate id BL-AWAM-BILL-G11-8)
G11-11 src/routes/checkout.done.tsx shows the line (heading, body, Write to support button) only while the plan is not yet settled and late. (gate id BL-AWAM-BILL-G11-9)
G11-12 src/routes/checkout.done.tsx asks again every 15 seconds while not settled (read only), so the page turns green by itself or shows the line the moment 15 minutes pass; the timer stops on settled or when the page closes. (gate id BL-AWAM-BILL-G11-10)
G11-13 The door stays on the signed road (billing.settle in SIGNED_EXACT_PRICE and PRICE_VERIFIED, B1): the two new fields travel inside the signed answer.
G11-14 src/lib/checkout-late.test.ts: 4 tests (late rule, bad fields never late, settled never late, words plain). (gate id BL-AWAM-BILL-G11-11)

## Audit of 21 Dec 2026 (his word: codes audit first), loopholes closed
G11-16 the wait is counted from the FIRST paid signal of the intent (billing_paid_events250, append-only), never only from updated_at, which E250 stamps again on every re-check of a stuck payment (gate id BL-AWAM-BILL-G11-12)
G11-17 billing.settle reads that first signal for the caller's own intent only, uuid shape checked (gate id BL-AWAM-BILL-G11-13)
G11-18 the page does not ask while the tab is hidden, stops after two hours and stops for good on 401, 403 or 404 (gate id BL-AWAM-BILL-G11-14, BL-AWAM-BILL-G11-15)
G11-19 FOUND, HUB SIDE, NOT CHANGED: the Hub Customers card already counts "Payment received, service not active" (cp.census AD24, paid_at not null and resolved_at null), but E250 never sets paid_at on a stuck payment, so a stuck payment is not in that count

## Part 3, Hub count (NOT in this step)
G11-15 The Hub shows only a COUNT (payments waiting over 15 minutes), never a name, address or mail. The data door exists (billing_paid_verifying250, numbers only). The Hub card is a Hub file: Hub freeze, needs his own words per file and a backup branch first. NOT BUILT.

## Web search (Rule 52, 21 Dec 2026)
Help pages of Shopify (troubleshooting checkout payments, pending payments), Redbubble, Novo and Paytm (contacting support for a processing payment): the customer is told the payment is received, that it is still being checked, and when and how to write to support. Applied: the line says the money is safe, gives one address and asks for the sign-up email and the time of payment. Not applied, told: no refund word and no promise of a time (his no-refund law).
G11-20 L9 CLOSED (his 06:24 word, Hub-first): billing_paid_stuck250 now sets paid_at = coalesce(paid_at, now()) on a stuck payment, so the Hub card "Payment received, service not active" (cp.census, AD24, unchanged) counts it (gate id BL-AWAM-BILL-G11-16)
G11-21 L9 one-time repair: every stuck intent without paid_at gets the time of its first paid signal, one E250 chain line each, idempotent (gate id BL-AWAM-BILL-G11-17)
G11-22 CHECK_E250 row 21: no stuck intent without paid_at; Hub side needs NO Hub file change (the system now follows the Hub's own definition) (gate id BL-AWAM-BILL-G11-18)
G11-23 HUB 15 MINUTE COUNT (his 06:44 word: "MADARCHOD IS KO FIX KERO JO KERNA HAI KERO"; Hub lane, Hub freeze lines in HUB-UNFREEZE-OK.txt, backup branch backup/hub-before-g11-15min-20261221 first): cp.census (AD24) counts payment received 15 minutes ago or more with the service not active, the same 15 minute line as the awam engine alert and the customer late line (gate id BL-AWAM-BILL-G11-19)
G11-24 the ninth Hub signal payment_waiting_15_min with the same runbook "Payment received, service not active", counts only, never more than the fourth signal; AD24 selftest and AD24-check assert it; AD22-check accepts 8 or 9 signals (gate id BL-AWAM-BILL-G11-20)
G11-25 the Hub Rust door customers.rs checks nine signals in order (eight still accepted while the installs land), the ninth never more than the fourth; tests (gate id BL-AWAM-BILL-G11-21)
G11-26 the Hub screen parser desk_customers_pure.ts takes the same nine signals and the same rules; the card lists the new line under Needs attention by itself (gate id BL-AWAM-BILL-G11-22)
G11-27 HUB LOOPHOLE CLOSED: a company with no subscription row is still counted, the payer is matched through the company's active members (paidorg, paid15org in AD24) (gate id BL-AWAM-BILL-G11-23)
- G11-28 (21 Dec 2026): AD24 selftest survives the E238 seat wall (Supabase editor): the member case with no package is skipped with a notice (mem_ok), the expected deltas follow it; plain, wall and one-transaction runs pass. Gate id BL-AWAM-BILL-G11-24.
