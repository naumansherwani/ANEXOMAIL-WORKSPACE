# P8 BUSINESS MAX BILLING RHYTHM + FIVE POLAR PRODUCTS + BILLING POLICY: FEATURE CHECKLIST (SIDE: AWAM, row 11, P8 AW-BILL, 22 Dec 2026)

His words 03:46, 03:57, 04:00 and 04:11 PKT: "MERI EK EK LINE CODES MAIN HONI CHAIYE HAIN OLD SQL READ KERO ... LOOPHOLE AUTOFIX KERO BAKI JO BHI BAATEIN HAIN BILLING POLICY SAB KERO"; "SQL E256 DUNIYA KI HISTORY KA SAB SE ADVANCE LIKHO AUR 1000LINES +. BAKI CHECK LIST GATES KO DO"; "MUJHE EK EK CHEESE CODES MAIN DO". His lines R1..R14 are in docs/claude/MAX-BILLING-RHYTHM-RULES-22DEC.md.
The gate looks INTO THE CODE for every line (ids BL-AWAM-BILL-MAXR-n in docs/claude/TECH-LAW-GATE.json). A line not found in code = no commit.
WEB SEARCH (22 Dec 2026, honest count: 2 searches, 2 pages read, own words, inspiration only): Polar API reference, update subscription (a subscription can be set to end at the period end: applied in maxrhythm.rs, so a 3-month or 6-month period never renews by itself); a UK small-business legal guide on refund policies (a no-refund rule must say how billing, renewal and cancelling work, that access runs to the end of the paid period, what happens to the data, and must not take away rights the law gives: applied in the Billing Policy page). NOT APPLIED, TOLD: his own refund reason (the trial) is not written, because no trial is offered today (website promises law); the payment mail from billing@ waits for the Hub mailbox phase.
RULE 52 TECHNOLOGY IN THIS STEP: PostgreSQL walls with ENABLE ALWAYS triggers and a DDL guard; two hash chains (SHA-256 AND SHA-512) checked by the database when a line is written; the Rust door (Tokio, Axum) fails closed; the answer billing.rhythm travels the signed road (Ed25519 AND ML-DSA-65, HMAC-SHA256, SHA-512 seal) and the Rust WASM kernel checks it in the browser before a date is shown; WebTransport first, signed HTTP/3 as fallback; the Polar engine task runs inside the existing engine.
RULE 52 COMBO: S=yes M=N/A L=yes.

P8-1 E256_max_billing_rhythm.sql R3: the two new cycles (quarterly, six_monthly) are known by ONE pure rule; the phase43 checks are widened from it. (gate id BL-AWAM-BILL-MAXR-1)
P8-2 E256_max_billing_rhythm.sql R12: strict alternation as a pure rule: after 3 months only 6, after 6 months only 3. (gate id BL-AWAM-BILL-MAXR-2)
P8-3 E256_max_billing_rhythm.sql R12 loophole: an old open checkout of a blocked rhythm is never handed out again (billing_intent_open edited on its live text). (gate id BL-AWAM-BILL-MAXR-3)
P8-4 E256_max_billing_rhythm.sql R7: every paid 3-month or 6-month period is one row: paid from, paid until, amount; one chain per buyer. (gate id BL-AWAM-BILL-MAXR-4)
P8-5 E256_max_billing_rhythm.sql R13: the periods are append-only, written only through the door, SHA-256 AND SHA-512 checked by the database when written. (gate id BL-AWAM-BILL-MAXR-5)
P8-6 E256_max_billing_rhythm.sql R7 + advance payment: a period adds 3 or 6 calendar months after the later of now and paid until; a blocked rhythm is refused at switch-on (payment goes to review). (gate id BL-AWAM-BILL-MAXR-6)
P8-7 E256_max_billing_rhythm.sql R13: one append-only ledger of every Max billing event (refusal, price change, stop), SHA-256 AND SHA-512, no address in a line. (gate id BL-AWAM-BILL-MAXR-7)
P8-8 E256_max_billing_rhythm.sql R4: the five price rows can not be changed or deleted outside the price door, also not in replica mode. (gate id BL-AWAM-BILL-MAXR-8)
P8-9 E256_max_billing_rhythm.sql R4: ONE owner-only price door, dry run by default, keeps 3 months = 2.25x and 6 months = 4.5x monthly (25% saving) and yearly = 10x for Premium. (gate id BL-AWAM-BILL-MAXR-9)
P8-10 E256_max_billing_rhythm.sql R12 + R14: the wall on billing_intents: a rhythm checkout needs the right key AND product id, a signed-in buyer, and the allowed rhythm. (gate id BL-AWAM-BILL-MAXR-10)
P8-11 E256_max_billing_rhythm.sql loophole c: a Priority Support or other add-on payment can never shorten the paid-until date of the plan. (gate id BL-AWAM-BILL-MAXR-11)
P8-12 E256_max_billing_rhythm.sql loophole d: a renewal of a monthly or yearly plan moves active_until forward (never back). (gate id BL-AWAM-BILL-MAXR-12)
P8-13 E256_max_billing_rhythm.sql his 03:05 rule: after paid until with no payment the account stops, not one second before. (gate id BL-AWAM-BILL-MAXR-13)
P8-14 E256_max_billing_rhythm.sql loophole b: the stop holds for every member of the buyer's company (account_state edited on its live text). (gate id BL-AWAM-BILL-MAXR-14)
P8-15 E256_max_billing_rhythm.sql 3-month and 6-month periods never renew by themselves: the list of subscriptions the engine must set to end at period end. (gate id BL-AWAM-BILL-MAXR-15)
P8-16 E256_max_billing_rhythm.sql R6: Day N of M and days left from the purchase day, real calendar months (31, 30, 28, 29), in the customer's own time zone. (gate id BL-AWAM-BILL-MAXR-16)
P8-17 E256_max_billing_rhythm.sql R6 for EVERY package: the period of a paid rhythm, a subscription or the last payment. (gate id BL-AWAM-BILL-MAXR-17)
P8-18 E256_max_billing_rhythm.sql the plan ahead: the next twelve months in alternating periods with amounts and the saving. (gate id BL-AWAM-BILL-MAXR-18)
P8-19 E256_max_billing_rhythm.sql D4: alerts 14, 7, 3 and 1 days before paid until, then stopped. (gate id BL-AWAM-BILL-MAXR-19)
P8-20 E256_max_billing_rhythm.sql ONE answer for the Billing page: period, rhythm, alert, plan ahead, and the chain check with its SHA-512 head. (gate id BL-AWAM-BILL-MAXR-20)
P8-21 E256_max_billing_rhythm.sql drift census: a period without its payment, a broken chain, a paid-until that differs from the entitlement (must be EMPTY). (gate id BL-AWAM-BILL-MAXR-21)
P8-22 E256_max_billing_rhythm.sql DDL guard: walls stay ENABLE ALWAYS, the alternation strict, the stop wired; a drop is refused. (gate id BL-AWAM-BILL-MAXR-22)
P8-23 E256_max_billing_rhythm.sql rolled-back selftest with refusals: alternation, advance payment, the stop for buyer and employee, add-on can not shorten, alerts, chain. (gate id BL-AWAM-BILL-MAXR-23)
P8-24 CHECK_E256.sql CHECK_E256: 20 rows on the live database. (gate id BL-AWAM-BILL-MAXR-24)
P8-25 billx_core.rs R14: Max 3 months product id and exact price in the Rust list. (gate id BL-AWAM-BILL-MAXR-25)
P8-26 billx_core.rs R14: Max 6 months product id and exact price in the Rust list. (gate id BL-AWAM-BILL-MAXR-26)
P8-27 billx_core.rs R14: Premium yearly product id and price. (gate id BL-AWAM-BILL-MAXR-27)
P8-28 billx_core.rs R12: the same alternation rule in the Rust door. (gate id BL-AWAM-BILL-MAXR-28)
P8-29 billx_glue.rs R12: the Rust door asks the database before any checkout opens and fails closed. (gate id BL-AWAM-BILL-MAXR-29)
P8-30 billx_glue.rs R6 + R13: billing.rhythm, the caller's own account only; a broken chain shows no date. (gate id BL-AWAM-BILL-MAXR-30)
P8-31 billpub_glue.rs a visitor without an account can not buy a rhythm (the period is tied to a company from the first second). (gate id BL-AWAM-BILL-MAXR-31)
P8-32 ansign_core.rs R13: the answer is signed with Ed25519 AND ML-DSA-65, HMAC and the SHA-512 seal. (gate id BL-AWAM-BILL-MAXR-32)
P8-33 maxrhythm.rs Polar engine: sets cancel at period end for a paid rhythm; only a confirmed answer is marked done. (gate id BL-AWAM-BILL-MAXR-33)
P8-34 maxrhythm.rs GET /ready/maxrhythm: numbers only. (gate id BL-AWAM-BILL-MAXR-34)
P8-35 main.rs the rhythm task runs inside the existing Polar engine (added line, old code intact). (gate id BL-AWAM-BILL-MAXR-35)
P8-36 polar-engine-install.sh R14: the engine install adds the five product ids when missing, never changes an existing line. (gate id BL-AWAM-BILL-MAXR-36)
P8-37 billing-products.ts R14: the same products in the shared product list. (gate id BL-AWAM-BILL-MAXR-37)
P8-38 answer-verify.ts R13: the Rust WASM kernel checks the answer in the browser before a date is shown. (gate id BL-AWAM-BILL-MAXR-38)
P8-39 billing-rhythm.ts R12 on screen: the block follows the signed server answer. (gate id BL-AWAM-BILL-MAXR-39)
P8-40 billing-rhythm.ts R6: Day N of M, days left, only from real numbers. (gate id BL-AWAM-BILL-MAXR-40)
P8-41 billing-rhythm.ts R6: the Settings switch, device only, default on. (gate id BL-AWAM-BILL-MAXR-41)
P8-42 MaxRhythm.tsx R1: ONE dropdown, Every 3 months first, Every 6 months second. (gate id BL-AWAM-BILL-MAXR-42)
P8-43 MaxRhythm.tsx R12: the blocked period wears the block sign and says why. (gate id BL-AWAM-BILL-MAXR-43)
P8-44 plans.tsx R1 + R2: only the Max card in the yearly view changes; Max monthly untouched. (gate id BL-AWAM-BILL-MAXR-44)
P8-45 index.tsx R1 on the landing page. (gate id BL-AWAM-BILL-MAXR-45)
P8-46 BillingDays.tsx R6: the day counter on the Billing page of every package. (gate id BL-AWAM-BILL-MAXR-46)
P8-47 BillingDays.tsx a Max buyer pays the next period from the Billing page, also while paused. (gate id BL-AWAM-BILL-MAXR-47)
P8-48 BillingDaySettings.tsx R6: Settings > Appearance > Billing day counter. (gate id BL-AWAM-BILL-MAXR-48)
P8-49 app.tsx a paused company keeps its Billing page open. (gate id BL-AWAM-BILL-MAXR-49)
P8-50 trial-ended.tsx a paused Max company is told the truth, not that a trial ended. (gate id BL-AWAM-BILL-MAXR-50)
P8-51 PolicyGuidanceLink.tsx R9: the card line For further questions, please visit our Billing Policy page. (gate id BL-AWAM-BILL-MAXR-51)
P8-52 billing-policy.tsx R10: the refund section with the reasons. (gate id BL-AWAM-BILL-MAXR-52)
P8-53 billing-policy.tsx R11 + R12: Business Max periods explained. (gate id BL-AWAM-BILL-MAXR-53)
P8-54 billing-policy.tsx R11: the rest in questions and answers. (gate id BL-AWAM-BILL-MAXR-54)
P8-55 SiteFooter.tsx R9: a separate Billing Policy section in the footer (his verbatim order). (gate id BL-AWAM-BILL-MAXR-55)
P8-56 billing-rhythm.test.ts test: ids and prices equal everywhere. (gate id BL-AWAM-BILL-MAXR-56)
P8-57 MAX-BILLING-RHYTHM-RULES-22DEC.md R14: the ids saved in the table. (gate id BL-AWAM-BILL-MAXR-57)
P8-58 BillingAlertBanner.tsx his line 19: the paid-until reminder (14, 7, 3, 1 days) shows inside the app on every page, with Open Billing; closable for the session. (gate id BL-AWAM-BILL-MAXR-58)
P8-59 billing-policy.tsx his example text: each period is one single, predictable payment; active for the full period paid. (gate id BL-AWAM-BILL-MAXR-59)
P8-60 billing-policy.tsx R10 his own refund reason, first in the list: a 3-day trial in which everything is offered. (gate id BL-AWAM-BILL-MAXR-60)
P8-61 billing-policy.tsx R11 his example text: three billing cycles, 25% saving equivalent to 375,000 over twelve months. (gate id BL-AWAM-BILL-MAXR-61)
P8-62 billing-policy.tsx R12 FINAL: never two 3-month periods in a row, never two 6-month periods. (gate id BL-AWAM-BILL-MAXR-62)
P8-63 billing-policy.tsx R11 his example text: cancel any time, GBP excl. taxes, Polar merchant of record, hello@ and resolved@ contacts. (gate id BL-AWAM-BILL-MAXR-63)
P8-64 E256_max_billing_rhythm.sql an account is never closed for a payment: freeze only at 12:00 UTC of the third grace day. (gate id BL-AWAM-BILL-MAXR-64)
P8-65 E256_max_billing_rhythm.sql 3 grace days: day 1 purple, day 2 yellow, day 3 red. (gate id BL-AWAM-BILL-MAXR-65)
P8-66 E256_max_billing_rhythm.sql alerts 5, 3, 2, 1 days before the due day. (gate id BL-AWAM-BILL-MAXR-66)
P8-67 E256_max_billing_rhythm.sql the due moment for every package: Max periods and lapsed Polar package subscriptions. (gate id BL-AWAM-BILL-MAXR-67)
P8-68 FreezeLayer.tsx frozen: login stays, block cursor, every click shows his popup, only Billing opens. (gate id BL-AWAM-BILL-MAXR-68)
P8-69 billing-rhythm.ts his popup line word for word. (gate id BL-AWAM-BILL-MAXR-69)
P8-70 app.billing.tsx frozen Billing: own package Pay now. (gate id BL-AWAM-BILL-MAXR-70)
P8-71 app.billing.tsx frozen Billing: smaller packages Downgrade. (gate id BL-AWAM-BILL-MAXR-71)
P8-72 billing-policy.tsx the original Anexomail logo and menu on the Billing Policy page (his 05:00 word: logo on every page). (gate id BL-AWAM-BILL-MAXR-72)
P8-73 privacy.tsx the original Anexomail logo and menu on the Privacy page. (gate id BL-AWAM-BILL-MAXR-73)
P8-74 billing-policy.tsx the policy says his grace and freeze rule. (gate id BL-AWAM-BILL-MAXR-74)
P8-75 app.billing.tsx unpaid (grace or frozen): green tick on the current plan and Pay now; smaller Downgrade, bigger Upgrade. (gate id BL-AWAM-BILL-MAXR-75)
P8-76 billpub_glue.rs a visitor's Max checkout goes to Polar like every package, never to the signup page. (gate id BL-AWAM-BILL-MAXR-76)
P8-77 E256_max_billing_rhythm.sql a visitor's Max intent opens (cycle taken from the product); the switch-on still checks the alternation. (gate id BL-AWAM-BILL-MAXR-77)

P8-78 (BL-AWAM-BILL-MAXR-78) His 22 Dec 2026 05:36 word: the account Billing page shows all six packages (Basic, Pro, Business, Business Pro, Business Premium, Business Max) from the same list as the Plans page. IN CODE.
P8-79 (BL-AWAM-BILL-MAXR-79) The Max card on Billing in the yearly view carries the same one dropdown: Every 3 months first, Every 6 months second; price and note change, features stay. IN CODE.
P8-80 (BL-AWAM-BILL-MAXR-80) A signed-in customer buying Premium or a Max period from Billing goes through billing.changePlan: Upgrade or Downgrade label, a Max rhythm period stacks after paid-until. IN CODE.
P8-81 (BL-AWAM-BILL-MAXR-81) His 22 Dec 2026 05:50 word: Basic card says its user count. IN CODE.
P8-82 (BL-AWAM-BILL-MAXR-82) His 22 Dec 2026 05:50 word: Pro card says its user count. IN CODE.
P8-83 (BL-AWAM-BILL-MAXR-83) His 22 Dec 2026 05:50 word: Business card says its user count. IN CODE.
P8-84 (BL-AWAM-BILL-MAXR-84) His 22 Dec 2026 05:50 word: Business Premium card says its user count. IN CODE.
P8-85 (BL-AWAM-BILL-MAXR-85) His 22 Dec 2026 05:50 word: the locked-feature panel says the same user counts. IN CODE.
P8-86 (BL-AWAM-BILL-MAXR-86) His 22 Dec 2026 06:02 word: the public top menu sits in a wider header column from 1536 px, so it never spills sideways. IN CODE.
P8-87 (BL-AWAM-BILL-MAXR-87) His 22 Dec 2026 06:02 word: below 1536 px the menu button opens the same list, Coming soon chips included. IN CODE.
P8-88 (BL-AWAM-BILL-MAXR-88) His 22 Dec 2026 06:02 word: his saved lines matched with the repo; the exact restart point is written. IN CODE.
