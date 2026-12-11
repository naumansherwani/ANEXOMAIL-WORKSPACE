# AWAM: HOW TO RAISE A PACKAGE LIMIT OR ADD A PACKAGE (written 12 Dec 2026 02:xx PKT, his word in anger: "I CANNOT RAISE THE LIMITS OF EXISTING PLANS OR ADD TWO PLANS, THE ANSWER IS WRITTEN IN THE REPO")

This file is the answer. It is short on purpose. Every step names the file it comes from.

## A. Raise or lower a limit of an EXISTING package (Basic, Pro, Business, Business Pro, Business Premium, Business Max)

One call, from SQL (service role only). Five keys: `storage_gb`, `attach_mb`, `chat_file_gb`, `pool_gb`, `seats`.

1. Look first (dry run is the default, nothing is written):
   `select public.package_limit_set230('business_premium', 'storage_gb', 80000, 'his word 12 Dec 2026: Premium pool raised to 80 TB', false);`
   The answer lists every place that would change, with the old and the new number.
2. Then the same call with `true`. It changes, in the order the guards need: the chart (`package_fact` or `package_seat_cap`), `file_chart()` (rebuilt, every other row exactly as it was), `file_plan_limits` (file size and user cap TOGETHER, then the pool), `storage_plans` (pooled plans only), `plan_catalog` (only a key that row already has), and writes ONE line on the governance chain (SHA-256 and SHA-512). It reads back `package_limit_report229()` and says `ok` only if every place now matches.
3. It REFUSES: an unknown plan or key, zero or a fraction where a whole number is needed, a reason shorter than 10 characters, an ANEXOChat file number on Basic or Pro, and any number that breaks the LADDER (a package that costs more may never have a smaller number than a package that costs less).
4. Check: `select * from public.package_limit_drift229();` must be empty. `docs/cursor-work/sql/CHECK_E230.sql` also demands it.

Where it lives: `docs/cursor-work/sql/E230_package_limit_door.sql`, tested on a scratch database built from the REAL `anexochat/sql/phase13_15_file_engine.sql`, `phase61_file_limits_quota.sql` (the chart guard and the generated columns) and `E201`.

What it does NOT do (it says so in its answer, it never guesses): a per-mailbox plan's `storage_plans` row (Basic, Pro, Business: per_mailbox_bytes x mailbox_limit is its own model), a fractional ANEXOChat file number in the interop registry (whole GB there), and the monthly pool under the phase61 guard (the pool is metered per user; `package_fact.pool_gb` is the company number).

## B. Why it was not simple before (what I found reading the repo)

The chart is data, but a limit is ENFORCED in six places and they have an order:

| Place | What it holds | Rule you must know |
|---|---|---|
| `package_fact`, `package_seat_cap` (E201) | the chart | change only inside a numbered SQL object that sets `anexo.package_cap_migration = 'E201'` |
| `file_chart()` (phase61, E201, E229) | ANEXOChat file size and user cap, typed numbers | a function: it must be rebuilt, not updated |
| `file_plan_limits` (phase13_15, phase61) | file size, user cap, pool | guard trigger `file_plan_limits_chart`: a charted plan's row must equal file_chart; the monthly limit must stay NULL; three columns are GENERATED (never insert them) |
| `storage_plans` (phase48) | pooled or per-mailbox storage | pooled plans: `pooled_bytes` |
| `plan_catalog`, `plan_interop` (E100) | interop gate: attachment, users, storage, chat file | whole numbers; matrix must be complete (`plan_interop_audit`) |
| Rust and TypeScript plan lists | who may use a feature | `docs/cursor-work/server/plan-sites-scan.py` lists them |

## C. Add a NEW package: ONE CALL (E230 edited 12 Dec 2026 02:5x, his words: find the ROOT solution; do not write SQL on SQL, edit the SQL that exists)

The root cause (read in the repo): a plan lived in FIFTEEN places: seven DATA tables, six CLOSED LISTS in CHECK constraints, two functions with a FIXED LIST of plan names (`file_chart`, `plan_rank227`) and three FIXED LISTS in guards (`storage_plans_guard227`, `plan_data_guard228`, `package_file_chart_rows230`). The top SaaS products (Stripe, Stigg, Lago, Chargebee; RULE-52-COMBO-LAW THIRTIETH ENTRY) keep a plan as a bundle of entitlement rows and the application asks for a limit, never for a plan name. So now:

```sql
-- 1) look (writes nothing, answers every place and every refusal as data)
select public.package_plan_add230('business_plus', 'business_premium', 'Business Plus', 5, 7000, 30000, 80, 2.5, 100000, 2000,
                                  'his word <date>: Business Plus between Business Pro and Premium', false, true);
-- 2) the same call with apply = true (the 12th argument); the last argument true = move the ranks above it one up
```

Arguments: plan id, the package it behaves like (Business Pro, Business Premium or Business Max: a pooled plan), the name on the card, the catalog rank (0 to 10), price GBP per month, storage GB, attachment MB, ANEXOChat file GB, monthly pool GB, seats, the reason (10 to 400 characters), apply, shift.

What the ONE call does, in one transaction (all or nothing): widens every closed list that names the clone; the plan row (not for sale: active false); `package_fact` + `package_seat_cap`; `file_chart` then the `file_plan_limits` row (the phase61 guard order); the chat entitlements; the storage row; the catalog row (and the shift); the whole interop matrix; the chat plan list; the rank list `plan_rank227` rebuilt from the chart prices; one ledger line with SHA-256 and SHA-512; four read-backs that roll everything back if one fails (rows exist, the interop audit did not grow, the E229 report says match, the plan resolves to itself). The three fixed lists now READ `package_fact`, so they never forget a new plan, and a DDL guard refuses an old fixed body. The billing card shows every package its own name, price, users and storage (section 13 of E230 + `planNameFor` in `src/lib/plans.ts`).

What it REFUSES (as data on a dry run): a bad or reserved name, an existing plan, an unknown or per-mailbox clone, a taken rank without the shift, a rank against the price order, a price that another plan has, a number that breaks the ladder (a dearer package never gets less), a missing reason.

What stays CODE (the answer lists it by name in `still_names_clone`): the Rust and TypeScript plan lists (`plan-surface.ts` and the Rust gates; run `python3 docs/cursor-work/server/plan-sites-scan.py`), the public plans page. His 10 Dec word stands: no new plan table in Rust; every area migrated in P7 asks the database for a limit, never for a plan name.

Prove after: `plan-data-look.sh` section 9 (census empty, the billing card of each test account), then my own Chrome look.

Raise a limit of any package (also a new one): section A, `package_limit_set230`.

Rules that never bend: the SQL that exists is EDITED (his 12 Dec 02:43 word), never a new file on top; a changed file runs again through the SQL line, so every file is idempotent and is run twice on a scratch database built from the real files before it reaches him; billing and Polar payment code stay untouched (only the display reads the chart); Hub and awam code are never mixed.


## D. Support hours of a package: DATA, ONE CALL (E230 section 14, 12 Dec 2026 03:3x, his 03:14 word: the four code places need the world's solution)

Before: `enqueue_founder_reply` carried the plan names and their hours as a fixed list, so every new package got the Basic 72 hours. Now the hours live in `package_support_hours230` (walled table, forced row level security, three ENABLE ALWAYS walls, every change one line on the governance chain with SHA-256 AND SHA-512). The function reads the table and names no plan. A contract plan is a plan of `workspace_plans` with `active = false` (the E201 rule). The add door copies the hours of the plan the new one behaves like.

```sql
-- look first (writes nothing; says if the reply queue list of hours would widen)
select public.package_support_set230('business_max', 8, 'his word <date>: Max answers in 8 hours', false);
-- then the same call with true
select public.package_support_set230('business_max', 8, 'his word <date>: Max answers in 8 hours', true);
```

Refusals (as data): unknown plan, hours outside 1 to 168, a reason under 10 characters, a dearer package slower than a cheaper one (`slower_than_cheaper:<plan>`), a cheaper package faster than a dearer one (`faster_than_dearer:<plan>`). The reply queue keeps a CLOSED list of hours (phase63: 12, 24, 48, 72); a number outside it would make the queue refuse the row and the customer would get no reply clock, so the door only WIDENS that list first (one ledger line).

## E. The capability law for the Rust and TypeScript code (the last two code places)

The world's way (Stigg, Lago, Salable, Stripe's active entitlement summary): code asks "what may this customer do, how much", never "which plan is this". The database now answers that in ONE call: `package_entitlements230(plan)` returns every number, feature and support hour of a package from data. In P7, area by area (his 10 Dec word: no new plan table in Rust), each migrated area asks this answer (or the area's own SQL door that reads it) instead of carrying a list of plan names; the PLAN SITES gate already refuses a new file that names Business Pro and forgets Premium and Max. The public plans page (`WORKSPACE_PLANS` in `src/lib/plans.ts`) is a marketing page that he words himself; it is not a gate and stays as it is unless he says.
