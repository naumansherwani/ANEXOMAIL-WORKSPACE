# Support access (SIDE: AWAM screens + RESOLUTION HUB staff side, code never mixed) — feature checklist
His 29 Dec 2026 04:15 decisions (docs/claude/CHAIRMAN-DECISIONS-AND-MAIL-CONTENT-LAW-29DEC.md). Road WebTransport primary, HTTP/3 fallback; Rust + Tokio + Axum only the engine.
Packages: Business Pro, Business Premium, Business Max only. State today: SA-1 and SA-9 ok; the engine layer of SA-3 is in code; the rest planned.

| No. | Line | Where it will be | Gate id | State |
|---|---|---|---|---|
| SA-1 | The three package cards say it, without Coming soon (his 29 Dec 04:49 word) | src/lib/plans.ts | BL-AWAM-SA-1 | ok |
| SA-2 | Mail content never opened on our server: the "content" scope retired in the database and the engine | new E-file + server/rust/consentx_core.rs | BL-AWAM-SA-2 | in code, installed 30 Dec 2026 (SQL E290, every support access CHECK row OK) |
| SA-3 | Package rule in the database: only Business Pro, Premium, Max may receive a request | new E-file (first layer already in code 29 Dec 04:3x: server/rust/consentx_core.rs plan_allows refuses every other plan at the engine) | BL-AWAM-SA-3 | in code (engine and database), installed 30 Dec 2026 (SQL E290, every support access CHECK row OK) |
| SA-4 | One mail or one case per grant, ends by itself | new E-file | BL-AWAM-SA-4 | in code, installed 30 Dec 2026 (SQL E290, every support access CHECK row OK) |
| SA-5 | Signed receipt (Ed25519 AND ML-DSA-65, SHA-256 AND SHA-512 chain) for every yes and every look, checked by the browser kernel | engine + kernel | BL-AWAM-SA-5 | signed receipts in code, installed 30 Dec 2026 (SQL E290, every support access CHECK row OK) |
| SA-6 | The admin gets an email the moment a request comes | engine mail | BL-AWAM-SA-6 | in code, installed 30 Dec 2026 (SQL E290, every support access CHECK row OK) |
| SA-7 | Staff side in the Resolution Hub (request, see only what was granted) | Hub code | BL-AWAM-SA-7 | planned |
| SA-8 | Customer screen place in the menu (his look at a demo first, UI law) | awam route | BL-AWAM-SA-8 | in code (Org, tab Support access), installed 30 Dec 2026 (SQL E290, every support access CHECK row OK) |
| SA-9 | Web search: Microsoft Customer Lockbox, Google Access Approvals, Atlassian access grants (read 29 Dec 03:2x) | this file | BL-AWAM-SA-9 | ok |
| SA-10 | Hacker attacks on every door before GREEN | k113-attack | BL-AWAM-SA-10 | database and engine attacks refused, installed 30 Dec 2026 (SQL E290, every support access CHECK row OK) |
| SA-11 | Lens: the admin sees exactly what support will see before the yes | after his yes on demo V4 | BL-AWAM-SA-11 | planned |
| SA-12 | Second yes for the most sensitive cases (Business Premium and Max) | after his yes on demo V4 | BL-AWAM-SA-12 | planned |
| SA-13 | 15 more minutes is a new yes; support is cut off the same second when ended | after his yes on demo V4 | BL-AWAM-SA-13 | planned |
| SA-14 | Mail body sealed at rest so nobody on our server can read it (his 30 Dec 11:33 word: built now, in its turn; footer technology, the user sees the lock, rules in SQL, guidelines on the page in professional language) | engine that receives the mail, browser kernel, new E-file for the rules | BL-AWAM-SA-14 | planned |
| SA-15 | Receipts an auditor can check without us, and a board statement | after his yes on demo V4 | BL-AWAM-SA-15 | planned |

## Technology per line (his 29 Dec 04:53 word: FOOTER TECHNOLOGY KAUN SI LAGAY GI AUR RULE 52 KAUN SI LAGAY GI)
Footer technology on every line: WebTransport primary, HTTP/3 fallback; every answer signed Ed25519 AND ML-DSA-65 and checked by the Rust WASM kernel; Rust + Tokio + Axum engine; SHA-256 AND SHA-512 chain; PostgreSQL row-level security.

| Line | Rule 52 technology |
|---|---|
| SA-1 | none (words) |
| SA-2 | RESTRICTIVE deny, DDL guard |
| SA-3 | rule as data, ladder check |
| SA-4 | one-time nonce, pg_advisory lock |
| SA-5 | RFC 9421 + RFC 9162 receipts |
| SA-6 | DMARC RFC 9989, MTA-STS |
| SA-7 | WIMSE identity between our programs |
| SA-8 | kernel check before any draw |
| SA-9 | none (reading) |
| SA-10 | attack receipt sealed to the code |
| SA-11 | field list signed with the grant |
| SA-12 | WebAuthn passkey, two people |
| SA-13 | revocation heads, live WebTransport event |
| SA-14 | AES-256-GCM, HKDF-SHA512, OpenPGP PQC RFC 9980 |
| SA-15 | RFC 9162 inclusion proof, offline check |
