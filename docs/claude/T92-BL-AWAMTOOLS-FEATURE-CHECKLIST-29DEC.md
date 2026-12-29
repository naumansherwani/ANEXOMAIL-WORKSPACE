# T92-BL-AWAMTOOLS: AW-COMPANY-TOOLS, the company tools and the working screens (SQL E292)

SIDE: AWAM. Packages: Business, Business Pro, Business Premium, Business Max, each by the package table of SQL E290 (a smaller package never gets a part of a bigger one, and nothing says locked).
His words: 29 Dec 2026 10:18 "AUDIT KERO ... EK EK WORD KO CODES SE MATCH KERO ... CRM KE LIYE HER GUARDS DEKHO"; 10:45 "JAB BACKEND PURA COMPLETE HOGA DEMO SCREENS KA BACKEND DATA WIRE HOGA ... SCREENS AUR BACKEND MATCH KERNA HI TUMHARA KAAM HAI"; 13:39 "IP allowlist: ghalat IP se login try karo. Expected: block ho, audit log mein entry aaye."

Web search (29 Dec 2026, honest count for the whole CRM and tools work: 3 searches, 4 pages opened, 2 useful: appmaster.io plans and entitlements, stigg.io entitlements; docs.stripe.com and schematichq.com gave no usable text). No new search in this step.
Rule 52 technology: every answer signed Ed25519 AND ML-DSA-65 and checked by the Rust WASM kernel; road WebTransport primary, HTTP/3 fallback; Rust + Tokio + Axum only the engine; SHA-256 AND SHA-512 chained record checked when written; forced row level security with RESTRICTIVE deny; ENABLE ALWAYS walls; DDL guard; drift census; AES-256-GCM for sealed details; one-time links kept only as a hash.

Files of this phase: E292_company_tools.sql, CHECK_E292.sql, toolx_core.rs, toolx_glue.rs, tools-attack/run.sh, tools-attack/hack.py, src/components/app/tools, src/lib/tool-doors.ts.

| Line | What | Where in code | Gate id |
|---|---|---|---|
| T92-1 | Office networks: from another address every door is closed | server/rust/toolx_glue.rs | BL-AWAMTOOLS-T92-1 |
| T92-2 | A refused address is written once into the company's own audit record | docs/cursor-work/sql-src/E292_company_tools.sql | BL-AWAMTOOLS-T92-2 |
| T92-3 | The owner can not lock himself out | docs/cursor-work/sql-src/E292_company_tools.sql | BL-AWAMTOOLS-T92-3 |
| T92-4 | Sealed details: AES-256-GCM in the engine, only the sealed text in the database, every opening written down | docs/cursor-work/sql-src/E292_company_tools.sql | BL-AWAMTOOLS-T92-4 |
| T92-5 | Where the data is, said as it is | server/rust/toolx_core.rs | BL-AWAMTOOLS-T92-5 |
| T92-6 | Own name and logo of the company | server/rust/toolx_core.rs | BL-AWAMTOOLS-T92-6 |
| T92-7 | More than one company under one account | server/rust/toolx_core.rs | BL-AWAMTOOLS-T92-7 |
| T92-8 | Measured uptime, never a promised number | server/rust/toolx_core.rs | BL-AWAMTOOLS-T92-8 |
| T92-9 | Legal hold and keeping time | server/rust/toolx_core.rs | BL-AWAMTOOLS-T92-9 |
| T92-10 | Saved views of deals | server/rust/toolx_core.rs | BL-AWAMTOOLS-T92-10 |
| T92-11 | Reminders and a daily digest | server/rust/toolx_core.rs | BL-AWAMTOOLS-T92-11 |
| T92-12 | One search over deals, contacts, notes and mail | server/rust/toolx_core.rs | BL-AWAMTOOLS-T92-12 |
| T92-13 | Who sees which field | server/rust/toolx_core.rs | BL-AWAMTOOLS-T92-13 |
| T92-14 | Own objects with own fields | server/rust/toolx_core.rs | BL-AWAMTOOLS-T92-14 |
| T92-15 | The command centre of the day | server/rust/toolx_core.rs | BL-AWAMTOOLS-T92-15 |
| T92-16 | The installer tests this core alone, so it pulls its door shapes by path | server/rust/toolx_core.rs | BL-AWAMTOOLS-T92-16 |
| T92-17 | The finished parts go on the screens at install, by his 10:45 word | docs/cursor-work/sql-src/E292_company_tools.sql | BL-AWAMTOOLS-T92-17 |
| T92-18 | Every tool has its working screen, drawn only for a package that has it | src/components/app/tools/registry.tsx | BL-AWAMTOOLS-T92-18 |
| T92-19 | The client page a client opens by his link, also on a phone | src/routes/c.$token.tsx | BL-AWAMTOOLS-T92-19 |
| T92-20 | 77 attacks on the real engine program, all refused | docs/cursor-work/server/tools-attack/hack.py | BL-AWAMTOOLS-T92-20 |

The same lines as a plain list:
T92-1 Office networks: from another address every door is closed
T92-2 A refused address is written once into the company's own audit record
T92-3 The owner can not lock himself out
T92-4 Sealed details: AES-256-GCM in the engine, only the sealed text in the database, every opening written down
T92-5 Where the data is, said as it is
T92-6 Own name and logo of the company
T92-7 More than one company under one account
T92-8 Measured uptime, never a promised number
T92-9 Legal hold and keeping time
T92-10 Saved views of deals
T92-11 Reminders and a daily digest
T92-12 One search over deals, contacts, notes and mail
T92-13 Who sees which field
T92-14 Own objects with own fields
T92-15 The command centre of the day
T92-16 The installer tests this core alone, so it pulls its door shapes by path
T92-17 The finished parts go on the screens at install, by his 10:45 word
T92-18 Every tool has its working screen, drawn only for a package that has it
T92-19 The client page a client opens by his link, also on a phone
T92-20 77 attacks on the real engine program, all refused
