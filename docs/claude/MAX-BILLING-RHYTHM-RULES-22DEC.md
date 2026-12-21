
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
