# C91-BL-AWAMCRMS: AW-CRM-SALES, the sales engine of the CRM (SQL E291)

SIDE: AWAM. Packages: Business, Business Pro, Business Premium, Business Max, each by the package table of SQL E290 (a smaller package never gets a part of a bigger one, and nothing says locked).
His words: 29 Dec 2026 10:00 and 10:02 "YEH LIST SE JODO MATCH KERO CODES HAI KE NAHI EK EK CODE HONA LAZMI HAI VERNA NO COMMIT GATES BOLAY GAY"; 10:18 "EK BHI MOCK DATA NAHI HOGA"; 13:39 "Har feature ko actually chala ke verify karo".

Web search (29 Dec 2026, honest count for the whole CRM and tools work: 3 searches, 4 pages opened, 2 useful: appmaster.io plans and entitlements, stigg.io entitlements; docs.stripe.com and schematichq.com gave no usable text). No new search in this step.
Rule 52 technology: every answer signed Ed25519 AND ML-DSA-65 and checked by the Rust WASM kernel; road WebTransport primary, HTTP/3 fallback; Rust + Tokio + Axum only the engine; SHA-256 AND SHA-512 chained record checked when written; forced row level security with RESTRICTIVE deny; ENABLE ALWAYS walls; DDL guard; drift census; AES-256-GCM for sealed details; one-time links kept only as a hash.

Files of this phase: E291_crm_sales_engine.sql, CHECK_E291.sql, salesx_core.rs, salesx_glue.rs, crmx_core.rs, crmx_glue.rs, livex_core.rs, livex_glue.rs, sales-attack/run.sh, sales-attack/hack.py, crm-code-match.py.

| Line | What | Where in code | Gate id |
|---|---|---|---|
| C91-1 | One timeline of a client: mail, calls, notes, quotes, invoices, support cases, with a filter | server/rust/salesx_core.rs | BL-AWAMCRMS-C91-1 |
| C91-2 | Who looked at a client record is written down | server/rust/salesx_core.rs | BL-AWAMCRMS-C91-2 |
| C91-3 | Inside notes, and a note written without internet arrives later at the time it was written | server/rust/salesx_core.rs | BL-AWAMCRMS-C91-3 |
| C91-4 | Call record | server/rust/salesx_core.rs | BL-AWAMCRMS-C91-4 |
| C91-5 | A lead straight from a mail | server/rust/salesx_core.rs | BL-AWAMCRMS-C91-5 |
| C91-6 | Smart lists of clients | server/rust/salesx_core.rs | BL-AWAMCRMS-C91-6 |
| C91-7 | Tidiness of the data as a number | server/rust/salesx_core.rs | BL-AWAMCRMS-C91-7 |
| C91-8 | A web form for another website, as lines to paste | server/rust/salesx_core.rs | BL-AWAMCRMS-C91-8 |
| C91-9 | Teams whose people take turns for new leads | server/rust/salesx_core.rs | BL-AWAMCRMS-C91-9 |
| C91-10 | Shared address such as sales@, each mail given to one person | server/rust/salesx_core.rs | BL-AWAMCRMS-C91-10 |
| C91-11 | Time limits for deals and support cases, late ones marked | server/rust/salesx_core.rs | BL-AWAMCRMS-C91-11 |
| C91-12 | Alerts inside the app for the manager and the owner | server/rust/salesx_core.rs | BL-AWAMCRMS-C91-12 |
| C91-13 | Quote and contract templates | server/rust/salesx_core.rs | BL-AWAMCRMS-C91-13 |
| C91-14 | Quotes with versions; the total is worked out by the database | server/rust/salesx_core.rs | BL-AWAMCRMS-C91-14 |
| C91-15 | The client signs on his own page; the signed text is bound by its SHA-256 | docs/cursor-work/sql-src/E291_crm_sales_engine.sql | BL-AWAMCRMS-C91-15 |
| C91-16 | Renewal reminders | server/rust/salesx_core.rs | BL-AWAMCRMS-C91-16 |
| C91-17 | Invoices; a payment is written down once and the invoice turns paid; money goes to the company's own bank | server/rust/salesx_core.rs | BL-AWAMCRMS-C91-17 |
| C91-18 | Support cases of a client | server/rust/salesx_core.rs | BL-AWAMCRMS-C91-18 |
| C91-19 | The client's own page by a one-time link kept only as a hash | server/rust/salesx_core.rs | BL-AWAMCRMS-C91-19 |
| C91-20 | Consent of a client before any series of mails, and a stop link that always holds | server/rust/salesx_core.rs | BL-AWAMCRMS-C91-20 |
| C91-21 | Sequences of mails over days | server/rust/salesx_core.rs | BL-AWAMCRMS-C91-21 |
| C91-22 | Campaigns to a smart list | server/rust/salesx_core.rs | BL-AWAMCRMS-C91-22 |
| C91-23 | Points for a lead by the company's own rules | server/rust/salesx_core.rs | BL-AWAMCRMS-C91-23 |
| C91-24 | If this then that rules, with a most per package from the package table | server/rust/salesx_core.rs | BL-AWAMCRMS-C91-24 |
| C91-25 | Numbers of sales, forecast by month, leaders | server/rust/salesx_core.rs | BL-AWAMCRMS-C91-25 |
| C91-26 | Own reports, and the Monday mail of a report | server/rust/salesx_core.rs | BL-AWAMCRMS-C91-26 |
| C91-27 | Company details read from the company's own website, never from a bought list; a public mail service is not a company | server/rust/salesx_core.rs | BL-AWAMCRMS-C91-27 |
| C91-28 | The same person under a second address is found, with a number out of 100 | server/rust/crmx_core.rs | BL-AWAMCRMS-C91-28 |
| C91-29 | The reason under a quiet deal in plain words | server/rust/livex_core.rs | BL-AWAMCRMS-C91-29 |
| C91-30 | The minute clock and the mail sender of the engine | server/rust/salesx_glue.rs | BL-AWAMCRMS-C91-30 |
| C91-31 | Every sales line is chained SHA-256 AND SHA-512 and checked when written | docs/cursor-work/sql-src/E291_crm_sales_engine.sql | BL-AWAMCRMS-C91-31 |
| C91-32 | 61 attacks on the real engine program, all refused | docs/cursor-work/server/sales-attack/hack.py | BL-AWAMCRMS-C91-32 |
| C91-33 | His CRM list matched with the code by a program: 51 in code, 1 waits for his word (single sign-on), 2 are not software | docs/cursor-work/server/crm-code-match.py | BL-AWAMCRMS-C91-33 |

The same lines as a plain list:
C91-1 One timeline of a client: mail, calls, notes, quotes, invoices, support cases, with a filter
C91-2 Who looked at a client record is written down
C91-3 Inside notes, and a note written without internet arrives later at the time it was written
C91-4 Call record
C91-5 A lead straight from a mail
C91-6 Smart lists of clients
C91-7 Tidiness of the data as a number
C91-8 A web form for another website, as lines to paste
C91-9 Teams whose people take turns for new leads
C91-10 Shared address such as sales@, each mail given to one person
C91-11 Time limits for deals and support cases, late ones marked
C91-12 Alerts inside the app for the manager and the owner
C91-13 Quote and contract templates
C91-14 Quotes with versions; the total is worked out by the database
C91-15 The client signs on his own page; the signed text is bound by its SHA-256
C91-16 Renewal reminders
C91-17 Invoices; a payment is written down once and the invoice turns paid; money goes to the company's own bank
C91-18 Support cases of a client
C91-19 The client's own page by a one-time link kept only as a hash
C91-20 Consent of a client before any series of mails, and a stop link that always holds
C91-21 Sequences of mails over days
C91-22 Campaigns to a smart list
C91-23 Points for a lead by the company's own rules
C91-24 If this then that rules, with a most per package from the package table
C91-25 Numbers of sales, forecast by month, leaders
C91-26 Own reports, and the Monday mail of a report
C91-27 Company details read from the company's own website, never from a bought list; a public mail service is not a company
C91-28 The same person under a second address is found, with a number out of 100
C91-29 The reason under a quiet deal in plain words
C91-30 The minute clock and the mail sender of the engine
C91-31 Every sales line is chained SHA-256 AND SHA-512 and checked when written
C91-32 61 attacks on the real engine program, all refused
C91-33 His CRM list matched with the code by a program: 51 in code, 1 waits for his word (single sign-on), 2 are not software
