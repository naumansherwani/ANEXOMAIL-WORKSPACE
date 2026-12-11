# AWAM BUSINESS MAX TABLE (his 11 Dec 2026 18:56 PKT order: "write these things in a Max table in the repo; we follow the table; whenever something is added or removed we compare, and decide with the code and the table in front of us")
> **A TEST ACCOUNT IS A REAL USER (his 11 Dec 2026 word, standing):** the only difference is that it logs in without paying; no fake, mock or seeded data, ever; an empty workspace with a live wire is the real thing. Full rule and the list of differences: docs/claude/AWAM-TEST-ACCOUNT-IS-A-REAL-USER-11DEC.md


SIDE: AWAM main line. This is THE table for what makes Business Max itself. It sits beside the technology-by-package table (docs/claude/AWAM-PACKAGE-TECH-MATRIX-11DEC.md) and the package chart (docs/claude/AWAM-PACKAGES-PROPOSAL-07NOV.md); where the three differ, his word and the dated decision log at the bottom of this file win.

## HOW IT IS USED (the rule)
1. Max keeps the Business Pro SCREENS (same rail). It becomes itself only through the five things in section A: its own numbers, its own plan name in every list, its own look, its own extra layers, its own words.
2. BEFORE any change to Max (adding or taking away): open this table, find the row, open the place named in "Where in the repo", compare the code with the row, and only then decide. A row changes only by his word, written in the decision log with the date and his exact words.
3. Every migration phase that closes appends to row A2's register (docs/claude/AWAM-PEOPLE-DOMAIN-PHASES-11DEC.md section 9) every plan list it met that does not know business_max.
4. The Max and Premium limit fixes themselves are the LAST phase (AW-LIMITS, P10, his 18:41 word): first the Lovable cleanup (Rust twin on the footer technology, gates on the endpoints, Bun to zero).
5. Nothing is invented in this table: a number he has not decided is written as NOT DECIDED.

## A. THE FIVE THINGS THAT MAKE MAX ITSELF

| # | Thing | The rule (source) | Where in the repo | State today | What to compare / open |
|---|---|---|---|---|---|
| A1 | Own NUMBERS | one row per package in the tables where numbers live | workspace_plans, package_seat_cap, package_fact, package_cap_ledger (docs/cursor-work/sql/E201 and E202); storage_plans (sql/phase48_storage_quota.sql) | price and seat cap rows GREEN (E201); NO storage_plans row for business_max or business_premium | rows A1.1 to A1.8 below |
| A2 | Own PLAN NAME in every plan list | every closed list and every gate must know business_max | E219 (six closed SQL lists), E220 (Premium lists), E221 (activation) GREEN; open lists in the register (section 9 of AWAM-PEOPLE-DOMAIN-PHASES-11DEC.md) | open: storage_plans, chat_access (E2), get_billing_subscription (E202), Rust area files, Org seats display, Domains mailbox display | the register; each migration phase appends |
| A3 | Own LOOK | colour tokens, tiles, running light, sapphire glow, real greeting art, Home icon, Appearance list | src/lib/max-skin-pure.ts, src/components/app/MaxSkin.tsx, src/lib/max-look-prefs.ts, src/lib/greeting-emoji-art.ts, src/lib/fx.ts | GREEN, seen live (his photo, my Chrome) | demo files AWAM-MAX-SIDEBAR-AND-SKIN-PRESERVE-10DEC.md; no change without his demo (UI law) |
| A4 | Own EXTRA LAYERS | Max gets every layer below plus L6 (WKD, Dual-Vault Merkle copies, Shadow Simulation, dedicated infrastructure) and L5 (dual-signed export receipts, Time Machine, Consent Timer) | docs/claude/AWAM-PACKAGE-TECH-MATRIX-11DEC.md | L5 and L6 NOT built; Time Machine is its own later phase AW-TIMEMACHINE | the matrix rows, one by one, when a phase starts |
| A5 | Own WORDS | the card says Unlimited users; the strict 125,000 appears in no screen and no sentence; plan card sentence is Max's own | src/components/app/AppShell.tsx (plan card), src/components/app/dashboard/Panels.tsx (storage strip) | GREEN | a test refuses 125000 on the pages (src/lib/max-dashboard-pure.test.ts) |

## A1. THE NUMBERS, ONE LINE EACH

| # | Number | Decided value | Source | State |
|---|---|---|---|---|
| A1.1 | Price | GBP 125,000 per company per month, flat, sold by contract (workspace_plans active = false) | his word 24 Nov 08:03 and 11 Dec 00:56 (FINAL) | GREEN in E201 |
| A1.2 | Users on the card | Unlimited users | his word 10 Dec 01:47 | GREEN; seen live on the dashboard |
| A1.3 | Users, strict cap in backend and SQL | 125,000 per company, near-cap alert 90 percent yellow and 95 percent high, never a block | E201 package_seat_cap and package_cap_ledger (hash chained) | GREEN in SQL; the Org overview shows Seats used 1/1 (seen live 11 Dec, cause not proven); org.members shows at most 2,000 rows (ORG-S1 review) |
| A1.4 | Mailboxes | Unlimited: the company creates the mailboxes for its users on its OWN domain (his G3 point 2 and G4 point 4, 8 Nov) | proposal only: same as Business Pro, bounded by A1.3 | ENFORCED (E229): unlimited, the company creates them for its users (his G3 and G4); storage_plans mailbox_limit NULL |
| A1.5 | Shared storage pool | 250 TB shared (his chart; G3: the limits he gave STAND; starred in package_fact = not a public promise until Hetzner confirms in writing) | docs/claude/AWAM-PACKAGES-PROPOSAL-07NOV.md | ENFORCED (E229) from package_fact: 250,000 GB shared; starred = not a public promise until Hetzner confirms in writing |
| A1.6 | Email attachment size | 250 MB (his chart, section 6 C; starred) | same | ENFORCED (E229) from package_fact: 250 MB in plan_catalog (interop gate); starred |
| A1.7 | ANEXOChat file size | 10 GB (his chart, section 6 C; starred) | same | ENFORCED (E229) from package_fact: 10 GB in file_plan_limits, file_chart and plan_catalog; starred |
| A1.8 | Monthly transfer pool | 500 TB per month included, a pool and never an automatic bill (his chart, section 6 C and the bandwidth rule; starred) | same | ENFORCED (E229) from package_fact: 500,000 GB monthly transfer pool in file_plan_limits; starred |

## B. RULES THAT HOLD FOR MAX AND NO OTHER PACKAGE

| # | Rule | Where | State |
|---|---|---|---|
| B1 | NO Bun fallback: a missing Rust twin answers "Not available yet", never runs on Bun | src/lib/max-mode.ts, src/lib/rpc.ts rpcOrRest | GREEN; the other packages keep the fallback until their areas are green |
| B2 | Sold by contract, never by trial: activate_paid_account, trial_subscribe and team_seat_calc refuse Max on purpose; E221 activates the two contract plans | E221 | GREEN |
| B3 | Test accounts are class test and never counted in money or census | E76, E222, E223 | GREEN |
| B4 | The promises in the footer and on the sign-in page are kept for the price paid (zero compromise): HTTP/3, TLS 1.3 AES-256-GCM only, X25519MLKEM768, kernel verifies answers (Ed25519 AND ML-DSA-65 AND HMAC), WebTransport, Merkle logs, MoQ | docs/claude/AWAM-PROMISES-SIGNIN-FOOTER-11DEC.md | transport and dashboard answers GREEN; Org answers: ORG-S1 in code, not installed; MoQ is P11 |
| B5 | AI is not part of the awam package (July 2027); Founder, Command Center and Admin never appear | his 10 Dec word | GREEN |

## C. DECISION LOG (newest first; a row above changes only with a line here)

- 12 Dec 2026 01:18 PKT: his words in capitals: EVERY PACKAGE'S LIMIT IS DEFINED IN THE AWAM BLUEPRINT, READ IT IN DETAIL, WRITE THE WORLD'S ADVANCED SQL. Read: AWAM-PACKAGES-PROPOSAL-07NOV.md (the chart, section 6 FINAL, G3 "the limits STAND", G4, G5), E201 package_fact. Done: E229 enforces the chart numbers of Premium and Max from package_fact in every table that carries a limit (rows A1.4 to A1.8 above are now ENFORCED; the starred numbers stay non-public). The differences of the OLD plans against the chart are reported, not changed (decision D, bug list O-30).

- 12 Dec 2026 01:1x PKT: his words in anger: GIVE MAX THE MAX LEVEL; I HAVE NOTED EVERYTHING FOR MAX, PREMIUM AND ALL PACKAGES, READ THE REPO IN DETAIL. Done: row A2 (own plan name in every list) moved forward by E227 (resolver, storage rows) and E228 (file_plan_limits, chat_phase_entitlements, support rule); the numbers copied from Business Pro are PLACEHOLDERS (rows A1.4 to A1.8 stay NOT DECIDED); the open lists are in the register of docs/claude/AWAM-PEOPLE-DOMAIN-PHASES-11DEC.md section 9.

- 11 Dec 2026 18:56 PKT: his word: write the Max things in a table in the repo, follow it, compare before adding or removing. Written: this file. Nothing in a row was changed by this entry.
- 11 Dec 2026 18:41 PKT: his word: the Max and Premium limit problems are small Max-individual things; first the Lovable cleanup, then they are fixed; written as AW-LIMITS (P10) with a register.
- 11 Dec 2026 00:56 PKT: Max price GBP 125,000 is FINAL.
- 10 Dec 2026 01:47 PKT: the page says Unlimited users, never the limit; 125,000 only in backend and SQL.
