# PLATINUM CODES, PRESERVED: the package door (his 12 Dec 2026 03:14 PKT word: IN KO PLATINUM CODES MAIN DALO, PERSERVE KERO)

These codes are PLATINUM: written, tested twice on scratch databases built from the real repo files, installed on his server (E227, E228, E230 CHECKs all OK by his 03:14 paste), seen live in my own Chrome tab. They are NEVER rewritten. A later change EDITS the same file (his 02:43 word: no SQL on SQL), keeps every function name and signature below, and proves parity again.

## The files (sha256 at the time of preserving; the commit history holds every older version)

| file | what it holds |
|---|---|
| docs/cursor-work/sql/E230_package_limit_door.sql | the ONE package door: raise a limit, add a package, support hours, entitlement summary, billing card, guards, selftests |
| docs/cursor-work/sql/E227_resolve_plan_max_premium.sql | resolve_plan knows every package; the storage guard reads package_fact |
| docs/cursor-work/sql/E228_plan_data_max_premium.sql | plan data rows of the sold plans; the plan data guard reads package_fact |
| docs/cursor-work/sql/CHECK_E230.sql | 22 rows that must be true on the live data |
| docs/claude/AWAM-HOW-TO-ADD-OR-RAISE-A-PLAN-12DEC.md | how to use it, sections A to E |

## The calls (the only doors; all are service role only, all default to a DRY RUN)

| call | what it does |
|---|---|
| `package_limit_set230(plan, key, value, reason, apply)` | raise or lower storage_gb, attach_mb, chat_file_gb, pool_gb or seats of any package (ladder kept) |
| `package_plan_add230(plan, clone, label, rank, price, storage, attach, chat_file, pool, seats, reason, apply, shift)` | add a NEW package in one transaction (15 places, rank list from prices, interop matrix, chat list, support hours, one ledger line) |
| `package_support_set230(plan, hours, reason, apply)` | change the support reply hours of a package (ladder kept, reply queue list only widened) |
| `package_entitlements230(plan)` | read every number, feature and support hour of a package in one answer (what code should ask) |
| `package_plan_check230(...)`, `package_plan_rows_missing230()`, `package_plan_drift230()`, `package_support_ladder230()`, `package_support_unqueueable230()`, `package_code_sites230(clone, new)` | the checks and censuses (read only) |

## What makes them platinum (the floor every later edit keeps)

- data, never a list of plan names in code (three old fixed lists and the support list now read package_fact or package_support_hours230);
- forced row level security, ENABLE ALWAYS walls, no right for anon or authenticated;
- every change one line on the governance chain with SHA-256 AND SHA-512;
- a DDL guard refuses a fixed list coming back (event trigger package_plan_guard230);
- parity proved against the old behaviour (four old plans answer exactly as before, six packages keep their old support hours);
- reverse tests: the old body put back with the guard off turns a CHECK row false, running the file again repairs it.
