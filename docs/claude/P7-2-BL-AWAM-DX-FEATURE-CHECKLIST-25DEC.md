# P7.2 AW-DX Org full export: feature checklist (25 Dec 2026)

Side: AWAM. Business, Business Pro, Business Premium, Business Max (Basic and Pro never, packages table E277). Road: WebTransport primary, HTTP/3 fallback; Rust + Tokio + Axum only the engine.

- DX-1 (gate id BL-AWAM-DX-1) SQL E277 `org_full_exports277`: append-only, forced RLS, RESTRICTIVE deny, ENABLE ALWAYS walls. State moves only ticket -> streaming -> done or failed.
- DX-2 (gate id BL-AWAM-DX-2) `org_full_export_ticket277(org, actor)`: owner only, Business and above, brake 3 an hour and 10 a day, ticket stored only as SHA-256 + SHA-512, 10 minutes. Writes a chain line `export.full.ticket`.
- DX-3 (gate id BL-AWAM-DX-3) `org_full_export_redeem277(ticket)`: used once, not expired. Answers the company and the owner, never the ticket.
- DX-4 (gate id BL-AWAM-DX-4) `org_full_export_page277(job, kind, after, limit)`: a closed kind list (members, mail_threads, calendar_events, work_tasks, crm_leads, crm_deals), keyset (created_at, id), always `org_id = job's company`, at most 1000 rows a page.
- DX-5 (gate id BL-AWAM-DX-5) `org_full_export_finish277(job, counts, sha256, sha512, signature)`: signature shape v1.kid.ts.ed.pq, both hashes the right length. Writes a chain line `export.full.done` with both hashes.
- DX-6 (gate id BL-AWAM-DX-6) `org_full_export_fail277`, census (must be empty), DDL guard, selftest with refusals, install line on the E225 ledger, retry helper for GRANT and REVOKE (rule 6).
- DX-7 (gate id BL-AWAM-DX-7) Rust `orgexp_core.rs`: pure rules (ticket shape, kinds, file names, JSON line, manifest text, receipt text, plain words), with tests.
- DX-8 (gate id BL-AWAM-DX-8) Rust `orgexp_glue.rs`: door `org.export.ticket` in the signed `org.` area (WebTransport primary, HTTP/3 fallback through the kernel).
- DX-9 (gate id BL-AWAM-DX-9) Rust download `GET /org/export/download?t=`: streaming ZIP (export_core ZipStream) with one JSON-lines file per kind, manifest.json (rows, bytes, SHA-256, SHA-512 per file), receipt.json (signed Ed25519 AND ML-DSA-65), README.txt in plain words. A failed page means no receipt and an error.
- DX-10 (gate id BL-AWAM-DX-10) Installer module `orgexp` (the late_replace middleware pattern of filex), idempotent.
- DX-11 (gate id BL-AWAM-DX-11) Browser `src/lib/org-export.ts`: ticket through rpc (the kernel road), then the download. Plain error words, never the Bun road.
- DX-12 (gate id BL-AWAM-DX-12) Bun `/api/org/export` answers 410 moved_to_rust. The Lovable copy stays in lovable-gold for ever.
- DX-13 (gate id BL-AWAM-DX-13) Endpoint map row RUST-FIRST `org.export.ticket`. The package table shows Business Bun-only 0.

## Files of this phase (the gate finds each one named here)
- SQL: docs/cursor-work/sql/E277_org_full_export.sql and docs/cursor-work/sql/CHECK_E277.sql
- Engine: server/rust/orgexp_core.rs and server/rust/orgexp_glue.rs
- Browser: src/lib/org-export.ts (test src/lib/org-export.test.ts)

## Web search (25 Dec 2026)
- Google Vault export page: export files live 15 days, export needs its own right, at most 20 running exports per organisation, a long export stops with partial results. Applied: owner-only right, brake per package from the packages table, a 10 minute ticket window, and never a silent partial file (a failure marks the job failed and gives no receipt).

## Rule 52 advance technology
- WebTransport primary, HTTP/3 fallback (E275, E276); signed org. answers with Ed25519 AND ML-DSA-65 plus HMAC checked by the Rust WASM kernel; SHA-256 AND SHA-512 per file and per ledger line; RFC 9162 style signed heads; forced RLS, RESTRICTIVE deny, ENABLE ALWAYS guards, DDL guard.
