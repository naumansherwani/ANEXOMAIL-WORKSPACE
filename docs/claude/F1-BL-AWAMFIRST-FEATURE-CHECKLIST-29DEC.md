# F1-BL-AWAMFIRST: AW-FIRST-RUN, the first day of a new company, the ends of a package and the hard tests

SIDE: AWAM. Packages: Business, Business Pro, Business Premium, Business Max, each by the package table of SQL E290 (a smaller package never gets a part of a bigger one, and nothing says locked).
His words: 29 Dec 2026 12:22 "NO MOCK DATA KA RULE FOLLOW KERO"; 13:03 "JAB NAYA USER ATA HAI USE KE SAMNE KOI FAKE GRAPH ... NAHI CHALTA HAI KOI BHI LOADING LINE NAHI CHALTI HAI SAB EMPTY HOTA HAI ... awam ki puri website ko match kero repo se yeh gates ko batao yeh rule hai"; 13:39 "Har test ka result likho: PASS/FAIL. HER FAIL wala ROOT SE fix karo" (docs/claude/AW-HARD-TEST-HIS-WORDS-29DEC-1339.md).

Web search (29 Dec 2026, honest count for the whole CRM and tools work: 3 searches, 4 pages opened, 2 useful: appmaster.io plans and entitlements, stigg.io entitlements; docs.stripe.com and schematichq.com gave no usable text). No new search in this step.
Rule 52 technology: every answer signed Ed25519 AND ML-DSA-65 and checked by the Rust WASM kernel; road WebTransport primary, HTTP/3 fallback; Rust + Tokio + Axum only the engine; SHA-256 AND SHA-512 chained record checked when written; forced row level security with RESTRICTIVE deny; ENABLE ALWAYS walls; DDL guard; drift census; AES-256-GCM for sealed details; one-time links kept only as a hash.

Files of this phase: no new SQL or Rust file; src/components/app/FirstState.tsx, FirstRun.tsx, UpgradeOffer.tsx, crm/Fresh.tsx, src/lib/first-run.ts, upgrade-offer.ts, screens-e2e/.
STILL OPEN, written for the gate: the golden path with a real passkey, a real Gmail inbox and a real phone is his own walk after the install; online card payment, mail open tracking and single sign-on wait for his decision; the full text of his 12:22 and 12:31 messages is no longer in the chat after compaction.

| Line | What | Where in code | Gate id |
|---|---|---|---|
| F1-1 | A new company starts empty: no sample row is ever made for it | docs/cursor-work/server/screens-e2e/up.sh | BL-AWAMFIRST-F1-1 |
| F1-2 | An empty part says what will appear there and offers the first step | src/components/app/FirstState.tsx | BL-AWAMFIRST-F1-2 |
| F1-3 | The first steps stand inside the empty CRM page and each opens the page where it belongs; no card ever opens by itself (his 30 Dec 2026 12:20 word: "YEH WRONG APPROARCH HAI ... JIS SE REALTED HAI WAHAN AYE GA") | src/routes/app.crm.index.tsx | BL-AWAMFIRST-F1-3 |
| F1-4 | No graph that moves by itself and no endless loading on a new company: 96 page checks | docs/cursor-work/server/screens-e2e/press.cjs | BL-AWAMFIRST-F1-4 |
| F1-5 | One press makes one real row, and only the own company sees it | docs/cursor-work/server/screens-e2e/press.cjs | BL-AWAMFIRST-F1-5 |
| F1-6 | At the end of a package an offer with one button, never an error and never a lock sign | src/components/app/UpgradeOffer.tsx | BL-AWAMFIRST-F1-6 |
| F1-7 | The offer names the next package and its price from the one price list | src/lib/upgrade-offer.ts | BL-AWAMFIRST-F1-7 |
| F1-8 | Offer at the 61st person | src/routes/app.admin.members.tsx | BL-AWAMFIRST-F1-8 |
| F1-9 | Offer at the second pipeline, the sixth stage and the fourth form | src/routes/app.crm.setup.tsx | BL-AWAMFIRST-F1-9 |
| F1-10 | Offer at the 51st rule | src/components/app/tools/crm-follow.tsx | BL-AWAMFIRST-F1-10 |
| F1-11 | Client page and invoices open the offer on Business and Business Pro | src/components/app/tools/registry.tsx | BL-AWAMFIRST-F1-11 |
| F1-12 | Only Today is live; Deals, Reports and Forecast say when they were read and have Refresh | src/components/app/crm/Fresh.tsx | BL-AWAMFIRST-F1-12 |
| F1-13 | The sentence about deals that need you opens exactly those deals, each with a button | src/routes/app.crm.index.tsx | BL-AWAMFIRST-F1-13 |
| F1-14 | One way of writing money, and This month, Next month, then the month | src/lib/tool-doors.ts | BL-AWAMFIRST-F1-14 |
| F1-15 | TASK 1 and TASK 2 through the real engine: 33 checks | docs/cursor-work/server/screens-e2e/hard.py | BL-AWAMFIRST-F1-15 |
| F1-16 | TASK 2, 3 and 5 on the real screens at laptop and phone size: 31 checks | docs/cursor-work/server/screens-e2e/hard.cjs | BL-AWAMFIRST-F1-16 |
| F1-17 | Each package draws its own tools only: 19 checks | docs/cursor-work/server/screens-e2e/packages.cjs | BL-AWAMFIRST-F1-17 |

The same lines as a plain list:
F1-1 A new company starts empty: no sample row is ever made for it
F1-2 An empty part says what will appear there and offers the first step
F1-3 The first steps stand inside the empty CRM page, no card opens by itself
F1-4 No graph that moves by itself and no endless loading on a new company: 96 page checks
F1-5 One press makes one real row, and only the own company sees it
F1-6 At the end of a package an offer with one button, never an error and never a lock sign
F1-7 The offer names the next package and its price from the one price list
F1-8 Offer at the 61st person
F1-9 Offer at the second pipeline, the sixth stage and the fourth form
F1-10 Offer at the 51st rule
F1-11 Client page and invoices open the offer on Business and Business Pro
F1-12 Only Today is live; Deals, Reports and Forecast say when they were read and have Refresh
F1-13 The sentence about deals that need you opens exactly those deals, each with a button
F1-14 One way of writing money, and This month, Next month, then the month
F1-15 TASK 1 and TASK 2 through the real engine: 33 checks
F1-16 TASK 2, 3 and 5 on the real screens at laptop and phone size: 31 checks
F1-17 Each package draws its own tools only: 19 checks

LIVE PROOF 30 Dec 2026 12:5x PKT: installed by his paste; on the Max test account no card opens on the dashboard or in the CRM, the five links of the first steps stand in the CRM, the colour box and the file button are drawn on the client page (WIRED: YES / REAL: YES).
