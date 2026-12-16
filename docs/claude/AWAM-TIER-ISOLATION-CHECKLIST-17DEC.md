
# Strict tier isolation: checklist given to the gates (17 Dec 2026)

SIDE: AWAM. Phase: BL-AWAM-BPS (Basic first) under P10. His words 17 Dec 2026 00:38 and 00:46 PKT: "YEH EK EK LINE REPO MAN LIKHO GATES KO DO EK BHI MISS HUWA MERA SAB TABHA HO JAYE GA ... TARTEEB QADAM NAHI HAI ... NAAM SAHI RAKHO ... YEH AJJ KA TARGET YEHI HAI KE F SERIES AUR T SERIES GREEN KERNA HAI. SHURU KERO."

STANDING RULE: never a free try, never a nudge, dot, badge, locked button, preview or "upgrade" line of another package on a working screen of any package. Every package sees only its own features. The shop (Billing page, public landing and Plans pages) is the only place where packages are shown.

Names are the series names, never "step": the T series (what is taken off the screens) and the F series (his rules).

## T series (each line found in CODE by the gate, id BL-AWAM-TI-n)

| Name | Line | File | Gate id | State |
|---|---|---|---|---|
| T1 | A package without Avail. and Load sees no button at all (toolbar and classic layout) | src/routes/app.calendar.tsx, src/components/app/calendar/CalendarClassic.tsx | TI-2, TI-3, BPS-43 | in code |
| T2 | A package without files and aim sees nothing on a meeting | src/components/app/calendar/EventDetail.tsx | TI-4, BPS-45, BPS-46 | in code |
| T3 | No locked Snooze or Shared inbox chip in mail | src/components/app/mail/ThreadHeaderActions.tsx | TI-5 | in code |
| T4 | No Email analytics ghost box and no "Upgrade to Pro" on the dashboard | src/components/app/dashboard/Panels.tsx | TI-6 | in code |
| T5 | No promises ghost box and no "Upgrade to Pro" on Work | src/routes/app.work.tsx | TI-7 | in code |
| T6 | Decision ledger, impact map, promise recovery, file context and the connections map show nothing (no line naming another package) where the package does not have them; the connections button only on Business Pro and above | DecisionLedger.tsx, PromiseRecovery.tsx, FileContextCard.tsx | TI-8, TI-9, TI-10 | in code |
| T7 | CRM: the own count stays, no "Upgrade for more", a refused page says "This page is not part of your plan" with no plans link | src/routes/app.crm.setup.tsx | TI-11 | in code |
| T8 | A typed address of a page outside the package: one line "This page is not part of your plan" and "Back to dashboard"; no lock picture, no plan card, no package link | src/components/app/PlanSurfaceGate.tsx | TI-12 | in code |
| T9 | ANEXOChat refused, company emoji refused and the sidebar plan card: no line naming another package, the plan card always says Billing (never Upgrade) | app.chat.tsx, app.org.emoji.tsx, AppShell.tsx | TI-13, TI-14, TI-15 | in code |

## F series (his words of 00:38)

| Name | Line | Where in code | Gate id | State |
|---|---|---|---|---|
| F1 | Strict Tier Boundary: each package sees ONLY its own allowed features; no button, dot, preview or locked element of another package | the T series above, the test src/lib/tier-isolation.test.ts | TI-1, TI-25 | in code |
| F2 | REMOVED for good: no monthly free try, no CORE FREEZE change for it | nothing | none | removed |
| F3 | Return to exact context: the working page is remembered (only an internal /app page, never Billing, never another website) and the checkout returns to it; the old /checkout/done check let "/\host" through, now only an internal path is followed | src/lib/return-context.ts, AppShell.tsx, PlanCheckoutButton.tsx, checkout.done.tsx | TI-16..19 | in code |
| F4 | REMOVED for good: no dot, badge or nudge | nothing | none | removed |
| F5 | Honest and non-intrusive UI: no countdown, no fake urgency, no forced pop-up; the close button of every dialog is a clear 44 px target (the same as the sheet) | src/components/ui/dialog.tsx; look result below | TI-20 | in code |
| F6 | Verified price only: the person's own plan and price come from billing.subscription signed with Ed25519 AND ML-DSA-65, HMAC and the SHA-256 + SHA-512 seal, checked by the Rust WASM kernel; a failed check = Data unavailable, no price | server/rust/ansign_core.rs, ansign_glue.rs (key page "price":1), src/lib/answer-verify.ts, src/lib/rpc.ts | TI-21..24 | in code |

F5 look (17 Dec 2026, read in code): no countdown or fake urgency on an awam working screen. Found and left on purpose: "It expires in 15 minutes and works once." on the reset link (a true security fact), the Domains re-check timer (a real re-check, not a sale), the old trial strip (the trial is rebuilt from zero at the end, his word). No dialog blocks Esc or an outside click.

F6 honest limit: the other plan cards on the Billing page still read their prices from src/lib/plans.ts; a signed price list for them needs a new Rust door (his word). The checkout and plan-change doors (billing-sync) and Polar code are NOT touched; only the exact door billing.subscription is signed, never the billing. prefix.

Not touched: AI side text ("Jimmy is available on Business plans", AI code stays by his word); the old files ProLock.tsx, FeatureGate.tsx, LockedAnalyticsGhost, LockedProWorkPreview and UpgradePlanCard stay on disk unmounted (codes intact). The server refusals stay (Avail., Files, Aim, Load refused for Basic in cal_core.rs; rooms refused for Basic and Pro in rooms_core.rs).

Today's target (his word): the T series and the F series GREEN = his WEB line, then my live Chrome look on a Basic account (no Avail., Load, files, aim, chips, ghost boxes or upgrade lines), then GREEN with the date.

## T3b (found in my live Chrome look on basic.test, 17 Dec 2026 01:1x PKT, autofixed)
| Line | What | Gate id |
|---|---|---|
| T3b-1 | Basic Mail folder list had "Snoozed" although snooze is a Pro tool (server mail.snooze is Pro+): now hidden for Basic (ia.ts mailFoldersFor) | BL-AWAM-TI-28 |
| T3b-2 | typed /app/mail/snoozed on Basic = "This page is not part of your plan" (plan-surface.ts surfaceDenial) | BL-AWAM-TI-29 |
| T3b-3 | desktop mail rail and Cmd+K use the plan list | BL-AWAM-TI-30, 32 |
| T3b-4 | phone and tablet Mail folder chips (CORE FREEZE file app.mail.$folder.tsx, his 17 Dec 01:58 word "FIX IT NOW") use the plan list: no Snoozed on Basic | BL-AWAM-TI-31 |
| T3b-4 | phone and tablet folder chips (app.mail.$folder.tsx) still list Snoozed: the file is CORE FREEZE, waits for his own unfreeze line | (none yet) |

## Upgrade line on the not-in-plan page (his 17 Dec 2026 01:18 PKT word)
His words: "This page is not part of your plan / Back to dashboard YAHAN PE ADD KERO OR PLEASE UPGRADE YOUR PLAN AUR WAHAN PE BILLING KA BANA HO ICON USE PE CLICK KER KE WOH USER BILLING PAGE PE REDIRECT HOGA."
| Line | What | Gate id |
|---|---|---|
| U-1 | shared words "or please upgrade your plan" and a Billing button with the card icon, to /app/billing (PlanBillingButton.tsx); names no package, no price | BL-AWAM-TI-33, 34 |
| U-2 | typed address page (PlanSurfaceGate.tsx): line, Billing button, Back to dashboard | BL-AWAM-TI-35 |
| U-3 | ANEXOChat refused, Company emoji refused, CRM setup refused: same line and button | BL-AWAM-TI-36, 37, 38 |

## C series: calendar counts by package (his 17 Dec 2026 01:33 words, table APPROVED)

His words: "100 (aaj unlimited, IS KO CHNAGE KERO 50)"; "BUSINESS AUR BUSINESS PRO KO UNLIMITED NAHI MILE GA UNLIMITED SIRF BUSINESS PREMIUM AUR BUSINESS MAX MAIN HOGA. TUMHARA GRAPH MUJHE LIKE KIYA HAI TABLE APPROVED HAI CODES LIKHO. REAL CODES LIKHO."

| Line | What | Business | Business Pro | Premium | Max | State | Gate ids |
|---|---|---|---|---|---|---|---|
| C1 | Public booking links | 20 | 50 (was no cap) | unlimited | unlimited | IN CODE (docs/cursor-work/sql/E248_calendar_counts_by_package.sql + CHECK_E248.sql + card) | TI-39, 43, 47 |
| C2 | Meeting rooms | 10 | 50 (was 200) | unlimited | unlimited | IN CODE (SQL E248 + engine + screen + card) | TI-40, 41, 42, 44, 45, 46 |
| C3 | Find a time / Overlap | 60 people | 570 people | whole company | whole company | already true by the user caps (E201 / E238), no code | - |
| C4 | Signed record of every meeting change (Ed25519 + ML-DSA-65 receipt) | no | no | yes | yes | NEW, planned: screen demo first (UI law) | planned |
| C5 | Company-wide meeting cost report | no | no | yes | yes | NEW, planned: screen demo first (UI law) | planned |

Rules kept: Business and Business Pro never see C4 or C5, never a lock and never a word of them on a working screen (strict tier isolation); they are named only on the Billing page and the public plan cards. Rooms or links a company already holds above its number are only counted (calendar_room_over248, booking_link_over246), never removed.
