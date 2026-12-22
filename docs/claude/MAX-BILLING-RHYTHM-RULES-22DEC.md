
# Business Max billing rhythm: his rules, line by line (22 Dec 2026 03:05 PKT)

SIDE: AWAM. Row 11, P8 AW-BILL. DISCUSSION ONLY, NOTHING BUILT. Code only after his word.

## His words (kept as he said them, in plain English)

1. Launch rule: the product is launched ONLY when the Hub mailbox is ready, wired and working, and he has sent and received mail with test accounts. Not before. (hello@anexomail.com question is closed by this.)
2. Install lines only when something is to be installed (SQL or WEB). Otherwise no install lines.
3. Max products: monthly GBP 125,000; every 3 months GBP 281,250; every 6 months GBP 562,500. Polar products are made; ids come later, or he puts them on the server himself.
4. Months paid = months given. When a paid period ends and the next payment is not made, the account waits (stopped) until paid.
5. A 6-month buyer gets an alert before the end: pay the 3-month instalment.
6. Advance payment is allowed. The billing section shows it; the system records the advance; his words: "its 3 months run and the other 3 months run free".
7. LOOPHOLE HE CLOSES: after a 6-month payment the user can NEVER pay another 6 months until 1 year from the purchase date. The purchase date is marked in the system with a hash.
8. On that block the 6-month button shows the blocked sign and a note: either pay 2 instalments of 3 months, or downgrade to Max monthly or another package.
9. A 6-month user may cancel and downgrade: to Max monthly or any other package.
10. Max card note (his text):
    ANEXOMAIL Business Max: flexible billing. Choose the billing rhythm that suits your finance team:
    - Monthly: £125,000 per month
    - Every 3 months: £281,250 per quarter (save 25%)
    - Every 6 months: £562,500 per half-year (save 25%, best value)
    Longer billing cycles save you £375,000 a year compared with monthly billing, and mean fewer invoices to process.
11. Two checkouts in the yearly part (one says 6 months, one says 3 months). The monthly card stays separate and independent, as today.
12. Policy page gets a section named BILLING POLICY; the refund words move there and everything is written in detail.
13. SQL will be edited; discuss which SQL, in easy words.

## Claude's reading and proposal (his word decides)

### The year (contract year)
- Day 1 = the date of the first 6-month payment. Stored once, never changed, with a SHA-256 AND SHA-512 ledger line.
- Within that year: 6 months paid, then 2 x 3-month instalments = GBP 1,125,000 = 9 months' price, 3 months free (his promise; the SQL total stays 1,125,000).
- The 6-month button is blocked until the anniversary (his rule 7). Reason shown, with the two choices of rule 8.
- At the anniversary the year closes; the customer may choose 6 months again.

### Paid until
- One date per company: "Paid until". Every payment moves it forward by the months it buys. Advance payments stack.
- Billing page shows: Paid until <date>, the next payment and its amount, and the history with signed receipts (E250 chain, already live).
- After "Paid until" with no payment: the account stops (his rule 4). OPEN D1: incoming mail kept and held (proposal: yes, never lost) or refused.

### Reminders
- Before "Paid until": 14, 7, 3 and 1 days (proposal). In the app at once; by mail only after the Hub mailbox exists (rule 1).

### Closing the loophole in three places
1. Screen: the 6-month button is blocked with the note.
2. Rust door billing.intent: refuses a 6-month checkout inside the year (a direct call cannot pass).
3. SQL wall: the database itself refuses a second 6-month intent inside the year, and a paid 6-month payment that should not exist goes to review, never switched on silently.
4. Polar: turn OFF "Enable subscription plan changes" in Polar Customer Portal (Polar docs), so nobody switches products inside Polar.

### Checkouts
- Max card: Monthly button (unchanged). Below it: "Every 3 months" and "Every 6 months", two separate Polar products, the existing checkout code.

### Which SQL (easy words)
- Applied SQL files are never edited (the run ledger would run them again). The change is ONE new extension file (planned E256), the way E219, E220 and E221 extended older files.
- What it changes:
  a. phase43 price book and billing_intents: today only 'monthly' and 'yearly' are allowed; add 'quarterly' and 'six_monthly'.
  b. Price book rows for the five new products (amounts in pence, product ids when he gives them).
  c. E250 payment checks: accept the new products with their exact pence.
  d. NEW: contract-year table, paid-until per company, the 6-month wall, reminder dates, hash ledger.
  e. entitlement_state.active_until = paid until.

### Things to check in his text (website promises law)
- Both rhythms really save 25% (281,250 vs 375,000; 562,500 vs 750,000). "best value" on the 6-month line is not more value; proposal: "fewest invoices".

### Billing policy section
- The footer has only the link "Billing & seats policy"; the refund words are already on /billing-policy, not in the footer. The new BILLING POLICY section goes on that page. Footer changes only on his exact words.

## Web (honest count: 2 searches, 2 pages read, 22 Dec 2026)
- Polar docs: Settings > Customer Portal > "Enable subscription plan changes" off stops customers changing plans themselves; changes then only by our API.
- Google Workspace Annual/Fixed-Term plan: commitment for the term, monthly payment possible, cancel without penalty only at the end; switching takes effect at renewal. Inspiration only.

---

## HIS 22 DEC 2026 03:46 PKT WORDS, LINE BY LINE (these replace the proposal above where they differ)

| # | His word (short, his meaning kept) | How it is built |
|---|---|---|
| R1 | Max yearly area = ONE DROP DOWN: first "Every 3 months", second "Every 6 months". The card price changes with the choice. All features stay the same; only the 3-month line or the 6-month line changes. Same idea as today's monthly / yearly switch. | Max card, yearly switch on: a select with the two rhythms, price and one note line change. |
| R2 | MAX MONTHLY STAYS INTACT, NO TOUCH. | Max monthly card, product, checkout untouched. |
| R3 | a: phase43 cycles widened, written at the world's advanced level, loophole proof. | SQL E256 (extension; applied files never edited, the sha ledger would re-run them). |
| R4 | b: price book rows for the five products, to the penny: haan. | E256 section 2. |
| R5 | c: E250 accepts the new products with exact pence. LATER: join the receipts and send ONE payment mail automatically from billing@anexomail.com with the receipts. | E250 reads the intent's amount (unchanged); the mail waits for the Hub mailbox phase (launch rule). |
| R6 | d: the month starts on the day the user buys. No fixed billing day like Hetzner's 18th. The billing page tells the date; even the days are counted: a 31-day month counts 31, a 30-day month 30; Day 1, Day 2, Day 3, remaining days. A user who does not want it switches it OFF in Settings (toggle), ON again any time. EVERY PACKAGE gets it. | Billing page "Day N of M, K days left", Settings > Billing day counter toggle; period from the purchase day (calendar months). |
| R7 | e: account active until = paid until. | E256 billing_apply_entitlement: rhythm periods add 3 or 6 calendar months to the later of now and paid until. |
| R8 | "best value" is NOT written; rest of the text stays. | Card and policy say "fewest invoices" nowhere false; "best value" removed. |
| R9 | ALL billing matters move to BILLING POLICY. A separate BILLING POLICY section in the FOOTER, in every case. Every package plan card says: "For further questions, please visit our Billing Policy page." and the user is redirected there. | /billing-policy rewritten; footer section by his verbatim order (CHAIRMAN_FOOTER_OK for that commit); plan card line. |
| R10 | Refund section: say WHY Anexomail does not refund. His personal reason: the trial gives the experience first. Other reasons from web search. | Policy page refund section. TRIAL NOTE: the trial is rebuilt last and is NOT offered today, so the page does not promise a trial (website promises law); the trial reason goes in when the trial is live. |
| R11 | Policy example text: rewrite professionally for EVERY package, rest into the FAQ, grammar checked. | Policy page: one section per package, then FAQ. |
| R12 | STRICT ALTERNATION: after a 3-month payment the next long period MUST be 6 months (3 months is blocked); after a 6-month payment the next MUST be 3 months (6 months is blocked). Mandatory. | Screen block sign + note, Rust door refusal, SQL wall on the intent, and the switch-on refuses (payment goes to review, never silent). |
| R13 | Very strict in the database, the WASM kernel, hash and double signatures, every hard Rule 52 technology. | Ledger SHA-256 AND SHA-512 checked by the database; the rhythm answer travels the signed road (Ed25519 AND ML-DSA-65, HMAC, SHA-512 seal) checked by the Rust WASM kernel. |
| R14 | Product IDs saved in the table (below). | Done; code lists equal the table. |

### Decisions taken from his words
- D2 is answered by R12: a direct 3-month buyer must take 6 months next.
- The older rule "no second 6-month inside one year from the purchase day" is SUPERSEDED by R12 (strict alternation). Both together cannot work (6, then 3, then a 3 would be needed but R12 blocks it), so the newest word wins.
- D3 answered by R8. D1 (mail kept while stopped) and D4 (alerts 14/7/3/1) stay the proposal; alerts show inside the app, mail only after the Hub mailbox.
- The 3-month and 6-month periods DO NOT renew by themselves: the Polar engine sets "cancel at period end" right after the period starts (Polar PATCH /v1/subscriptions/{id} cancel_at_period_end true). The customer pays the next period himself, which by R12 is the other rhythm; unpaid = the account waits (his 03:05 rule). Max monthly renews automatically as today.
- Advance payment: the next rhythm can be bought before the current period ends; its months start after the paid-until date (stacked), never lost.
- Max rhythm to Max rhythm is never a "replace" (the old period is never cut short); any other plan change keeps his old rule (new plan in full, old closed after the new is active, no refund).

### PRODUCT IDS (his 22 Dec 2026 03:46 paste, in his order)
| # | Product | Env name | Product id | Price | Billing |
|---|---|---|---|---|---|
| 1 | Business Premium monthly | POLAR_PRODUCT_PLAN_BUSINESS_PREMIUM_MONTHLY | 44ba4f25-03ae-4993-b446-12a3ca855ea6 | GBP 21,000 | every month |
| 2 | Business Premium yearly | POLAR_PRODUCT_PLAN_BUSINESS_PREMIUM_YEARLY | 49dbf040-e3be-4b12-8ce8-e2dc2ad944e0 | GBP 210,000 | every year (2 months free) |
| 3 | Business Max monthly | POLAR_PRODUCT_PLAN_BUSINESS_MAX_MONTHLY | ed0708d6-9772-4991-9dce-8f76b01ea237 | GBP 125,000 | every month (intact) |
| 4 | Business Max every 6 months | POLAR_PRODUCT_PLAN_BUSINESS_MAX_6MONTH | 5463349a-5ac6-4f41-8247-6fcba43b75c7 | GBP 562,500 | 6 months, save 25% |
| 5 | Business Max every 3 months | POLAR_PRODUCT_PLAN_BUSINESS_MAX_3MONTH | ca01ff21-45fb-4293-bbbc-0ad8026a9ae4 | GBP 281,250 | 3 months, save 25% |

---

## BUILT ON 22 DEC 2026 (written and tested, see the checklist docs/claude/P8-BL-AWAM-BILL-MAXR-FEATURE-CHECKLIST-22DEC.md, 57 lines)

### Polar Customer Portal (his 03:16 question): ALL SIX SWITCHES OFF
Allow plan changes OFF, Allow unit changes OFF, Allow seat management OFF, Allow pausing OFF, Allow email address changes OFF, Show metered usage OFF. Reason: a plan change inside Polar would go around the alternation; seats, pausing and usage are not sold; the account address is the Anexomail sign-in.

### Loopholes found while reading the old SQL, all closed in E256
- a. Nothing stopped an account when its paid-until date passed. Now it stops (account_state), and the Billing page stays open.
- b. Members of the buyer's company kept working after the buyer's period ended. Now the stop holds for the whole company.
- c. A Priority Support payment (1 month) could cut the plan's paid-until date down to one month. Now an add-on can never shorten it.
- d. A renewal of a monthly or yearly plan never moved the paid-until date. Now it does.
- e. A rhythm checkout could be opened with the wrong key and the right product id (or the other way). The wall needs both.
- f. An old open checkout of a rhythm that became blocked was handed out again. Now it is not.

### Rules added while building (his word decides, each can be changed)
- A 3-month or 6-month period needs a signed-in account; a visitor is asked to create an account first.
- Max monthly, Premium monthly and Premium yearly use the ordinary checkout button; only the two Max rhythms use the dropdown.
- A paused company: workspace closed for everyone, Billing page open, mail kept; the page says "Your paid period has ended", never "trial".
- The day counter is on by default for every package; Settings > Appearance > Billing day counter turns it off (this device).
- Price door (owner only): if the Max monthly price ever changes, the 3-month and 6-month rows follow by the same promise (2.25x and 4.5x).

### Honest limits
- Nothing is installed yet. The first real 3-month or 6-month payment is seen only when a customer pays.
- "Incoming mail is kept while paused" is true because mail delivery does not read the account state; it has not been tried live with a paused company.
- A paused person who is already inside the workspace is refused by the server doors; the screen sends him to the paused page at the next load.
- The policy page does not name a trial (none is offered today).

## MATCH OF HIS PASTE (22 Dec 2026 04:24 PKT, "IS MAIN SE KYA KYA AYA HAI REAL CODES MAIN JO NAHI AYA HAI WOH BHI CODES MAIN DALO MATCH KERO")
| His line | In code | Where |
|---|---|---|
| Paid until per company, every payment moves it, advance stacks | YES | E256 max_rhythm_apply256, billing_until_guard256 |
| No payment after paid until = account stops | YES | E256 account_state edit, stop for buyer and company |
| Alert 14/7/3/1 IN THE APP | YES (added now) | BillingAlertBanner.tsx on every workspace page + Billing page |
| Billing page: paid until, next payment and amount, signed receipts | YES | BillingDays.tsx (next Max period and its price), PaymentReceipts.tsx |
| Block sign + note, loophole closed at screen, Rust, SQL, payment | YES | MaxRhythm.tsx, billx_glue.rs rhythm_gate, E256 wall, switch-on refusal |
| Polar portal switch off | HIS HANDS | all six switches OFF |
| Dropdown 3 months first, 6 months second, price and one line change | YES | MaxRhythm.tsx, plans.tsx, index.tsx |
| Max monthly intact | YES | untouched |
| a phase43 cycles widened, loophole proof | YES | E256 (extension, the applied file is never edited) |
| b price rows to the penny | YES | E256 + price wall + price door |
| c E250 exact pence | YES | E250 reads the intent amount; one penny wrong is not switched on |
| c later: one mail from billing@ with the receipts | LATER (his launch rule) | Hub mailbox phase |
| d month starts on the purchase day, day counter, Settings toggle, every package | YES | billing_days256, BillingDays.tsx, BillingDaySettings.tsx |
| e active until = paid until | YES | E256 |
| best value not written | YES | test checks every file |
| Billing Policy page, footer section, card line | YES | billing-policy.tsx, SiteFooter.tsx, PolicyGuidanceLink.tsx |
| Refund section with reasons | YES, five reasons | billing-policy.tsx #refunds |
| His own reason (3-day trial) | NOT WRITTEN, ON PURPOSE | no trial is offered today; a page line is a promise (website promises law); goes in the day the trial is live |
| Example text rewritten for every package, rest in FAQ | YES | billing-policy.tsx, 9 questions; predictable-payment sentence added now |
| Example text "renews automatically" for Max | CHANGED, ON PURPOSE | a 3-month period renewing as 3 months again would break his strict alternation, so 3/6-month periods end at their period end and the customer pays the other one; monthly and yearly renew automatically |
| "Contact us at ___" (blank in his text) | hello@anexomail.com | billing-policy.tsx |
| Strict alternation, database very strict, WASM kernel, hash, double signatures | YES | E256 chains SHA-256 AND SHA-512, signed answer Ed25519 AND ML-DSA-65 checked by the Rust WASM kernel |
| The older "year" rule (line 21 of the paste) | SUPERSEDED by his own alternation word | both together can not work |
| D1 mail kept while stopped | YES | mail delivery does not read the account state, so mail keeps arriving; not yet tried live with a paused company |
| D2, D3, D4 | YES | alternation; no best value; 14/7/3/1 |
| Five product ids saved | YES | table above, Rust, SQL, installer, shared list, one test keeps them equal |

## HIS 22 Dec 04:32 WORD: EVERY WORD OF HIS IN CODE, HIS DECISION IS FINAL

- His refund reason (3-day trial in which everything is offered) = now the FIRST reason on the Billing Policy page.
- His example text = now in the Business Max section almost word for word (three billing cycles, single predictable payment, 25% saving equivalent to GBP 375,000 over twelve months, active for the full period paid, cancel any time, GBP excluding taxes calculated at checkout, Polar merchant of record, hello@anexomail.com for a different arrangement, resolved@anexomail.com for support).
- FINAL: never two 3-month periods in a row, never two 6-month periods in a row (written on the page, enforced by E256).
- Renewal: monthly renews automatically; a 3-month or 6-month period is followed by the other length, paid from the Billing page, reminders 14, 7, 3, 1 days.
- Still later by his own word (R5 BAAD MAIN): the payment mail from billing@anexomail.com, with the Hub mailbox.

## HIS 22 Dec 04:49 AND 05:00 WORDS (STANDING)

- An account is NEVER closed because of a payment (his old note to the first builder, phase50 "grace 3 din", "block kabhi nahi"). Login always works.
- Alerts in the app 5, 3, 2, 1 days before the due day. Then 3 grace days: day 1 PURPLE, day 2 YELLOW, day 3 RED. On the red day at 12:00 UTC the workspace FREEZES.
- Frozen: no mail opens, nothing opens, block cursor; every click shows "Please pay your bill and continue your services."; only Billing opens; the package in use shows Pay now, the others show Downgrade. Nothing is deleted, incoming mail is kept.
- Holds for every package (Max 3/6-month periods and lapsed Polar package subscriptions).
- hello@anexomail.com = ENQUIRIES (not "arrangement"); resolved@anexomail.com = support.
- Billing Policy Max section = only his words: one dropdown, Every 3 months first, Every 6 months second, the card price changes, features the same, only the period line changes. My invented renewal sentence ("the next period is the other length, confirm and pay from Billing") and the "three billing cycles / over twelve months" lines are REMOVED by his word ("YEH LINES FALSE HAI").
- The original Anexomail logo on every public page (Billing Policy and Privacy now carry the site menu with the logo).
- Repo note (his "yeh dono add kero"): renewal = monthly renews by itself at Polar; trial = rebuilt last, launch only when everything is ready.

## HIS 22 Dec 05:12 WORD (STANDING)
- Unpaid (grace days or frozen): the CURRENT plan card shows a GREEN TICK and PAY NOW; packages below show DOWNGRADE, packages above show UPGRADE (Basic gets Upgrade options; Pro and above get Downgrade on smaller ones).
- The Business Max checkout goes straight to the Polar checkout like every other package, never to the signup page first (the earlier "sign in first" rule is withdrawn). A visitor has no history; when the paid intent is claimed by an account, the switch-on still refuses a broken alternation.
