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

## C. Add a NEW package (a seventh plan, or the two top packages again) - the checklist, in order

1. `workspace_plans` row (pattern: E201 section 1).
2. `package_fact` and `package_seat_cap` rows (E201 pattern, with the migration flag).
3. The plan name in the closed lists: `E219`/`E220` (the six constraints), `plan_norm227`, `plan_rank227` (E227), `resolve_plan_pure227`.
4. Plan data rows: `file_plan_limits` (copy skipping generated columns, file size and users from `file_chart`), `chat_phase_entitlements` (E228 pattern), `storage_plans`, `plan_catalog` + `plan_interop` matrix (E229 pattern), `file_chart` row (E229 pattern).
5. `enqueue_founder_reply` support hours (E228 pattern), `chat_plans226` row (E226 pattern).
6. Rust and TypeScript lists: run `python3 docs/cursor-work/server/plan-sites-scan.py`; every file that names `business_pro` must name the new plan or be in `docs/claude/PLAN-SITES-ALLOWLIST.json` with a reason. The gate (`PLAN SITES`) refuses the commit otherwise. `server/rust/cal_core.rs` is frozen (`docs/claude/CORE-UNFREEZE-OK.txt`, his own words, backup first).
7. Prove: `package_limit_report229()` (chart next to enforced), `package_limit_drift229()` empty, `package_rows_missing230()` empty, `plan_data_census228()` empty, `plan_interop_audit` empty.
8. Live: `docs/cursor-work/server/plan-data-look.sh` (read only) on his server, then my own Chrome look at Work, Safety, CRM and Domains.

Rules that never bend: an E-file that already ran is never edited after it ran on his server (a new E-number extends it); billing and Polar stay parked (his word); Hub and awam code are never mixed.
