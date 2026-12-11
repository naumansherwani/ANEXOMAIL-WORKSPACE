# AWAM OPEN GAPS AND BUG LIST (his 11 Dec 2026 21:2x PKT word: "ITNAY BUGS HAIN ... YEH SARAY BUGS KI LIST REPO MAIN BANAO ... MUJHE LINE MILE KE AWAM KA MASLA TOP PRIORITY PE SOLVE HAI")
THE RULE (standing, from this record on): this file is the ONE list of every known awam gap. Replies to him do NOT repeat a long "what is not in code and why" section. A reply says what was done, gives the install line, and ends with ONE line: "Open list: docs/claude/AWAM-OPEN-GAPS-BUG-LIST-11DEC.md (N open)". Awam problems are fixed first, in code, by Claude (AUTOFIX law); an item stays OPEN here only when it needs HIS word, HIS hands, HIS numbers, a later phase or a live event. Every fix is moved to the FIXED table with its proof. New gaps are appended here in the same step they are found. Keep this file the shortest honest list.

## FIXED (newest first)
| id | what was wrong | fix and proof |
|---|---|---|
| F-15 | ROOT CAUSE of the Max plan walls: public.resolve_plan (the ONE plan source of 16 Rust files, E30 and E100) clamped every plan except basic, pro, business and business_pro to basic, so CRM, Work, promises, people leads, calendar cost and analytics saw Max and Premium as BASIC; seen live on the Max account 12 Dec 00:2x (CRM 5 walls, Work 2 walls) | SQL E227 (written, tested, NOT INSTALLED): a pure decision function plus a rank helper; premium and max known; an AI grant only raises a plan; same reads, signature and grants; stops with a plain line if the live body is unknown; scratch proof: before Max and Premium resolved to basic, after business_max and business_premium; 1568 old plan and AI combinations give EXACTLY the old answer (0 differences); DDL guard and ledger line; storage_plans rows for Premium and Max copied from business_pro so the fix cannot lower them (placeholder); run twice, CHECK_E227 9 of 9. GREEN only after his SQL install and my live look. E227 was then EDITED at the super advance level (12 Dec 00:4x): storage walls, drift census, SHA-512 beside SHA-256, 26 asserted facts with parity inside the file, reverse test |
| F-17 | Work page on the Max account (seen live 12 Dec 01:1x, after E227): "Decision ledger is part of Business and above" and "Promise recovery ... Your plan is basic"; also the support rule of a Max customer was the BASIC 72 hours | ROOT CAUSE: file_plan_for falls back to the basic row of file_plan_limits when a plan has no row, and chat_phase_entitlements has no business_max rows; SQL E228 (written, tested on scratch with real behaviour, NOT INSTALLED): the rows are copied from business_pro (placeholders), walled, ledgered and censused; enqueue_founder_reply gives Max and Premium 12 hours; CHECK_E228 10 rows, selftest 21 facts, reverse test. GREEN only after his SQL install and my live look |
| F-16 | Account page offered "Two-step sign-in, Turn on two-step" although his 10 Nov law is NO 2FA in awam, not even optional (seen live 12 Dec 00:3x) | the card is no longer mounted on the Account page (src/routes/app.account.tsx; the card file stays on disk, nothing deleted); test src/lib/no-two-step.test.ts 2 pass; the server TOTP route stays for any account that already enrolled (removing it could lock a user out), it is part of the Bun lane clean-up of the auth area; GREEN after his WEB install and my live look |
| F-14 | org-heads-proof.sh printed a false alarm line "!! witness b journal records 0 failed copy(ies)" (the failed-copy count came out as two lines, 0 and 0) | the count is now one number, a non-number counts as 0, and the alarm shows only when the number is above 0; tested with no journal, a journal with no failed copy and a journal with three (quiet, quiet, alarm 3); reaches his server with the next WEB line |
| F-13 | The WEB line asked /health only 4 seconds after the restart; on his 11 Dec paste it said 000, so the Rust, witness, proof and account steps were SKIPPED and the line said KUCH GALAT although nothing was wrong | pull.sh now waits for the app (every 2 seconds, up to 40 seconds) and goes on at 200; tested with a slow app and a dead app. ORG-80. Installs with the WEB line (run it twice if the Rust gates are not yet installed). |
| F-12 | Calendar meeting cost (cal_core.rs cost_allowed) did not name Max | his word "HAAN HAI MERI" written in CORE-UNFREEZE-OK.txt; one name in the function and its test; 50 calendar tests pass, removal fails a test. ORG-79. Installs with the WEB line. |
| F-11 | Max (and Premium) saw plan walls: CRM "CRM is on Pro and above" on every panel, Work "Tasks and boards are a Pro+ feature" and the Analytics tiers did not know Max (seen live, 11 Dec 21:2x) | Rust gates crmx_core, workx_core and analytics_core now name business_max (and businessmax); 25 tests pass; each removal of the Max name makes a test FAIL (mutation proof). ORG-75. Installs with the WEB line.  |
| F-10 | Max and Premium saw "Chat is on Personal Pro, Business and Business Pro" on Work, Safety and Chat (SQL chat_access did not know them) | SQL E226 (advanced): the plan list is a walled table, every change is a line on the SHA-256 and SHA-512 governance chain, one service-role writer, a DDL guard refuses an old chat_access or a dropped wall; scratch proof: Max and Premium false before, true after, Basic false, client roles denied, replica mode no bypass, tamper noticed, CHECK_E226 11 of 11. ORG-74, ORG-78. Installs with the SQL line. |
| F-09 | Storage Box witness copy would have failed silently (no known_hosts) | witness pins the box host key in its own known_hosts; installer makes it once and prints the fingerprints; 48 tests; his paste: witness b active, journal lines 2. ORG-72, 73. |
| F-08 | org-heads-proof.sh read the wrong log (engine runs under pm2) | now reads pm2, prints signer key id, witness state; his paste showed all lines (key 794dc163ae948a72, witness a and b active). ORG-69. |
| F-07 | "Premium test account trial ends 22:00 UTC, may fall back" (open since 10 Dec) | CLOSED by reading the code: both trial expiry places (sql/phase32_trial.sql lines 176 and 352) act only on status = 'trial'; the two test accounts are status active (E221), so nothing expires. No change needed. |
| F-06 | E225 E65 sweep failed (3 trigger functions without pinned search_path) | pinned; CHECK_E225 23 of 23 on his server. |
| F-05 | E224 failed three times on his live schema (old columns, enum role, default privileges) | fixed in the same file each time; CHECK_E224 21 of 21 on his server. |
| F-04 | HTTP/3 never reached the browser (Chrome ignores an Alt-Svc port of 1024 or more) | UDP 444 plus capability drop-in; seen live: h3 on every call. |
| F-03 | WebTransport certificate copy expired by 28 days | wt-cert-refresh.sh plus daily job; seen live: connect ready in 565 ms. |
| F-02 | Money tables writable by client roles; test, family and founder rows could reach money numbers | SQL E222 and E223 on his server (CHECK 6 of 6 and 13 of 13). |
| F-01 | Test company showed the founder's own other website name | neutral example domain; his photo. |

## OPEN (each needs something that is not Claude's code alone)
| id | gap | what it waits for |
|---|---|---|
| O-01 | get_billing_subscription (E202) answers display name Basic, price 40 for Max and Premium | HIS decided numbers (Max price is decided: 125,000; Premium and the limits are not) |
| O-02 | storage_plans has no row for Max or Premium: Domains says "0 of 3 mailboxes", Org says seats 1/1 | HIS decided numbers, then one SQL extension (AW-LIMITS) |
| O-03 | plan_catalog has no Max or Premium row | HIS word on rank and limits |
| O-04 | org.members returns at most 2,000 rows | paging at AW-LIMITS (needs a real company that big) |
| O-05 | answer clock window 120 s: a device with a wrong clock sees "Data unavailable"; a write door may have saved while the screen says unknown | ORG-S3 wording and refresh button, his demo first |
| O-06 | Org calls use the signed HTTP call, not the WebTransport road | later, with WebTransport answer signing |
| O-07 | an answer above 4 MiB goes out unsigned as 502 | no screen is near that size; paging when one is |
| O-08 | only dashboard and Org doors are verified in the browser; other Pro doors are not | the area-by-area migration (each area adds its doors) |
| O-09 | no pinned awam key inside the kernel (keys come over TLS on first use) | his word on pinning |
| O-10 | WebTransport answers are not signed | P5 follow-up on his word |
| O-11 | quieter wording of the 30 second poll fallback | tiny UI word, his word |
| O-12 | Firefox and Safari over h3 and WebTransport not looked at; a network that blocks UDP | needs those browsers (his hands) |
| O-13 | two-step sign-in card (TwoStepCard) is still mounted in the account page although his word is NO 2FA | HIS decision |
| O-14 | passkey step is skipped for a registered test account (E76 wall 3) | HIS decision (written in the test-account rule) |
| O-15 | team.members.remove (Basic, Pro) has no insider brake like the Org revoke door | HIS word |
| O-16 | one revenue_jobs row (class look only, nothing moved) | HIS word |
| O-17 | founder revenue readers still read the raw table | founder side, HIS explicit yes |
| O-18 | Storage Box: automatic snapshots are OFF (photo: 0 of 10); a one-folder Hetzner subaccount is not built | HIS hands in the Console (snapshots), HIS word (subaccount) |
| O-19 | no signed and witnessed head seen live (no company has a chain line) | a real admin action by a real person; nothing is faked |
| O-20 | the browser does not yet check heads, cosignatures and receipts | ORG-S3, HIS demo first |
| O-21 | Hub staff-access writer for the customer lockbox | ORG-S4 (Hub lane) |
| O-22 | Org one-click export of the Lovable spec not written | awam export and delete phase |
| O-23 | no add-a-person, CSV import, first sign-in by passkey link, signed setup receipt, one-click DNS | AW-PEOPLE and AW-DOMAIN phases (P9), after the Lovable cleanup |
| O-24 | 224 awam endpoints are still Bun-only (Business 168, Business Pro 2, Basic 35 minus Polar, plus ANEXOChat 141 in the Business count) | P7 migration area by area (leftovers settings, security, crm; then login, billing-sync, trial; mail, people, calendar, files; ANEXOChat last) |
| O-25 | Premium dashboard skin, Premium billing name, mailbox UI | HIS demo first, then code (P10, mail wave) |
| O-26 | his own 390 and 820 looks of every new screen | HIS phone and tablet |
| O-27 | ANEXOChat (MoQ) | P11 |
