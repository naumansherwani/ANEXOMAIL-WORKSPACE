
# Strict tier isolation, zero previews: the plan (17 Dec 2026, 00:4x PKT)

SIDE: AWAM. Phase: BL-AWAM-BPS (Basic first) under P10. No new number.
His words (17 Dec 2026, 00:38 PKT, STANDING, in capitals): F2 (one free try a month) is refused for good: a Basic user never touches a Pro feature without paying, only an upgrade gives Pro. F4 (hint dot) is refused. "SHURU SE SARA KUCH MERE PASS LEKE AAO PLAN. YEH BAQWAS MUJHE AINDA LIFE MAIN BHI SEND NAHI KERO." Every package gets exactly the features of the package table, nothing of another package is shown.

STANDING RULE FROM NOW (his word, never to be proposed again): no free try, no trial of a higher feature, no nudge, no dot, no badge, no locked button, no preview, no "Upgrade to ..." line inside the working screens of any package. This replaces his 16 Dec 07:29 line "visible lock on Basic" and the lock-card demos v1 and v2 (the two preserve files stay as history, never edited, never built).

## His F series (final, his words of 00:38)

| F | Name | Rule | State |
|---|---|---|---|
| F1 | Strict Tier Boundary | Basic, Pro, Business, Business Pro, Business Premium and Business Max each see ONLY their own allowed features. No button, dot, preview or locked element of another package is visible. | plan below, code after his word |
| F2 | REMOVED | No monthly free try, no CORE FREEZE change for it. | removed for good |
| F3 | Return to exact context | After an upgrade or a package change the user lands back on the page he came from, with what he was doing. | plan below |
| F4 | REMOVED | No dot, badge or behavioural nudge on any lower package. | removed for good |
| F5 | Honest and non-intrusive UI | No fake urgency, no countdown, no forced pop-up; a close button always clear, a dismiss stays dismissed. | plan below |
| F6 | Verified price only | A price shows only when the Rule 52 signed answer is verified on the device; not verified = no price. | plan below |

## The calendar by package (his table, the source of truth)

| Calendar feature | Basic | Pro | Business | Business Pro | Business Premium | Business Max |
|---|---|---|---|---|---|---|
| Month, Week, Day, Agenda | yes | yes | yes | yes | yes | yes |
| New meeting, guests, repeat | yes | yes | yes | yes | yes | yes |
| Find a time for everyone | yes | yes | yes | yes | yes | yes |
| Public booking links | 1 | 2 | 20 | unlimited | unlimited | unlimited |
| Calendar clock, world clocks, globe, 12h/24h | yes | yes | yes | yes | yes | yes |
| Import and export, Google and Outlook view | yes | yes | yes | yes | yes | yes |
| Settings, guest replies, resend invite | yes | yes | yes | yes | yes | yes |
| Each guest's own local time | yes | yes | yes | yes | yes | yes |
| Reminders, travelling | yes | yes | yes | yes | yes | yes |
| Overlap Matrix, meeting cost, Focus Ring | NOT SHOWN | yes | yes | yes | yes | yes |
| Avail., Load | NOT SHOWN | yes | yes | yes | yes | yes |
| Files on a meeting, meeting aim | NOT SHOWN | yes | yes | yes | yes | yes |
| Rooms | NOT SHOWN | NOT SHOWN | yes | yes | yes | yes |

Business Pro, Business Premium and Business Max: the whole calendar, no cap (his word). Numbers come from SQL E246 (booking links) and plan-surface.ts; nothing new is invented.

## What is on the screens today that breaks F1 (read in code, 17 Dec 00:4x)

| # | Place | What a lower package sees today | Plan |
|---|---|---|---|
| T1 | src/routes/app.calendar.tsx, CalendarClassic.tsx (2 places) | Basic sees Avail. and Load with a lock (ProLockButton) | Basic sees no button at all |
| T2 | src/components/app/calendar/EventDetail.tsx | Basic sees Files and Aim sections with a lock (ProLockSection) | Basic sees nothing there |
| T3 | src/components/app/mail/ThreadHeaderActions.tsx | Basic sees locked chips "Snooze" and "Shared inbox" (FeatureGate) | not shown |
| T4 | src/components/app/dashboard/Panels.tsx | Email analytics box "available on Pro" + "Upgrade to Pro" | the box is not shown on Basic |
| T5 | src/routes/app.work.tsx | Promises box "Available on Pro" + "Upgrade to Pro" | not shown on Basic |
| T6 | src/components/app/work/DecisionLedger.tsx (2 lines), PromiseRecovery.tsx, FileContextCard.tsx | text "part of Business and above", "part of Business Pro", "Your plan is ..." | the section is not shown on a package that does not have it |
| T7 | src/routes/app.crm.setup.tsx | "Upgrade for more" link at the cap | the own count stays ("1 of 1"), the link goes |
| T8 | src/components/app/PlanSurfaceGate.tsx | a typed address of a page outside the package shows a lock and a card of the higher plan | a plain line "This page is not part of your plan" and a button back to the dashboard, no plan card |

Rule for all eight: the file of the old lock (ProLock.tsx, FeatureGate.tsx, the plan card in PlanSurfaceGate.tsx) stays on disk unmounted, the way MaxLauncher.tsx stays (written codes intact); only the mount lines change. The server refusals stay as they are (Avail., Files, Aim refused for Basic in cal_core.rs; Load refused since 16 Dec; rooms refused for Basic and Pro in rooms_core.rs), so a hidden feature is also closed on the server.

## The one place where packages meet

The Billing page (Settings sidebar > Billing) and the public landing and Plans pages keep the package cards, because a person can only choose a package where he can see them. That is the shop, not a working screen. No working screen links to it with an upgrade nudge.

## F3, F5, F6 plan

- F3: when the person opens Billing from a working page, that page's own address is kept (only an internal address of this site, the rule of src/lib/policy-return.ts: never another website). After the new package is active (the Billing page already reads the plan state), the person is taken straight back to that page. Screen code only; Polar code and billing-sync are NOT touched.
- F5: one pass over the awam screens for a countdown, a forced pop-up or a close button that is missing; what is found is listed first, then fixed. The old trial countdown is not touched (the trial is rebuilt from zero at the end, his word).
- F6: the price on the Billing page's own current-plan line is shown only from the signed answer billing.subscription, after the kernel has checked Ed25519 AND ML-DSA-65 and the HMAC (billing. joins the signed areas: ansign_core.rs and answer-verify.ts, the same list kept equal by a test). The other plan cards on Billing still read prices from src/lib/plans.ts; making them verified needs a new signed price-list door, a separate step on his word. The public landing page has no session, so its cards stay as they are.

## Order of the work (each step: code, tests, his WEB line, my live Chrome, then GREEN)

1. T1 and T2: the calendar shows Basic only its own features.
2. T3 to T7: the other working screens.
3. T8: a typed address outside the package.
4. F3: back to the same page after an upgrade.
5. F6: the verified price line (Rust + browser, one WEB line).
6. F5: the honest-screen pass.

Checklist lines and gate ids are written WITH each step's code (the gate looks into the code). No SQL is needed for steps 1 to 4 and 6. Nothing of this is built yet: NOT GREEN.
