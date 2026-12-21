
# Polar products for Business Premium and Business Max (P8, his word 22 Dec 2026 01:47 PKT)

SIDE: AWAM. Rows 10 and 11, P8 AW-BILL. Polar engine code is NOT touched.

## His decision (written line by line)

1. Business Premium: one MONTHLY product (GBP 21,000) and one YEARLY product (GBP 210,000, two months free). The same pattern as the four plans already on Polar.
2. Business Max: one MONTHLY product (GBP 125,000) and one product billed EVERY 6 MONTHS (GBP 562,500 per charge). Two charges a year = GBP 1,125,000 = the price of 9 months (3 months free).
3. Polar has no "free months". The 6-month product is a fixed price that is 25 percent below 6 x 125,000 (GBP 750,000). Saving: GBP 187,500 per charge, GBP 375,000 a year.
4. Every charge stays far below the Polar ceiling of GBP 999,999.99, also with tax added at checkout.
5. The billing cycle of a Polar product is locked once it is made. His word: "mainay soch liya hai".
6. Make everything in the Polar SANDBOX first, then the same on LIVE.
7. Currency GBP. Check in the dashboard that GBP is offered before saving.
8. The checkout that exists today is used. Nothing new is built for checkout. The monthly checkout stays intact.
9. He sends the four product ids. They go into the product id env file on his server (/opt/polar-rust-payment/.env) and into the repo lists, then connect to the existing Polar engine. Checkout opens = proof.
10. Pricing (Plans) page: Monthly "GBP 125,000 / month". 6-monthly (recommended) "GBP 562,500 every 6 months. Save GBP 187,500 per charge, GBP 375,000 a year." Next to "3 months free" the page must say "Billed every 6 months", with a note that further enquiries go to hello@anexomail.com, so no customer reads it as a whole free year.
11. Payment confirmation: the existing Polar engine (signed messages + its own poll of Polar) already switches an account on. Nothing new.

## Steps on Polar (his hands)

1. Open the Polar dashboard in SANDBOX.
2. Catalog, New Product.
3. Paste the name and the description from the blocks below.
4. Pricing: Recurring subscription. Interval as written for each product.
5. Fixed price, currency GBP, amount as written.
6. Metadata: four rows, Type String (table below).
7. Create Product. Copy the product id.
8. Repeat for all four products in this order: Premium monthly, Premium yearly, Max monthly, Max every 6 months.
9. Send the four ids in chat. Claude wires them, gives the install line, then a test checkout in sandbox.
10. Same steps on LIVE, new ids, same wiring.

## Product 1: ANEXOMAIL Business Premium (monthly)

- Name: `ANEXOMAIL Business Premium`
- Recurring, every 1 month. Fixed price GBP 21,000.
- Metadata: brand=anexomail, kind=plan, plan=business_premium, billing_cycle=monthly

```text
For large companies: mailboxes on your own domain, one price for the whole company.

- Everything in Basic, Pro, Business and Business Pro
- Up to 7,000 users, no per-user fees
- Mailboxes on your company's own domain
- 70TB shared storage for the whole company
- Email attachments up to 100MB
- 350TB monthly transfer for the whole company
- Sign in with your company address once your domain is verified
- Priority Support included, response within 12 hours

Priced per company, not per user. Billed monthly in advance, cancel at the end of any month.
```

## Product 2: ANEXOMAIL Business Premium (yearly)

- Name: `ANEXOMAIL Business Premium`
- Recurring, every 1 year. Fixed price GBP 210,000.
- Metadata: brand=anexomail, kind=plan, plan=business_premium, billing_cycle=yearly

```text
For large companies: mailboxes on your own domain, one price for the whole company.

- Everything in Basic, Pro, Business and Business Pro
- Up to 7,000 users, no per-user fees
- Mailboxes on your company's own domain
- 70TB shared storage for the whole company
- Email attachments up to 100MB
- 350TB monthly transfer for the whole company
- Sign in with your company address once your domain is verified
- Priority Support included, response within 12 hours

Yearly: GBP 210,000, two months free. Billed once a year, cancel at renewal.
```

## Product 3: ANEXOMAIL Business Max (monthly)

- Name: `ANEXOMAIL Business Max`
- Recurring, every 1 month. Fixed price GBP 125,000.
- Metadata: brand=anexomail, kind=plan, plan=business_max, billing_cycle=monthly

```text
The whole Anexomail workspace for your company, with unlimited users.

- Everything in Basic, Pro, Business, Business Pro and Business Premium
- Unlimited users, no per-user fees
- Mailboxes on your company's own domain
- 250TB shared storage for the whole company
- Email attachments up to 250MB
- 500TB monthly transfer for the whole company
- Sign in with your company address once your domain is verified
- Priority Support included, response within 12 hours

Priced per company, not per user. Billed monthly in advance, cancel at the end of any month.
```

## Product 4: ANEXOMAIL Business Max (billed every 6 months)

- Name: `ANEXOMAIL Business Max (billed every 6 months)`
- Recurring, every 6 months (API: recurring_interval month, recurring_interval_count 6). Fixed price GBP 562,500.
- Metadata: brand=anexomail, kind=plan, plan=business_max, billing_cycle=six_monthly

```text
The whole Anexomail workspace for your company, with unlimited users.

- Everything in Basic, Pro, Business, Business Pro and Business Premium
- Unlimited users, no per-user fees
- Mailboxes on your company's own domain
- 250TB shared storage for the whole company
- Email attachments up to 250MB
- 500TB monthly transfer for the whole company
- Sign in with your company address once your domain is verified
- Priority Support included, response within 12 hours

Billed every 6 months: GBP 562,500 per charge instead of GBP 750,000.
Two charges a year come to GBP 1,125,000, the price of 9 months (3 months free across the year).
Cancel at the end of any 6-month period. Questions: hello@anexomail.com
```

## Metadata table (Polar: Key, Type String, Value; Add Metadata after each row)

| Product | brand | kind | plan | billing_cycle |
|---|---|---|---|---|
| 1 | anexomail | plan | business_premium | monthly |
| 2 | anexomail | plan | business_premium | yearly |
| 3 | anexomail | plan | business_max | monthly |
| 4 | anexomail | plan | business_max | six_monthly |

## Env names for his server (ids come from him, never invented)

| Env name | Product |
|---|---|
| POLAR_PRODUCT_PLAN_BUSINESS_PREMIUM_MONTHLY | 1 |
| POLAR_PRODUCT_PLAN_BUSINESS_PREMIUM_YEARLY | 2 |
| POLAR_PRODUCT_PLAN_BUSINESS_MAX_MONTHLY | 3 |
| POLAR_PRODUCT_PLAN_BUSINESS_MAX_6MONTH | 4 |

## What Claude does after the ids arrive (code, in order)

1. server/config/billing-products.ts and server/rust/billx_core.rs: four new rows (the rows of the four existing plans stay word for word). New cycle value six_monthly only for Max.
2. SQL extension (E-file, steel level): the price and product checks of E250 and the plan lists accept the four products and the six_monthly cycle; the old rows unchanged.
3. Plans page and Billing page: the Max yearly button opens the 6-month product; the card shows "Billed every 6 months" with the hello@anexomail.com note.
4. One env line command for his server (the product ids), then the WEB line, then a sandbox test checkout.
5. GREEN only after the sandbox checkout opens and the account switches on.

## Honest notes

- The mailbox hello@anexomail.com is not built yet (Hub phase I, Mailboxes). A customer who writes there has no reply until that mailbox exists. His word decides whether the note shows before that.
- GBP on his Polar account is not confirmed by me; the dashboard shows it.
- A card issuer may decline a very large single charge even below the Polar ceiling. A bank transfer invoice (11 Dec design) stays the fallback, on his word.
- No refund is offered anywhere.

## PRODUCT IDS RECEIVED (his 22 Dec 2026 03:46 paste)
| Env name | Product id |
|---|---|
| POLAR_PRODUCT_PLAN_BUSINESS_PREMIUM_MONTHLY | 44ba4f25-03ae-4993-b446-12a3ca855ea6 |
| POLAR_PRODUCT_PLAN_BUSINESS_PREMIUM_YEARLY | 49dbf040-e3be-4b12-8ce8-e2dc2ad944e0 |
| POLAR_PRODUCT_PLAN_BUSINESS_MAX_MONTHLY | ed0708d6-9772-4991-9dce-8f76b01ea237 |
| POLAR_PRODUCT_PLAN_BUSINESS_MAX_6MONTH | 5463349a-5ac6-4f41-8247-6fcba43b75c7 |
| POLAR_PRODUCT_PLAN_BUSINESS_MAX_3MONTH | ca01ff21-45fb-4293-bbbc-0ad8026a9ae4 |

Product 5 (made by him on Polar): name "ANEXOMAIL Business Max (billed every 3 months)", Recurring, every 3 months, Fixed price GBP 281,250, metadata billing_cycle quarterly. The full rules are in docs/claude/MAX-BILLING-RHYTHM-RULES-22DEC.md.
