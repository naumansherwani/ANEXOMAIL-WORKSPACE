# Support access (SIDE: AWAM screens + RESOLUTION HUB staff side, code never mixed) — feature checklist
His 29 Dec 2026 04:15 decisions (docs/claude/CHAIRMAN-DECISIONS-AND-MAIL-CONTENT-LAW-29DEC.md). Road WebTransport primary, HTTP/3 fallback; Rust + Tokio + Axum only the engine.
Packages: Business Pro, Business Premium, Business Max only. State today: SA-1 and SA-9 ok; the engine layer of SA-3 is in code; the rest planned.

| No. | Line | Where it will be | Gate id | State |
|---|---|---|---|---|
| SA-1 | The three package cards say it (Coming soon until it is live) | src/lib/plans.ts | BL-AWAM-SA-1 | ok |
| SA-2 | Mail content never opened on our server: the "content" scope retired in the database and the engine | new E-file + server/rust/consentx_core.rs | BL-AWAM-SA-2 | planned |
| SA-3 | Package rule in the database: only Business Pro, Premium, Max may receive a request | new E-file (first layer already in code 29 Dec 04:3x: server/rust/consentx_core.rs plan_allows refuses every other plan at the engine) | BL-AWAM-SA-3 | planned |
| SA-4 | One mail or one case per grant, ends by itself | new E-file | BL-AWAM-SA-4 | planned |
| SA-5 | Signed receipt (Ed25519 AND ML-DSA-65, SHA-256 AND SHA-512 chain) for every yes and every look, checked by the browser kernel | engine + kernel | BL-AWAM-SA-5 | planned |
| SA-6 | The admin gets an email the moment a request comes | engine mail | BL-AWAM-SA-6 | planned |
| SA-7 | Staff side in the Resolution Hub (request, see only what was granted) | Hub code | BL-AWAM-SA-7 | planned |
| SA-8 | Customer screen place in the menu (his look at a demo first, UI law) | awam route | BL-AWAM-SA-8 | planned |
| SA-9 | Web search: Microsoft Customer Lockbox, Google Access Approvals, Atlassian access grants (read 29 Dec 03:2x) | this file | BL-AWAM-SA-9 | ok |
| SA-10 | Hacker attacks on every door before GREEN | k113-attack | BL-AWAM-SA-10 | planned |
