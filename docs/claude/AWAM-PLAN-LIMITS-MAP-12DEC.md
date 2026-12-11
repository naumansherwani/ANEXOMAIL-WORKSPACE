# AWAM PLAN LIMITS MAP (12 Dec 2026 02:xx PKT) - every place a package number or plan name is decided

Written after his 01:35 word in anger. Generated facts come from `docs/cursor-work/server/plan-sites-scan.py` (102 code files name `business_pro`: 34 also name Premium or Max, 69 are allowed with a reason, 0 gaps).

## 1. The chart (his numbers, `package_fact` + `package_seat_cap`, E201)

| Package | Price GBP/month | Users | Storage | Email attachment | ANEXOChat file | Monthly pool | Own-domain mailboxes |
|---|---|---|---|---|---|---|---|
| Basic | 40 | 5 | 15 GB (locked) | 25 MB | - | 250 GB | no |
| Pro | 105 | 20 | 300 GB | 35 MB | - | 1 TB | no |
| Business | 360 | 60 | 1.5 TB | 45 MB | 0.5 GB | 3 TB | no |
| Business Pro | 2,850 | 570 | 10 TB | 60 MB (locked) | 1.5 GB | 28.5 TB | no |
| Business Premium | 21,000 | 7,000 | 70 TB* | 100 MB | 4 GB | 350 TB* | yes |
| Business Max | 125,000 | card: unlimited, strict 125,000 | 250 TB* | 250 MB* | 10 GB* | 500 TB* | yes |

`*` = enforced inside, not a public promise until Hetzner confirms in writing (his G3). Old plans differ from the chart in places (his decision D keeps the locked repo values): bug list O-30.

## 2. Where each number is ENFORCED (SQL), in the order a change must follow

UPDATE 12 Dec 2026 02:5x: the order below is now inside ONE door for each job: `package_limit_set230` raises a limit, `package_plan_add230` adds a package (E230, edited, no new file). The three fixed lists (`package_file_chart_rows230`, `storage_plans_guard227`, `plan_data_guard228`) read `package_fact`; `plan_rank227` is generated from the chart prices; `get_billing_subscription` shows every package its own numbers. Census: `package_plan_rows_missing230`, `package_closed_lists_missing230`, `package_plan_drift230` (CHECK_E230 rows 12 to 14 demand them empty).

| Order | Place | File | Holds |
|---|---|---|---|
| 1 | `package_fact`, `package_seat_cap` | E201 | the chart |
| 2 | `file_chart()` | phase61, E201, E229 | ANEXOChat file size, user cap |
| 3 | `file_plan_limits` (guard trigger `file_plan_limits_chart`, 3 generated columns) | phase13_15, phase61, E228, E229 | file size, user cap, pool |
| 4 | `storage_plans` | phase48, E227, E229 | pooled storage or per-mailbox storage |
| 5 | `plan_catalog`, `plan_interop` | E100, E229 | interop gate numbers |
| 6 | `chat_phase_entitlements`, `chat_plans226` | anexochat phases, E226, E228 | which ANEXOChat feature a plan has |
| 7 | `resolve_plan` (the ONE plan source of the Rust gates) | E227 | the plan name an account is read as |
| 8 | `enqueue_founder_reply` | E228 | support hours |

Refusing Max on purpose (sold by contract): `activate_paid_account`, `trial_subscribe`, `team_seat_calc`; `activate_contract_account` (E221) is their twin for Premium and Max.

## 3. Code files that name Premium or Max (34)

- `admin-desk/server/src/customers.rs`
- `anexochat/sql/phase13_15_file_engine.sql`
- `anexochat/sql/phase61_file_limits_quota.sql`
- `docs/cursor-work/sql/E187_founder_mail_live_change_log.sql`
- `docs/cursor-work/sql/E193_company_emoji_pack.sql`
- `docs/cursor-work/sql/E201_awam_package_caps_final.sql`
- `docs/cursor-work/sql/E219_plan_checks_business_max.sql`
- `docs/cursor-work/sql/E220_plan_checks_business_premium.sql`
- `docs/cursor-work/sql/E221_contract_plan_activation.sql`
- `docs/cursor-work/sql/E226_chat_access_max_premium.sql`
- `docs/cursor-work/sql/E227_resolve_plan_max_premium.sql`
- `docs/cursor-work/sql/E228_plan_data_max_premium.sql`
- `docs/cursor-work/sql/E229_package_limits_from_chart.sql`
- `docs/cursor-work/sql/E230_package_limit_door.sql`
- `founder-web/src/desk/desk_customers_pure.ts`
- `founder-web/src/desk/desk_packages_pure.ts`
- `server/founder/src/stream_tier.rs`
- `server/lib/plan.ts`
- `server/routes/crm.ts`
- `server/rust/analytics_core.rs`
- `server/rust/cal_core.rs`
- `server/rust/crmx_core.rs`
- `server/rust/e187_tier_rows.sql`
- `server/rust/emoji_core.rs`
- `server/rust/workx_core.rs`
- `src/components/app/AppShell.tsx`
- `src/components/app/FeatureGate.tsx`
- `src/components/app/PlanSurfaceGate.tsx`
- `src/components/app/dashboard/Greeting.tsx`
- `src/lib/billing-platform.ts`
- `src/lib/fx.ts`
- `src/lib/plan-surface.ts`
- `src/routes/app.crm.index.tsx`
- `src/routes/app.integrations.tsx`

## 4. Code files that name `business_pro` but not Premium or Max, with the reason (allowlist)

**ANEXOChat P11** (20): `anexochat/sql/anexochat_phase07_cinema_video.sql`, `anexochat/sql/anexochat_phase10a_call_engine.sql`, `anexochat/sql/phase19_22_device_safety_work.sql`, `anexochat/sql/phase23_promise_engine.sql`, `anexochat/sql/phase24_decision_ledger.sql`, `anexochat/sql/phase25_27_timeline_health_provenance.sql` and 14 more
**Bun twin** (1): `server/lib/analytics-gate.ts`
**Hub side** (1): `admin-desk/server/src/packages.rs`
**applied history** (35): `docs/cursor-work/sql/E100_plan_interop_matrix.sql`, `docs/cursor-work/sql/E13_personal_polar_products.sql`, `docs/cursor-work/sql/E15_business_domains.sql`, `docs/cursor-work/sql/E17_trial_provision_workspace.sql`, `docs/cursor-work/sql/E202_awam_price_migration_final.sql`, `docs/cursor-work/sql/E20_personal_plan_pending.sql` and 29 more
**billing parked** (5): `server/config/billing-products.ts`, `server/routes/revenue.ts`, `src/lib/revenue.ts`, `src/lib/trial.ts`, `src/routes/app.billing.tsx`
**comment** (2): `server/routes/auth.ts`, `src/routes/app.safety.tsx`
**public plans page** (2): `src/lib/plans.ts`, `src/routes/plans.tsx`
**test only** (3): `server/rust/mail_inline_core.rs`, `server/rust/mailx_core.rs`, `server/rust/people_core.rs`

The full rule list with each reason: `docs/claude/PLAN-SITES-ALLOWLIST.json`.

## 5. Known open differences (his word needed, nothing guessed)
- O-30: Business ANEXOChat file 2 GB vs chart 0.5 GB and storage 750 GB vs 1,500 GB; Business Pro ANEXOChat file 5 GB vs 1.5 GB and storage 1 TiB vs 10 TB; Pro storage 50 GB vs 300 GB; E100 ladder (Business Pro 5 GB, Enterprise 7 GB) is above the chart's Premium 4 GB.
- O-01: the Billing page names Basic for Max and Premium (billing and Polar parked by his word); the billing rank list `src/routes/app.billing.tsx` lacks Max, so a Max customer is offered Upgrade for every plan.
- `src/lib/plan-surface.ts` knows Max but not Premium (the Premium skin is a later step).
- The how-to: `docs/claude/AWAM-HOW-TO-ADD-OR-RAISE-A-PLAN-12DEC.md`.
