# Basic package: status (kept up to date; sent in chat with every Basic step, his 16 Dec 2026 06:30 word)

His word (16 Dec 2026, 06:30): SHUKER ALHAMDULILLAH KE BASIC BHI GREEN HAI AUR AWAM KE LIYE READY TO USE HAI. PEHLE HUM BASIC KO GREEN KARTE HAIN PHIR PRO PE JAYE GAY.
Order: Basic first, then Pro. Everything Basic has is carried into every package above it (Pro, Business, Business Pro, Business Premium, Business Max); each package then adds its own lines.

## State on 16 Dec 2026, 06:4x PKT
| Area | State |
|---|---|
| Card lines 0..4, 6..10, 12, 13 | LIVE (his pastes + my live Chrome, 16 Dec 06:2x; table in AWAM-BASIC-PROMISE-MATCH-16DEC.md) |
| Look (option C colours) | GREEN 16 Dec 05:0x |
| New accounts always the company way (E244 + browser + Rust) | GREEN 16 Dec 06:1x |
| Two-step retired, social callback Rust twin, skins in plan-surface | GREEN 16 Dec 06:1x |
| Line 5: 250GB monthly transfer (O-59) | IN CODE, not installed: SQL E245 + Rust meterx (dashboard.transfer) + the Billing line; slow-down at 100% waits for his unfreeze line of attach_glue.rs |
| Line 11: 2 trusted devices (O-68) | DEMO shown (the "1 of 2 trusted devices" line); code after his word |
| Dashboard clock (in the New email place), calendar clock removed | DEMO shown (option A or B); code after his word |
| Calendar restriction | ADVICE given: Availability and Meeting load rails are sold on the Pro card ("Availability, focus time and meeting cost") but open on Basic today; his word decides |
| Bun-only endpoints | 7 left: billing-sync 5 (his NO TOUCH), old trial 2 (rebuilt at the end) |

Basic is READY TO USE for the awam by his word; the open lines above are finished one by one and this table is updated each time.

## State on 16 Dec 2026, 07:0x PKT (update)
| Area | State |
|---|---|
| Line 5: 250GB monthly transfer (O-59) | GREEN for the meter (WIRED: YES / REAL: YES): my own Chrome tab on basic.test, /app/billing shows "0 GB of 250 GB monthly transfer used" (the words come only from the server answer of dashboard.transfer, checked by the kernel, signed over WebTransport 4, signed HTTP 0), no Data unavailable, no sideways scroll. His SQL and WEB paste was not in his message, so CHECK_E245 is not seen by me. The slow-down at 100% still waits for his unfreeze line of attach_glue.rs. |
| Dashboard clock | DEMO v3 shown (his 07:03 word): the v1 demo kept, ONLY the clock changed: the Founder idea in its own Basic design (glass card, indigo side bar, red live dot, date, city; no seconds and no line under the time, his 07:06 word), in the New email place, no New email text; v1 preserved; v2 (a copy of the calendar chip) was wrong and is dropped |
| Calendar clock | STAYS INTACT by his word (nothing was changed in code; the v1 demo only proposed it) |
| Calendar restriction | full table: docs/claude/AWAM-BASIC-CALENDAR-FEATURES-16DEC.md (24 features, 17 Basic, 7 Pro); 4 buttons shown on Basic that the server refuses or that the Pro card sells |
| Bun-only endpoints | 6 (was 7): /api/address already has its Rust twin account.signup.address (the screen asks Rust first), the map row was wrong and is corrected |

## The 6 Bun-only endpoints of Basic, one by one
| # | Endpoint | What it does | Who calls it | State |
|---|---|---|---|---|
| 1 | POST /api/billing/intent | opens a checkout: writes the payment intent in the database first, then asks Polar for the checkout link | Choose plan button, signed in, first purchase | Bun, money path |
| 2 | POST /api/billing/change-plan | upgrade or downgrade: a new full-price checkout and a record of which old subscription to close; the Rust payment engine (polar-rust-payment :3400) closes the old one only after the new one is active | Upgrade and Convert to business buttons | Bun, money path |
| 3 | GET /api/billing/intent/:id | the checkout-done page asks the state of one checkout and checks it with Polar | page after Polar checkout | Bun, money path |
| 4 | POST /api/public/billing/sync | cron, every minute: settles paid or stuck checkouts from Polar's truth; the Rust payment engine also reconciles every 15 minutes | server cron (CRON_SECRET) | Bun, money path |
| 5 | POST /api/public/billing/guest-intent | checkout for a visitor who is not signed in yet | Get started on the landing page | Bun, money path |
| 6 | POST /api/trial/sweep | cron, hourly: runs SQL trial_sweep (ends expired trials, releases their names) | server cron (CRON_SECRET) | Bun, old trial |
Rows 1 to 5 = billing-sync.ts (his NO TOUCH word; Polar and money). Row 6 = old trial (his word: trial rebuilt from zero at the end).

## UPDATE 16 Dec 2026 07:5x PKT (his 07:29 word: clock APPROVED, devices line APPROVED, the final calendar split, Calendar on the Basic card)

| Part | State |
|---|---|
| Dashboard clock (demo v3) | IN CODE (DashClock where New email was, Basic look only), not installed |
| "N of 2 trusted devices" line | IN CODE (Account, Devices), not installed |
| Calendar: Avail., Load, files, aim | IN CODE: Pro, visible lock on Basic with one line each; Load on the server still open (cal_core.rs frozen, O-70) |
| Calendar: Rooms | IN CODE: not Basic, not Pro (screen and server) |
| Booking links | IN CODE: Basic 1, Pro 2 (SQL E246, tested twice, CHECK 12 of 12, reverse test) |
| Basic plan card | IN CODE: Calendar heading with nine bullet points |
| Bun-only endpoints of Basic | 6 |

NEXT BY HIS WORD (16 Dec 2026 07:29): the five billing-sync endpoints go to Rust with hashes and Rule 52; the trial is left out (his word: a NEW trial for the awam in the Basic colours, very attractive, 2 days, later). Before any code: the plan of that money path is shown to him first; Polar code itself stays untouched.

UPDATE 16 Dec 2026 20:3x PKT (his paste of 20:31):
| Hissa | Halat |
|---|---|
| SQL E245 + E246 | did NOT run on his server: the E245 selftest hit the E35 migration wall (AX050); FIXED (the probe takes the E35 door), tested: the old file stops with his exact error, the new one passes twice, CHECK_E245 13 of 13 |
| Web build | FAILED on his server (7 new files had no manifest line); FIXED: 19 files listed, the gate now checks unpushed commits |
| Rust engine | installed on his server (531658af421b -> 8aec6c17ccb2: rooms gate) |
| Load on the server | IN CODE by his HAAN (cal_core.rs, test 50 pass), not installed |
| Clock, devices line, calendar locks, rooms, plan card, booking 1/2 | IN CODE, not installed (they come with the next WEB line) |

## 16 Dec 2026 20:5x PKT
| Part | State |
|---|---|
| WEB line (clock, devices line, calendar locks, rooms, plan card, Rust 8aec6c17ccb2 -> 37e5654ad786 incl. Load refused for Basic) | INSTALLED by his paste (src same=696 differ=0 missing=0, build OK); live look pending |
| SQL E245 | stopped on the live alert list (email NOT NULL + old kind check); FIXED and tested, install again |
| SQL E246 booking caps | runs right after E245 in the same SQL line |

## 16 Dec 2026 21:0x PKT (his SQL and WEB pastes + my live Chrome)
| Part | State |
|---|---|
| SQL E245 transfer meter (incl. the live alert list fix) | GREEN (CHECK_E245 every row OK incl. row 14) |
| SQL E246 booking links Basic 1 / Pro 2 | GREEN (CHECK_E246 every row OK, drift census empty on live data) |
| Dashboard clock (demo v3) | GREEN (seen live: 9:00 PM, date, Karachi GMT+5) |
| "N of 2 trusted devices" | GREEN (seen live: 2 of 2) |
| Calendar: Avail., Load, files, aim | GREEN (locks and one-line preview seen; Load refused on the server) |
| Calendar: Rooms not on Basic and Pro | GREEN (not shown) |
| Basic plan card Calendar heading, Pro "2 public booking links" | GREEN (seen live) |
| Monthly transfer line | GREEN (0 GB of 250 GB) |
| Open | slow-down at 100 percent (CORE FREEZE), O-71, O-72, his 390/820 looks |
| Bun-only endpoints of Basic | 6 (next: billing-sync 5, plan shown to him first) |

## State on 17 Dec 2026, 04:4x PKT (update, his 04:38 word: "KERO FIX KER KE AAO WAPIS ... BLUEPRINT KA LEKE AAO KAAM WAPIS")
| Area | State |
|---|---|
| SQL E245 transfer meter (alert list fixed) | GREEN |
| SQL E246 booking links Basic 1, Pro 2 | GREEN |
| Dashboard clock | GREEN |
| "2 of 2 trusted devices" line | GREEN |
| Calendar (Avail., Load, files, aim not on Basic; Load refused on the server) | GREEN (T1, T2: shown on no package without them, no lock) |
| Rooms not on Basic and Pro | GREEN |
| Basic card Calendar heading | GREEN |
| Red Delete my account button (every package): white text 3.9:1 | FIXED IN CODE (A11Y-1, about 5:1), not installed |
| Slow-down at 100 percent transfer | OPEN: server/rust/attach_glue.rs is CORE FREEZE, needs his own unfreeze line |
| O-71 third device not refused at sign-in | LATER by his word (16 Dec 21:54) |
| O-72 an old Pro with 3 links keeps them | OPEN, his word (remove or keep) |
| His 390 / 820 looks | OPEN, before launch |
| Bun-only endpoints | 6: billing-sync 5 (next by his 07:29 word: the PLAN shown to him first, Polar untouched), old trial 1 (rebuilt at the end) |


## 17 Dec 2026, 05:0x PKT
- Red Delete button contrast (A11Y-1): GREEN, seen live 4.97:1.
- Billing-sync 5: plan written (docs/claude/AWAM-BILLING-SYNC-RUST-PLAN-17DEC.md), waits for his haan.
- 100% slow-down: waits for his unfreeze line (advice given: attach_glue.rs only, download stream only, big files only, never a refusal).
- O-71: advice = sign-in stays open, the limit is on trusted status. O-72: advice = keep old links, no new link above 2.

## 17 Dec 2026, 05:1x PKT (his 04:57 words)
| Item | State |
|---|---|
| O-72 old Pro 3 links | GREEN by his word (kept, no new link above 2, E246) |
| O-71 trusted devices | IN CODE (Rust sessx, loginx, device + Account page), NOT INSTALLED |
| 100% slow-down unfreeze line | NOT recorded: CORE-UNFREEZE-OK.txt has no line for attach_glue.rs; the sample is advice only, not in code, not on his server |
| Billing-sync plan | BILL-1..9 given to the gates; code only after his haan |
