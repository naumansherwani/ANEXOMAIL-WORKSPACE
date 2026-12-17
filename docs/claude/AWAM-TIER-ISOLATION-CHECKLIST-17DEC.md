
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
| C4 | Signed record of every meeting change (Ed25519 + ML-DSA-65 receipt) | no | no | yes | yes | IN CODE 17 Dec 2026 (demo approved: Carbon and Copper) | TI-58..75 |
| C5 | Company-wide meeting cost report | no | no | yes | yes | IN CODE 17 Dec 2026 | TI-76..81 |

Rules kept: Business and Business Pro never see C4 or C5, never a lock and never a word of them on a working screen (strict tier isolation); they are named only on the Billing page and the public plan cards. Rooms or links a company already holds above its number are only counted (calendar_room_over248, booking_link_over246), never removed.

## C4, C5, the Premium look and the card Calendar sections (his 17 Dec 2026 02:34 PKT word)

His words: "Carbon & Copper ... YEH WALA APPROVED HAAN HAI MERI YEH CODES LIKHO, BAKI KE PACKAGE PLAN KE COLORS KO NO TOUCH KERO. ... HER PACKAGE PLAN LANDING PAGE AUR BILLING PAGE PE CALENDER KE HER PACKAGE KE HISAB FATURES LIKHO ... SHURU KERO REAL CODES RULE 52 APPLY KERO GATES KO CHECK LIST DO EK BHI NAHI CHODO. BUSINES PREMIUM TEST ACCOUNT DEKHO BASIC WALAY FEARURES SHOW KERTA HAI KYA YEH REAL USER KO BHI SHOW HOGA. FIX KERO."

| Line | What | Gate id |
|---|---|---|
| PREM-1 | Business Premium is its own plan; before, every Premium account (test and real) fell to Basic | BL-AWAM-TI-48 |
| PREM-1b | the plan card names Business Premium | BL-AWAM-TI-49 |
| PREM-1c | Premium is at the top of the ladder with the whole Business Pro set | BL-AWAM-TI-50 |
| PREM-2 | Carbon and Copper token block, scoped to the Premium attribute only | BL-AWAM-TI-51 |
| PREM-2b | the approved copper of the chooser | BL-AWAM-TI-52 |
| PREM-2c | Premium serif headings | BL-AWAM-TI-53 |
| PREM-3 | AppShell mounts the Premium look only for Premium | BL-AWAM-TI-54 |
| PREM-3b | Premium rail gets the coloured tiles | BL-AWAM-TI-55 |
| PREM-4 | Premium ambient edge in copper; Basic, Pro, Business, Business Pro and Max orbs untouched | BL-AWAM-TI-56 |
| PREM-5 | the Premium hallmark seal beside the Premium screens | BL-AWAM-TI-57 |
| C4-1 | the meeting record: one chain per company | BL-AWAM-TI-58 |
| C4-2 | every line checked by the database when written (order, link, SHA-256 AND SHA-512) | BL-AWAM-TI-59 |
| C4-3 | every change of a meeting becomes a line (watcher ENABLE ALWAYS, never blocks the calendar) | BL-AWAM-TI-60 |
| C4-4 | guest changes become lines | BL-AWAM-TI-61 |
| C4-5 | only Premium and Max companies get lines | BL-AWAM-TI-62 |
| C4-6 | RFC 9162 inclusion proof and its verifier | BL-AWAM-TI-63 |
| C4-7 | RFC 9162 consistency proof and its verifier | BL-AWAM-TI-64 |
| C4-8 | signed heads: append-only, heads only grow, root and SHA-512 recomputed, both signatures in shape | BL-AWAM-TI-65 |
| C4-9 | a change that could not be recorded is a gap line, never a silent hole | BL-AWAM-TI-66 |
| C4-10 | CHECK row: the live chains verify | BL-AWAM-TI-67 |
| C4-11 | server plan gate: only Premium and Max | BL-AWAM-TI-68 |
| C4-12 | the head is signed by the engine with Ed25519 AND ML-DSA-65 and stored once per size | BL-AWAM-TI-69 |
| C4-13 | the browser kernel checks BOTH signatures of the head | BL-AWAM-TI-70 |
| C4-14 | the browser recomputes SHA-256 AND SHA-512 of the line | BL-AWAM-TI-71 |
| C4-15 | the browser checks the RFC 9162 inclusion proof | BL-AWAM-TI-72 |
| C4-16 | all four ticks or none | BL-AWAM-TI-73 |
| C4-17 | the Meeting record shows on a meeting only for Premium and Max | BL-AWAM-TI-74 |
| C4-18 | cross vector: the server signs, the real browser kernel verifies | BL-AWAM-TI-75 |
| C5-1 | company cost rows: owner or admin, own company only, 366 days, 5000 meetings, no address | BL-AWAM-TI-76 |
| C5-2 | person-hours, cost, repeating meetings, departments; no rate = no price, never made up | BL-AWAM-TI-77 |
| C5-3 | repeating meetings counted every time they happen, with the calendar's own rule reader | BL-AWAM-TI-78 |
| C5-4 | Export CSV with the formula guard | BL-AWAM-TI-79 |
| C5-5 | the Meeting cost page | BL-AWAM-TI-80 |
| C5-6 | the Meeting cost tab only on Premium and Max | BL-AWAM-TI-81 |
| TI-A1 | LOOPHOLE CLOSED: Basic saw every Analytics tab; now each package sees only its own | BL-AWAM-TI-82 |
| CAL-1 | Pro card Calendar section | BL-AWAM-TI-83 |
| CAL-2 | Premium and Max card Calendar section names the record and the cost report | BL-AWAM-TI-84 |
| CAL-3 | every card carries its own Calendar section (landing and Billing read the same cards) | BL-AWAM-TI-85 |
| CAL-4 | LOOPHOLE CLOSED: the Billing card showed the heading as a tick line "# Calendar" | BL-AWAM-TI-86 |
| INST-1 | the engine installer knows calrec | BL-AWAM-TI-87 |


## Premium clock, sidebar light, sidebar scroll bar, status tint (his 17 Dec 2026 04:07 word: YEH CODES LIKHO JALDI SE YEH APROVED HAI, demo v5; the scroll bar only on the sidebar side; 04:10 word: the small amber status text a slightly brighter tint)

| Line | Feature | Gate id |
|---|---|---|
| PM-CLK-1 | Premium clock only for Business Premium | BL-AWAM-TI-88 |
| PM-CLK-2 | the Premium clock sits where New email was | BL-AWAM-TI-89 |
| PM-CLK-3 | the Premium clock: copper side bar, serif numerals, copper AM or PM, pulsing copper dot | BL-AWAM-TI-90 |
| PM-RAIL-1 | sidebar edge light, founder pattern, Premium colours, 4 s | BL-AWAM-TI-91 |
| PM-RAIL-2 | the sidebar is marked for the light and its scroll area for the scroll bar | BL-AWAM-TI-92 |
| PM-RAIL-3 | Sidebar light switch in Settings > Appearance, only on Business Premium | BL-AWAM-TI-93 |
| PM-RAIL-4 | the switch is painted while the Premium look is on and cleared after | BL-AWAM-TI-94 |
| PM-SCR-1 | carbon black and light golden sand scroll bar on the sidebar only | BL-AWAM-TI-95 |
| PM-AMB-1 | brighter amber for the small status text on the dark bar (Premium only) | BL-AWAM-TI-96 |

- PM-RAIL-5 (17 Dec 04:2x, his 04:19 word): dark-room comfort, the sidebar edge light softer (opacity .62, glow 8px at about a third strength, dot ring smaller and fainter); colours, speed, path and switches unchanged. Gate id BL-AWAM-TI-97. Written + tested, NOT installed.

- PM-LOOK-1 (his 17 Dec 04:28 word, CEO look of every sidebar section on the Premium test account): the plan label on the dashboard and the This device line on Account wore the cyan accent of the default look; on Premium --cyan-accent = light copper #F2C2A0 (also the focus outline). Gate BL-AWAM-TI-98.
- PM-LOOK-2 (same look): Org overview Seats used showed the raw plan id business_premium and Work execution chain showed "business_premium · 5000 open objects"; planDisplayName in plan-surface.ts gives the package name (every package), an unknown id shows nothing. Gates BL-AWAM-TI-99..101.
- A11Y-1 (his 17 Dec 04:38 word): the solid red button and badge use --destructive-fill oklch(0.55 0.19 25), about 5:1 with the white text (was 3.9:1), every package. Gate BL-AWAM-TI-102.

## O-71 trusted devices (his 17 Dec 2026 04:57 word: "THEEK HAI HAAN HAI ... ABHI BANE GA"), WRITTEN AND TESTED, NOT INSTALLED
- TD-1 Sign-in is never refused for trust; the limit is on trust. Oldest live devices up to the plan number are trusted (server/rust/sessx_core.rs trusted_ids). Gate BL-AWAM-TI-103.
- TD-2 Numbers equal the plan cards: Basic 2, Pro 4, Business 10, Business Pro 50; Premium and Max no limit (sessx_core.rs trusted_device_limit). Gate BL-AWAM-TI-104.
- TD-3 An untrusted device stays signed in for at most 12 hours: auth.refresh ends an old untrusted session for real (loginx_glue.rs). Gate BL-AWAM-TI-105.
- TD-4 An untrusted device gets no ANEXOChat device vault entry (device_glue.rs device_not_trusted). Gate BL-AWAM-TI-106.
- TD-5 session.list marks every device trusted true or false (sessx_glue.rs mark_trust). Gate BL-AWAM-TI-107.
- TD-6 Account page: "Not trusted" mark and "2 of 2 trusted devices. Remove one to trust this device." (account-sessions-pure.ts, trusted-devices-pure.ts). Gate BL-AWAM-TI-108.
- TD-7 Installer: device needs sessx (rust-engine-install.sh). Gate BL-AWAM-TI-109.

## O-72 old Pro accounts with 3 booking links = GREEN by his word (17 Dec 2026 04:57: "YEH GREEN MARK KERO TUMHARI BAAT MAAN LI HAI")
- The old links stay (grandfather), no new link above 2 (E246 wall already does it, GREEN 16 Dec). No code.

## Billing-sync plan lines BILL-1..BILL-9 (his 17 Dec 04:57 word: every line to the gates), PLAN ONLY, gate ids BL-AWAM-BILL-1..9 look into docs/claude/AWAM-BILLING-SYNC-RUST-PLAN-17DEC.md.

## O-71 code review (his 17 Dec 05:09 word: "CODES REVIEW KERO LOPPHOLE MILE SEEDHA AUTOFIX KERO"), three loopholes found in my own code and closed
- TD-8 An untrusted device could sign out the trusted devices and so make itself trusted: now refused (sessx_glue.rs pair_trust, sessx_core.rs may_end). Gate BL-AWAM-TI-110.
- TD-9 An untrusted device could change the password, which signs every other device out (same take-over): now refused; the owner uses a trusted device or Forgot password (acctx_glue.rs). Gate BL-AWAM-TI-111.
- TD-10 A forgotten old sign-in (never expires) held a trusted place for ever and could keep the owner's new device untrusted: a device not seen for 30 days holds no place (sessx_core.rs is_stale). Gate BL-AWAM-TI-112.
- 17 Dec 2026 05:4x PKT: TD-1..TD-10 GREEN live (his WEB paste + my live Chrome on basic.test).
