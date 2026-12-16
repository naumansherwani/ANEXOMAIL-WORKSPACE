
# Basic and Pro look, checklist (16 Dec 2026)

SIDE: AWAM. Phase BL-AWAM-BPS (under the original P10 AW-PREM look line, no new number).

His word, 16 Dec 2026 03:44 PKT: koi bhi loophole mile auto fix kero; pehle Basic aur Pro ko GREEN karenge kyunke in ke colours alag hain aur un mein yeh demo v2 banega; phir Business aur Business Pro ko GREEN karenge jin ke colours same hain; v2 demo ke codes likho Basic aur Pro ke hisab se.

| Line | What | Gate id | State |
|---|---|---|---|
| BPS-1 | Only Basic and Pro wear the look (isBasicProSkin) | BL-AWAM-BPS-1 | in code |
| BPS-2 | An account with no plan yet ("Choose your plan") keeps the plain look | BL-AWAM-BPS-2 | in code |
| BPS-3 | Basic its own line #3B82F6 > #60A5FA > #BFDBFE and its own blue ground | BL-AWAM-BPS-3 | in code |
| BPS-4 | Pro its own line #8B5CF6 > #A78BFA > #DDD6FE and its own violet ground | BL-AWAM-BPS-4 | in code |
| BPS-5 | AppShell mounts BasicProSkin with one line, the attribute is put back on leave | BL-AWAM-BPS-5 | in code |
| BPS-6 | The coloured rail, phone and chat tiles (planTiled = tiled or basicProLook; the BSK line stays word for word) | BL-AWAM-BPS-6 | in code |
| BPS-7 | The greeting emoji art for Basic and Pro (the BSK and Max line stays word for word) | BL-AWAM-BPS-7 | in code |
| BPS-8 | Colours only, nothing moves, no technology word | BL-AWAM-BPS-8 | in code |

Same structure as the approved demo v2 and the Business look: static dark ground, soft corner and bottom glow, glass cards, the header's bottom line, coloured tiles. Only the colours are each package's own. No widget file, no word, no feature changed.

TESTED (16 Dec 2026): bun basic-pro + business + max + plan-surface + rpc 40 pass 0 fail; browser render of the real CSS at 390 and 1280: tokens applied (Basic #050B1C / #3B82F6, Pro #0B0619 / #8B5CF6), glass card, header line, tile 24 px, 0 animations, no sideways scroll.

GREEN only after his ONE WEB line and my live Chrome look of a Basic and a Pro account (the Pro account pro.buyer2 is signed in in his Chrome; a Basic account waits for his word on the test account name).

## 16 Dec 2026 04:16 PKT, his word: colours LOCKED from the colour demo (Pro = B, Basic = C)

- BPS-3 and BPS-4 RE-POINTED openly by his word (the check is as strict as before; it now looks for the locked line colours):
  Basic line #6366F1 / #A5B4FC / #E0E7FF, Pro line #3E7BFA / #8FB8FF / #E6EEFF. The rejected first draft stays only as history in the file header.
- BPS-9: Basic ground graphite #0E1014 / #14171D / #1C2130, glow 129,140,248 (gate BL-AWAM-BPS-9).
- BPS-10: Pro ground Hub navy #060B19 / #0A1730 / #0F3460, glow 120,170,255 (gate BL-AWAM-BPS-10).
- BPS-11, BPS-12: the ambient edge (src/lib/fx.ts PLAN_ORB) wears the locked line colours for Basic and Pro (gates BL-AWAM-BPS-11, 12).
- BPS-13: the colour demo is preserved word for word: docs/claude/anexomail-command-center/admin-desk/demo/AWAM-BASIC-PRO-COLOURS-DEMO-APPROVED-PRESERVE-16DEC.html (sha 7bb287bcfbadf85f, never edited) (gate BL-AWAM-BPS-13).
- BPS-14: basic.test seed: the E24 name-lock left by E126 (reserved_handles reason 'deleted') is released ONLY for a registered test name of the script's list that has no account; system names and real names never (gate BL-AWAM-BPS-14).
- BPS-15: the seed is proven by the account itself (E28 quits with exit 0 when the address claim is refused) (gate BL-AWAM-BPS-15).
- BPS-16: the WEB line carries every FAIL line of the test-account step into the SHORT SUMMARY (gate BL-AWAM-BPS-16).

## 16 Dec 2026 04:4x PKT (his 04:29 WEB paste: Max and Premium "Invalid login credentials", basic.test "Email not confirmed")
- BPS-17: a registered test account of the max-account.sh list (E76 class test) with no confirmed email gets email_confirmed_at, the field E28 and the confirmation link set; real and non-test accounts never touched. Gate id BL-AWAM-BPS-17.
- BPS-18: the login proof tries the typed password ONLY on accounts whose password was set in this run; Max and Premium kept their earlier password, so they are skipped with a plain line (one new password for all: RESET=1). Gate id BL-AWAM-BPS-18.

## BPS-19 (16 Dec 2026 04:5x PKT, his 04:40 and 04:44 words: BASIC NAHI HUWA; LOOPHOLE HAI AUTOFIX KERO)
- BPS-19: my live Chrome look after his basic.test sign-in: data-axplan none, plain look, "Choose your plan", trial state none, address null. Cause: the auth row existed before the seed, so max-account.sh skipped E28 and the account had no profile kind, address, company or plan. Fix: docs/cursor-work/sql/seed-complete-test-account.sql (E28 steps 2-5 for the existing id, test names only, only while no plan entitlement, one transaction) run by max-account.sh. Gate id BL-AWAM-BPS-19.

## BPS-20 (16 Dec 2026, 04:5x PKT) — half-made account: the old name lock
- His WEB paste: `FAIL: basic.test@anexomail.com half-made account complete nahi hua (HANDLE NAHI MILA ...)`.
- Cause (read in code): E126 deleted the old basic.test with the E24 purge, which keeps `reserved_handles` reason `deleted`; max-account.sh releases that lock only when NO auth row exists, and basic.test's auth row exists, so the lock stayed and `trial_claim_address` answered `reserved_handle`.
- Fix: `seed-complete-test-account.sql` step 3 releases ONLY a `deleted` lock of this registered test name (is_test checked), ONLY when no other live trial row holds it; a `system` or any other lock is never touched; a refusal now prints its real reason and the lock reasons. Gate id BL-AWAM-BPS-20.
- Tested on a scratch database with the real claim function: `deleted` lock released and COMPLETED; second run ALREADY COMPLETE; real name refused; a `system` lock left untouched with `HANDLE NAHI MILA ( reserved_handle ; reserved_handles: system )`.

## GREEN 16 Dec 2026 05:0x PKT — the Basic look (option C) seen live (WIRED: YES / REAL: YES)
- His WEB paste: no FAIL line, DONE, build OK, /health 200, src same=686 differ=0.
- My own Chrome tab (read only, closed after; his tab untouched), basic.test signed in by him: body data-axplan basic, --background #0E1014, --primary #6366F1, h1 Workspace dashboard, plan card Basic, no "Choose your plan", no Data unavailable, no sideways scroll; /app/domains: "0 of 1 domain · Basic", "up to 1 domain · 5 mailboxes · aliases are free", Connect a domain.
- So BPS-1..20 are GREEN for Basic and Pro (Pro was seen live 04:5x). Road 1 for Basic (1 company domain) is live too, which closes the Basic half of O-66.

## BPS-21..27 (16 Dec 2026, 05:2x PKT) — Basic and Pro take the Business way, the personal loophole closed at the root (his 05:08 and 05:11 words)
| Line | What | Gate id | State |
|---|---|---|---|
| BPS-21 | Sign-in, claim and onboarding decide the way ONLY from the STORED kind (preferences.workspace_kind), never the plan guess in account_kind: src/lib/workspace-kind-route.ts, src/routes/auth.tsx, src/routes/claim.tsx, src/routes/onboarding.tsx | BL-AWAM-BPS-21 | in code |
| BPS-22 | Read-only look of accounts stored personal by class, plan and company (real customers as counts only): docs/cursor-work/server/personal-kind-look.sh | BL-AWAM-BPS-22 | in code |
| BPS-23 | Rust session: nothing stored = a company account on every plan (no basic/pro = personal guess): server/rust/authx_core.rs | BL-AWAM-BPS-23 | in code |
| BPS-24 | Rust door workspace.personal refuses (409 personal_retired) unless the profile already says personal: server/rust/wsx_core.rs, server/rust/wsx_glue.rs | BL-AWAM-BPS-24 | in code |
| BPS-25 | Database wall SQL E244: no new account is ever stored personal (P0E44), AFTER ledger line on E225, DDL guard, drift census: docs/cursor-work/sql/E244_workspace_kind_personal_retired.sql, docs/cursor-work/sql/CHECK_E244.sql | BL-AWAM-BPS-25 | in code |
| BPS-26 | Browser guess the same as the server: src/lib/plan-surface.ts resolveAccountKind | BL-AWAM-BPS-26 | in code |
| BPS-27 | Every word of the Basic card matched with the code: docs/claude/AWAM-BASIC-PROMISE-MATCH-16DEC.md | BL-AWAM-BPS-27 | in code |

The loophole (read in code, not guessed): the session filled account_kind from the profile and, when nothing was stored, GUESSED it from the plan (basic and pro = personal). The three entry points used that guess and called workspace.personal, which STORED personal for good. Result: every new Basic and Pro buyer had no Domains page (the Basic card promise "Bring your own company domain (1 domain)" broken), billing refused a plan change (convert_to_business_first in billing-sync.ts, read only, not touched), and an unstamped Pro account got Business Pro power it never paid for (featurePlan personal non-basic = business_pro).
Tested: bun workspace-kind-route 4 pass; rustc authx_core 6 pass, wsx_core 6 pass; the whole engine cargo check OK; E244 on a scratch copy of the E243 state run twice and once as ONE transaction, selftest passed with the data part (three refusals, a legacy personal account keeps its kind and may convert, exactly four ledger lines, no address in any line), CHECK_E244 10 of 10; the guard refused disabling the wall, a looser rule, a drop; replica mode does not bypass; REVERSE: damage made 4 CHECK rows false, running E244 again repaired all 10.
NOT DONE ON PURPOSE (his word): accounts ALREADY stored personal are only counted (personal-kind-look.sh, workspace_kind_drift244); converting them changes real customers' data.

## 16 Dec 2026 06:4x PKT: O-59 the monthly transfer meter (his 06:30 word: YEH ABHI KERO, CLOSE AND GREEN)
- BPS-33 SQL E245 transfer_add245: one writer, a company's outbound bytes of the month, 70 / 85 / 100 percent alerts stamped once (alert row + E225 ledger line), nothing refused or billed. Gate BL-AWAM-BPS-33.
- BPS-34 the download door mail_attach_resolve meters every successful download (edited on its live text, volatile). Gate BL-AWAM-BPS-34.
- BPS-35 Rust meterx: dashboard.transfer, signed and kernel-verified answer. Gate BL-AWAM-BPS-35.
- BPS-36 the Billing current-plan line shows the real month ("X of 250 GB monthly transfer used"), warning colour at 70 / 85 / 100. Gate BL-AWAM-BPS-36.
- BPS-37 the installer carries meterx in the one web line. Gate BL-AWAM-BPS-37.
- NOT DONE, TOLD: the slow-down at 100 percent lives in server/rust/attach_glue.rs (CORE FREEZE); it needs his own unfreeze line. ANEXOChat files and calls are metered at P11.
- BPS-38 calendar feature table by package (24 rows, 17 Basic, 7 Pro), his 16 Dec 06:58 word. Gate BL-AWAM-BPS-38.
- BPS-39 endpoint map: /api/address is RUST-FIRST (account.signup.address); Basic 137 / 131 / 6. Gate BL-AWAM-BPS-39.
- BPS-40 dashboard clock demo v3 (his 07:03 word) = the v1 demo with ONLY the clock changed: the Founder idea in its own Basic design (glass card, indigo side bar, red live dot, date, city; no seconds and no line under the time, his 07:06 word), in the New email place, no New email text; calendar clock intact; v1 preserved; v2 (calendar chip copy) dropped. Gate BL-AWAM-BPS-40.
- BPS-41 FINAL calendar split by his word (16 Dec 07:29): table F1..F19 in AWAM-BASIC-CALENDAR-FEATURES-16DEC.md. Gate BL-AWAM-BPS-41.
- BPS-42 the four Pro tools as Basic sees them: one crisp line each (CAL_PRO_PREVIEW), never an upgrade pop-up. Gate BL-AWAM-BPS-42.
- BPS-43 Avail. and Load: visible lock on Basic in the calendar toolbar (both layouts). Gates BL-AWAM-BPS-43, 44.
- BPS-44 Files on a meeting and Meeting aim: visible lock on Basic in the meeting detail. Gates BL-AWAM-BPS-45, 46.
- BPS-45 Rooms: not Basic, not Pro, Business and above; screen (showCalendarRooms) and server (plan_allows_rooms, feature_not_available). Gates BL-AWAM-BPS-47, 48, 49.
- BPS-46 Booking links Basic 1, Pro 2: SQL E246 (one rule, door with dry run, three places equal, walls ENABLE ALWAYS, drift census, DDL guard, selftest with refusals) + CHECK_E246 (12 rows); cards and table say 2. Gates BL-AWAM-BPS-50, 51, 52, 53.
- BPS-47 Basic plan card: Calendar heading and its bullet points. Gates BL-AWAM-BPS-54, 55.
- BPS-48 Dashboard clock (demo v3 APPROVED): DashClock where New email was, Basic look only, no seconds, no line under the time; calendar clock untouched. Gates BL-AWAM-BPS-56, 57.
- BPS-49 "N of M trusted devices" line in the Devices section (O-68 APPROVED). Gates BL-AWAM-BPS-58, 59.
- BPS-50 NEXT BY HIS WORD (16 Dec 07:29): the five billing-sync endpoints go to Rust with hashes and Rule 52; the trial is left out (a NEW 2-day trial in the Basic colours, very attractive, later). Gate BL-AWAM-BPS-60.
- NOT DONE, TOLD: calendar.load on the server (cal_core.rs is CORE FREEZE, his unfreeze line); the trusted devices number is shown, a third device is not refused at sign-in; a Pro account that already holds 3 links keeps them (only counted).
- BPS-51 (16 Dec 2026 20:3x PKT, his word "HAAN BADAL DO LEKIN ADVANCE LINE DALO"): calendar.load is refused for Basic on the server too (cal_core.rs pro_only_cal_proc, plain words, test). O-70 closed in code. Gate BL-AWAM-BPS-61.
- BPS-52 (his 20:31 paste): the E245 selftest wrote a migrated probe mail directly and the E35 walled garden refused it (AX050); the probe now takes the E35 door (an open migration session + anexomail.mig_gate). Gate BL-AWAM-BPS-62.
- BPS-53 (his 20:31 paste, web build FAIL, missing=7): 7 new src files of commit d0d228591 had no manifest line because the gate read only staged files and the commit came first; the 19 files are in the manifest now and the gate checks every commit not yet pushed. Gate BL-AWAM-BPS-63.

- BPS-54 (16 Dec 2026 20:5x PKT, his paste: E245 stopped, "null value in column email of relation org_anomalies"): the transfer alert writes email '' (a company alert, never a person, the E224 way) and severity high at 100 (the Org screen knows low, medium, high); section 3b widens the live kind check of org_anomalies (old words kept, the E224/E231/E232 words and the three transfer words added, one sql.edit line SHA-256 AND SHA-512); CHECK_E245 row 14 probes it. Gate ids BL-AWAM-BPS-64..66. Proven on a scratch copy in the LIVE shape: the old file stopped with his exact error, the new one ran three times and once as ONE transaction, CHECK 14 of 14; reverse test (the old 5-word check put back) made row 14 false and the rerun repaired it.
