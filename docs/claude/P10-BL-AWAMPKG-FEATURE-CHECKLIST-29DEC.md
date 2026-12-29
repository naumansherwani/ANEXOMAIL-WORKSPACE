# P10-BL-AWAMPKG feature checklist: AW-PACKAGE-TRUTH, every package as data in the database (29 Dec 2026)

SIDE: AWAM. Every package: Basic, Pro, Business, Business Pro, Business Premium, Business Max. Phase name: AW-PACKAGE-TRUTH (order row 3c.1). Road: WebTransport primary, HTTP/3 fallback; Rust + Tokio + Axum only the engine.
His words, 29 Dec 2026: 08:26 "PEHELE SAB KA BACKEND BANYA JAYE GA PHIR UN KO UI UX SE JODA JAYE GA"; 09:06 "HAAN HAI MERI LOGIC YEHI BANTI HAI KE BACKEND READY HOGA TABLE , PACKGE CARD SEEDHA SEEDHA SQL 1200+LINES +FOOTER TECHNOLOGY ADD KERO"; 09:09 "SQL E290 1200+LINES FOOTER TECHNOLOGY AUR DEMO CODES AUR OLD SQL READ KERO REPO PURA READ KERO PHIR PLAN BANANAO WOH PLAN GATES KO DO CHECK LIST GATES KO DO, PHIR CODES LIKHO SUPER ADVANCE LEVEL. PHASE KA NAAM BHI DO. HUMLA KERNA HAI COMMIT SE PEHLE ... Support access YEH BHI SHAMIL HAI YEH LIST DO GATES KO. SARAY PACKAGES SHAMIL HAI".

Plan, in this order: 1 this checklist to the gate, 2 SQL E290 from the cards, the price table and the approved demos, 3 the engine door that reads it, 4 attacks on the database and the real engine program, 5 commit. The screens are joined later (order row 3c.4), one feature at a time, only after its backend is live.

Web search (29 Dec 2026, honest count: 3 searches, 4 pages opened, 2 useful): appmaster.io plans and entitlements schema (stable feature keys, never plan names in checks; one function answers every question; every grant keeps its source; combine rule per value); stigg.io engineer's guide (yes or no features, configured values, soft and hard limits, fail-safe behaviour). Stripe Entitlements and the Schematic page gave no usable text. Applied at once: P10-1, P10-3, P10-5, P10-6, P10-8.
Rule 52 technology: RFC 9162 Merkle tree over the package record with inclusion proofs, SHA-256 AND SHA-512 chained record, forced row level security, ENABLE ALWAYS walls, DDL guard, drift census, property proof over every pair of packages; the answer leaves the engine signed Ed25519 AND ML-DSA-65 and is checked by the browser kernel.
Older SQL read and joined, never copied or edited: E201 (users, storage, attachment, transfer), E225 (system ledger), E224 (roles, proof check), E238 (which package a company holds), E248 (booking links and rooms), E273 (Merkle tree), E280 (footer), E284 and E289 (walls), AD25 and AD41 (support consent, read only).

Files of this phase: E290_package_truth.sql, CHECK_E290.sql, package-truth-seed.ts, package-truth.test.ts, pkgx_core.rs, pkgx_glue.rs, consentx_core.rs, package-demo-manifest.py, pkg-attack/run.sh, pkg-attack/sqlhack.py, rules-gate.py.

| Line | What | Where in code | Gate id |
|---|---|---|---|
| P10-1 | Every card line of all six packages is a row of the database, word for word and in card order, with one stable name per feature. | docs/cursor-work/sql-src/E290_package_truth.sql | BL-AWAMPKG-P10-1 |
| P10-2 | The whole price table of the plans page is in the database, word for word, a cell per package. | docs/cursor-work/sql-src/E290_package_truth.sql | BL-AWAMPKG-P10-2 |
| P10-3 | A package gets everything of the packages below it by itself; a feature added to one package reaches every higher package with no other change. | docs/cursor-work/sql-src/E290_package_truth.sql | BL-AWAMPKG-P10-3 |
| P10-4 | A stronger line replaces the weaker one (60 users, then 570) and the words that are not a number are kept. | docs/cursor-work/sql-src/E290_package_truth.sql | BL-AWAMPKG-P10-4 |
| P10-5 | The limits stand as numbers with their unit; unlimited is its own word, never a made-up number. | docs/cursor-work/sql-src/E290_package_truth.sql | BL-AWAMPKG-P10-5 |
| P10-6 | The limits equal the older package tables E201 and E248; a difference is named by the census. | docs/cursor-work/sql-src/E290_package_truth.sql | BL-AWAMPKG-P10-6 |
| P10-7 | His order is a rule of the table: backend, then live, then on the screens, then matched with the demo; no step can be skipped. | docs/cursor-work/sql-src/E290_package_truth.sql | BL-AWAMPKG-P10-7 |
| P10-8 | One door says what a company has; a company never hears about something it does not have, so nothing can say locked; no package means no feature. | docs/cursor-work/sql-src/E290_package_truth.sql | BL-AWAMPKG-P10-8 |
| P10-9 | One door answers yes or no for one feature of one company, and no when anything is unknown. | docs/cursor-work/sql-src/E290_package_truth.sql | BL-AWAMPKG-P10-9 |
| P10-10 | Each card line knows its screen in the approved demo. | docs/cursor-work/sql-src/E290_package_truth.sql | BL-AWAMPKG-P10-10 |
| P10-11 | The five approved demos stand in the database with SHA-256 AND SHA-512. | docs/cursor-work/sql-src/E290_package_truth.sql | BL-AWAMPKG-P10-11 |
| P10-12 | The thirteen footer lines stand beside the packages and equal E280; every feature area names its footer technology. | docs/cursor-work/sql-src/E290_package_truth.sql | BL-AWAMPKG-P10-12 |
| P10-13 | Every change is one line of a chained record, SHA-256 AND SHA-512, and the whole package state is hashed in it. | docs/cursor-work/sql-src/E290_package_truth.sql | BL-AWAMPKG-P10-13 |
| P10-14 | RFC 9162: any line of the record can be proven inside the head. | docs/cursor-work/sql-src/E290_package_truth.sql | BL-AWAMPKG-P10-14 |
| P10-15 | Changes go only through doors with a dry run, a written reason and one lock; the browser and the engine key can not write. | docs/cursor-work/sql-src/E290_package_truth.sql | BL-AWAMPKG-P10-15 |
| P10-16 | Walls that stay on for every session, forced row level security, a guard on changes of the walls, a drift census and a self-audit. | docs/cursor-work/sql-src/E290_package_truth.sql | BL-AWAMPKG-P10-16 |
| P10-17 | Support access: message content is never allowed, held by a rule of the table itself (SA-2). | docs/cursor-work/sql-src/E290_package_truth.sql | BL-AWAMPKG-P10-17 |
| P10-18 | Support access: only Business Pro, Business Premium and Business Max, asked from the package table (SA-3). | docs/cursor-work/sql-src/E290_package_truth.sql | BL-AWAMPKG-P10-18 |
| P10-19 | Support access: one request for one case at a time, and it ends by itself (SA-4). | docs/cursor-work/sql-src/E290_package_truth.sql | BL-AWAMPKG-P10-19 |
| P10-20 | Support access: every request, yes, no and end is one chained line per company; a look outside the open time is refused (database half of SA-5). | docs/cursor-work/sql-src/E290_package_truth.sql | BL-AWAMPKG-P10-20 |
| P10-21 | Support access: a waiting request stands on a list for the admin's mail (database half of SA-6). | docs/cursor-work/sql-src/E290_package_truth.sql | BL-AWAMPKG-P10-21 |
| P10-22 | The engine door workspace.package answers over WebTransport primary, HTTP/3 fallback, signed Ed25519 AND ML-DSA-65. | server/rust/pkgx_glue.rs | BL-AWAMPKG-P10-22 |
| P10-23 | The engine no longer knows a content scope (SA-2, engine half). | server/rust/consentx_core.rs | BL-AWAMPKG-P10-23 |
| P10-24 | The cards, the price table, the SQL and the demos are compared word for word before every commit. | docs/cursor-work/server/package-word-match.py | BL-AWAMPKG-P10-24 |
| P10-25 | Every piece of the approved demos (screens, styles, words, code) is on a list that the gate holds. | docs/cursor-work/server/package-demo-manifest.py | BL-AWAMPKG-P10-25 |
| P10-26 | Attack run on the real SQL and the real engine program, every attack refused. | docs/cursor-work/server/pkg-attack/sqlhack.py | BL-AWAMPKG-P10-26 |

## His words of 09:06 to 09:45 (word for word, the gate holds them)

- 09:06: "CONDITION SIRF HAI RAIL YANI SCROLL BAR ORIGINAL WALA INTACT RAHAY GA AUR SHIMMER INTACT RAHAY GA" (Max demo V5 APPROVED with the original scroll bar of src/styles.css and the original lights).
- 09:06: "AB YAAD RAKHO DEMO KE CODES KA EK EK FRONTEND UI UX GATES KO DO HER PACKAGE KE CODES JAISE LIKHE HAIN WASIYE DO LAYOUT BANYA HAI SAMNE WASIYE DO PEHLE BACKEND JODAY GA PHIR FEATURES LIVE HO JAYE GAY PHIR UI UX JODAY GA AUR PHIR MATCH HOGA EK EK CODE."
- 09:06: "HAAN HAI MERI LOGIC YEHI BANTI HAI KE BACKEND READY HOGA TABLE , PACKGE CARD SEEDHA SEEDHA SQL 1200+LINES +FOOTER TECHNOLOGY ADD KERO."
- 09:09: "Support access YEH BHI SHAMIL HAI YEH LIST DO GATES KO. SARAY PACKAGES SHAMIL HAI"
- 09:22 and 09:34, his Support access list: SA-1 done; SA-2, SA-4, SA-5, SA-6, SA-10 baqi; SA-3 database baqi; "SA-7 Hub mein staff ka hissa: DEMO APPROVED HAI YEH LIST BHI GATES KO DO EK EK WORD GATES KO DO YEH CODES MAIN ADD HOGA. DEMO JO APPROVED HAI USE SE JODAY GA SAB"; "SA-8 Menu mein jagah: HAAN HAI"; "ONE GO GREEN KERNA  HAI BACKEND".
- 09:34: "DEMO KA NO MOCK DATA YEH QANOON FOLLOW KERO USER KHUD KA DATA AUTO REAL CONNECT HOGA WIRE HOGA DATABASE KO BATAO."
- 09:34: "TEST ACCOUNT AUR REAL ACCOUNT USER KA DATA MIX NAHI HOGA YAAD RAKHO. TEST ACCOUNT SIRF YEH BATATA HAI KE REAL ACCOUNT USER KA KAISE NAZAR ATA HAI IN REALITY YEH JUDGE KERWATA  HAI TAREEKA HAI."
- 09:34 with his photo of the live Max mailbox: "YEH JO MAX KA ORIGINAL TEXT STYLE HAI INBIOX AUR SIDE SE JO ROSHNI NIKAL KE JA RAHI HAI YEH INTACT RAHAY GA ... MAX KA COMPOSE KA BUTTON ORIGINAL HAI WOH RAHY GA AUR WOH JAISE ABHI OPEN HOTA HAI WASIYE RAHY GA ... SIRF UI CHANGE HO USE KA BACKEND ENGINE INTACT RAHY GA. BACKUP LE LENA REPO MAIN."
- 09:45: "DEMO LIST MATCH KERO JO DI THI MAINAY EK EK WORD MATCH KERO KE CODES MAIN AAYA HAI CRM KA EK EK WORD MATCH KERO HER PACKAGE TABLE KA BHI MATCH KERO CODES SE"

## Rules that follow from these words (for the join of the screens, row 3c.4)

| Rule | What it means in code |
|---|---|
| R-1 No mock data | A screen draws only what the engine answers for the signed-in person's own company. No sample name, number or mail in shipped code; the demos keep their sample people only as demos. |
| R-2 Test and real never mixed | The registered test accounts stay test accounts (E36, the test registry); their data is never shown to a real company and a real company's data never reaches a test account. The test account only shows how a real account looks. |
| R-3 Max mailbox original look | The live Max mailbox title style (the spaced INBOX with its two light strokes) and the light that runs along the side stay exactly as in src/components/app/mail/MaxMailbox.tsx and the Max skin; the demo look is joined around them. |
| R-4 Max Compose original | The Max Compose button and the way it opens today stay as they are (only inside the mailbox, his 07:57 word). |
| R-5 UI only | The join changes screens only; the backend engine and its doors stay as they are. |
| R-6 Backup | A backup branch is pushed before any screen file of the join changes. |

## Support access lines (his 09:22 and 09:34 list, word for word with their state in this phase)

| SA | His words | State after this phase |
|---|---|---|
| SA-1 | Teeno cards par likha | Ho gaya (kept) |
| SA-2 | Mail ka matan wala hissa database aur engine se khatam | IN CODE: E290 support_content_never290 and the support wall; engine consentx_core SCOPES without content |
| SA-3 | Package ka qanoon database mein bhi | IN CODE: E290 support_access_may290 asks package_has290 (support.access from Business Pro) |
| SA-4 | Ek mail ya ek case, waqt par khud band | IN CODE: E290 one case at a time; the open time is the AD25 window and support_look290 refuses after it |
| SA-5 | Har haan aur har nazar ki signed raseed | Database half IN CODE (support_receipts290 chained, sig set once by the engine); the engine signer is the next step |
| SA-6 | Darkhwast aate hi admin ko email | Database half IN CODE (support_due290 with the owner and admin addresses, support_stamp290); the mail sender is the next step |
| SA-7 | Hub mein staff ka hissa (DEMO APPROVED HAI) | Planned: joined to the approved Hub demo, Hub code never mixed with awam code |
| SA-8 | Menu mein jagah (HAAN HAI) | Planned for the screen join (row 3c.4) |
| SA-9 | Web search | Ho gaya |
| SA-10 | Hacker hamle | IN CODE: docs/cursor-work/server/pkg-attack (46 attacks) and the consent attack run (25 attacks), all refused |

The same lines as a plain list, for the gate:

P10-1 Every card line of all six packages is a row of the database, word for word and in card order, with one stable name per feature.
P10-2 The whole price table of the plans page is in the database, word for word, a cell per package.
P10-3 A package gets everything of the packages below it by itself; a feature added to one package reaches every higher package with no other change.
P10-4 A stronger line replaces the weaker one (60 users, then 570) and the words that are not a number are kept.
P10-5 The limits stand as numbers with their unit; unlimited is its own word, never a made-up number.
P10-6 The limits equal the older package tables E201 and E248; a difference is named by the census.
P10-7 His order is a rule of the table: backend, then live, then on the screens, then matched with the demo; no step can be skipped.
P10-8 One door says what a company has; a company never hears about something it does not have, so nothing can say locked; no package means no feature.
P10-9 One door answers yes or no for one feature of one company, and no when anything is unknown.
P10-10 Each card line knows its screen in the approved demo.
P10-11 The five approved demos stand in the database with SHA-256 AND SHA-512.
P10-12 The thirteen footer lines stand beside the packages and equal E280; every feature area names its footer technology.
P10-13 Every change is one line of a chained record, SHA-256 AND SHA-512, and the whole package state is hashed in it.
P10-14 RFC 9162: any line of the record can be proven inside the head.
P10-15 Changes go only through doors with a dry run, a written reason and one lock; the browser and the engine key can not write.
P10-16 Walls that stay on for every session, forced row level security, a guard on changes of the walls, a drift census and a self-audit.
P10-17 Support access: message content is never allowed, held by a rule of the table itself (SA-2).
P10-18 Support access: only Business Pro, Business Premium and Business Max, asked from the package table (SA-3).
P10-19 Support access: one request for one case at a time, and it ends by itself (SA-4).
P10-20 Support access: every request, yes, no and end is one chained line per company; a look outside the open time is refused (database half of SA-5).
P10-21 Support access: a waiting request stands on a list for the admin's mail (database half of SA-6).
P10-22 The engine door workspace.package answers over WebTransport primary, HTTP/3 fallback, signed Ed25519 AND ML-DSA-65.
P10-23 The engine no longer knows a content scope (SA-2, engine half).
P10-24 The cards, the price table, the SQL and the demos are compared word for word before every commit.
P10-25 Every piece of the approved demos (screens, styles, words, code) is on a list that the gate holds.
P10-26 Attack run on the real SQL and the real engine program, every attack refused.
