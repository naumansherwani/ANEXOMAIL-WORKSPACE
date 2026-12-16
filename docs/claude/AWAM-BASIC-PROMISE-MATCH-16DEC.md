# Basic package: every word of the card matched with the code (16 Dec 2026, 05:2x PKT)

His word (16 Dec 2026, 05:08): HUMNE PEHLE BASIC KO PERFECT BANANA HAI, JO VAADA HAI USE KE EK EK WORD MATCH KERNA HAI.
Source of the words: `src/lib/plans.ts`, the Basic card (the landing page, the Plans page and the Billing page read the same list).
State words: **LIVE** = seen live by his paste or my Chrome; **IN CODE** = written and proven by SQL or tests, not yet seen live on Basic; **GAP** = the card promises more than the code does.
Gate id: BL-AWAM-BPS-27. Phase: BL-AWAM-BPS (under the original P9 AW-ONB and P10 lines, no new number).

| # | Card words (exact) | Where it lives in the code | State |
|---|---|---|---|
| 0 | GBP 40 a month, GBP 440 a year (one month free) | src/lib/plans.ts; SQL E201 package_fact basic 40; E237 billing reads his table | LIVE (Billing card) |
| 1 | "Up to 5 users — no per-user fees" | SQL E201 package_seat_cap basic 5; E238 seat guard counts the buyer's people (CHECK_E238 16 of 16 on his server) | LIVE (SQL) |
| 2 | "Every app below is included — no charges for any app, nothing extra to buy" | the Basic rail (src/lib/plan-surface.ts): Dashboard, Mail, People, Calendar, Domains, Search, Settings; no app on the card is sold separately | IN CODE |
| 3 | "Bring your own company domain (1 domain)" | Domains page (src/routes/app.domains.tsx), "0 of 1 domain · Basic"; the five DNS checks from the domain's own nameservers (server/rust/dnsauth_glue.rs) | LIVE for a company-kind account (basic.test, 16 Dec 05:0x). GAP closed in code by BPS-21..26 + SQL E244 for a NEW Basic buyer (he was stored personal and never saw the page); accounts ALREADY stored personal wait for his word after personal-kind-look.sh |
| 4 | "5 mailboxes, 15GB shared storage" | SQL E237 package truth: basic 5 mailboxes (mailboxes = users, his note), 15 GB pooled; CHECK_E237 21 of 21 on his server | LIVE (SQL + Domains page "5 mailboxes") |
| 5 | "250GB monthly transfer for the whole company" | src/lib/plans.ts PLAN_TRANSFER_POOL basic 250GB; SQL E201 package_fact pool_gb 250 | GAP: the transfer meter is not built (bug list O-59); nothing counts or limits it today, so no customer is refused |
| 6 | "Free aliases — no extra seat" | Domains page Addresses: kind alias never counts against the 5 mailboxes (E15 org_address_create; E237 mailbox rule counts kind mailbox only) | LIVE (Domains page "aliases are free") |
| 7 | "Email attachments up to 25MB, undo send (30s)" | SQL E237 storage_plans basic 25 MB, mail ceiling raised (Postfix 350000000, ClamAV 261M, his paste 13 Dec); undo send = a real server hold in mail_scheduled (src/lib/compose.ts queue / undo-send hold) | IN CODE (25 MB LIVE on the mail server) |
| 8 | "Calendar with Find-a-time and 1 public booking link" | Find-a-time on every package (src/lib/plan-surface.ts showProCalendar note, src/components/app/calendar/FindTime.tsx, server/rust/cal_glue.rs); booking links capped Basic 1 by the database trigger booking_pages_cap (E88, server/rust/book_glue.rs answers booking_link_limit_reached in plain words) | IN CODE |
| 9 | "Contacts and thread ownership" | People (contacts) on every package; a thread owner / assignee on mail threads (src/lib/mail.ts, src/lib/assignee-name.ts) | IN CODE |
| 10 | "Cmd+K workspace search" | src/components/app/CommandPalette.tsx mounted in AppShell for every package | IN CODE |
| 11 | "Passkey sign-in and 2 trusted devices" | passkeys (server/rust/passkey_glue.rs, GREEN 13 Dec); trusted devices: chat_phase_entitlements device_vault basic 2, enforced by SQL E42 (device_limit_reached), shown by server/rust/security_glue.rs device_limit | IN CODE (passkey LIVE) |
| 12 | "One-click data export" | server/rust/export_glue.rs account.export.ticket for every plan (SQL E44): one ZIP of mail, attachments, contacts, calendar, manifest | IN CODE |
| 13 | "Human support — 72h response" | SQL E228/E230 package_support_hours230 basic 72 (CHECK_E230 22 of 22 on his server) | LIVE (SQL) |

## What is left for Basic to be perfect (in his order)
1. Install BPS-21..26 + E244 (one SQL line, one WEB line), then his read-only look `personal-kind-look.sh`: how many real Basic or Pro accounts are ALREADY stored personal. If any, the way to move them (the existing Convert to business form, or a server step on his word) is decided with him; a screen change gets a demo first.
2. Line 5, the transfer meter (O-59): built in its own phase; until then the card line stays and nothing is refused.
3. The IN CODE lines (2, 7 undo, 8, 9, 10, 11 devices, 12) are seen live on basic.test one by one in my own Chrome tab (read only; a write is never made on his account without his word).

## The 18 Basic endpoints still on Bun, and which of them go to Rule 52
Read from docs/claude/ENDPOINT-PACKAGE-MAP.csv (BUN-ONLY rows that start at basic):

| Group | Count | Endpoints | Goes to Rule 52? |
|---|---|---|---|
| Two-step sign-in (auth.ts) | 5 | /api/auth/mfa, mfa/enroll, mfa/enroll/confirm, mfa/verify, mfa/disable | NO: retired, not converted (his 10 Nov law: no 2FA in awam). The 13 Dec read-only look showed 0 factors, 0 accounts enrolled; removal (and the login-step call in src/routes/auth.tsx) only on his word (S4) |
| Social sign-in callback (auth.ts) | 1 | /api/auth/oauth/callback | YES: a Rust twin in the signed sign-in doors (S4); no screen starts a social sign-in today |
| Billing sync (billing-sync.ts) | 5 | /api/auth/intent, /api/auth/change-plan, /api/auth/intent/:id, /api/billing/sync, /api/billing/guest-intent | NO TOUCH by his word (already Rust by his word): a read-only proof only, then the map rows corrected; the code is not changed |
| Polar (polar.ts) | 5 | /api/billing/checkout, checkout/:id, /api/public/polar/webhook, polar/replay, /api/billing/payment-health | NO: Polar is never touched (his word) |
| Old trial (trial.ts) | 2 | /api/address, /api/trial/sweep | NO: the trial is rebuilt from zero at the very end (his word); no screen calls /api/address today |

So: **1 of 18 goes to Rule 52 by code (the social callback)**, **5 are retired on his word (two-step)**, **12 stay by his word (billing-sync 5, Polar 5, trial 2)**. Basic reaches Bun zero only with his word on those three groups.

## Live look of 16 Dec 2026, 06:2x PKT (my own Chrome tab on basic.test, read only, closed after; his tab untouched)
After his three pastes (E244 CHECK 10 of 10, WEB with Rust 531658af421b, personal-kind look all zeros), every card line was looked at on the live site:

| # | Card words | Live state now |
|---|---|---|
| 0 | GBP 40 a month | LIVE: Billing card "Basic GBP 40.00 / month, 15 GB shared storage, 250GB monthly transfer, 1 / 5 users", card text equal to plans.ts word for word |
| 1 | Up to 5 users | LIVE: Billing "1 / 5 users" |
| 2 | Every app included | LIVE: rail Dashboard, Mail, People, Calendar, Analytics (Response debt opens on Basic), Domains; no app is sold separately |
| 3 | 1 company domain | LIVE (seen 05:0x and again today) |
| 4 | 5 mailboxes, 15GB | LIVE: dashboard "Storage 0 GB / 15 GB" |
| 5 | 250GB monthly transfer | GAP (O-59, meter not built; nothing refused) |
| 6 | Free aliases | LIVE |
| 7 | 25MB, undo send 30s | 25MB LIVE (SQL); undo send: the served bundle ComposeStudio-C_pjA6rD.js carries the 30 s server hold; not pressed (it would send a real mail) |
| 8 | Find-a-time and 1 booking link | LIVE: Meeting > "Find a time for everyone" opens its panel (no Pro Overlap shown, correct); "..." menu > Booking page says "0 of 1 booking link used" (nothing saved, closed) |
| 9 | Contacts and thread ownership | LIVE: People page opens; Mail has "Assigned to me" |
| 10 | Cmd+K | LIVE: Ctrl/Cmd+K opens the palette (Workspace, People, Calendar, Domains, Search, Account, Mail folders) |
| 11 | Passkey and 2 trusted devices | Passkey LIVE (Add a passkey, recovery codes); the device list shows "Chrome Windows, This device, Bound to this device" (DBSC first real binding seen live); the number 2 is enforced only for the ANEXOChat device vault (SQL E42) and no Basic screen shows "x of 2 trusted devices" (bug list O-68, a screen change = his demo first) |
| 12 | One-click data export | LIVE: Account > Your data > "Download my data" (one ZIP of mail, attachments, contacts, calendar); not pressed |
| 13 | 72h support | LIVE (SQL) |

Two-step: no Two-step card anywhere on the Account page (retired, his law). No page showed "Data unavailable" or "Not available yet"; no sideways scroll at 1536.
