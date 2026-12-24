# P7.2 AW-DX: Org ka one-click export (plan, written BEFORE code)

SIDE: AWAM. Packages: Business, Business Pro, Business Premium, Business Max (the Org area). Only the company OWNER.
Phase: P7.2 of the AWAM BLUEPRINT IMPLEMENTATION ORDER (tarteeb 2). His 25 Dec 2026 01:38 word: "SHURU KERO CODES. EK EK LINE READ KERO. PLAN BANYA KERO CODES LIKHNE SE PEHLE GATES KO DO CHECK LIST RULES SARAY READ KERO."
Rules read first: tech-first.sh (footer technology word for word, WebTransport-first law), rules-read.py.

## Footer technology this phase follows (the awam promise)
- Road: **WebTransport primary, HTTP/3 fallback** (SQL E275, E276). The ticket call travels the signed `org.` area through the Rust WASM kernel: WebTransport first, signed HTTP/3 only as fallback.
- Every answer: Ed25519 AND ML-DSA-65, HMAC-SHA256, SHA-256 + SHA-512 seal, checked by the kernel in the browser.
- The file: a streaming ZIP. Its bytes come as the browser's download stream over HTTP/3, the same road as the account export (E44) and the P7.1 file download.
- Inside the file: SHA-256 AND SHA-512 per part, and a receipt signed Ed25519 AND ML-DSA-65.
- Data: PostgreSQL 16 row-level security, hash chains (the company chain), the E225 system ledger.
- Engine: Rust + Tokio + Axum. Only the engine, not the road.

## What the Lovable code did (lovable-gold/awam/server/routes/org.ts lines 561-596, the spec) and its loopholes
| # | Lovable | Loophole | Fix |
|---|---|---|---|
| L-a | `.limit(5000)` on every table | A company with more rows got a file that silently missed data and looked complete | Keyset pages over ALL rows (created_at, id); the manifest counts every row |
| L-b | `roleAllows(..., c.founder)` | A founder branch inside an awam door | No founder branch; only the company owner, read in the database |
| L-c | `safe(() => ..., [])` | A failed read became an empty list, so a broken export looked like "no data" | A failed page stops the stream; no receipt is written; the file is visibly incomplete |
| L-d | The ledger line before the data, no hash | Nothing recorded WHAT left the company | A chain line at the ticket AND at the end, with SHA-256 and SHA-512 of the manifest |
| L-e | No brake | An owner's stolen session could pull everything again and again | At most 3 exports per company in an hour and 10 a day; refusals as data |
| L-f | No plan check | Any package with an org row | Only Business and above (package_seat_plan238) |
| L-g | The Bearer token in a fetch | The download had no expiry and no single use | One-time ticket: 32 random bytes, only its SHA-256 and SHA-512 stored, 10 minutes, bound to company and owner, used once |
| L-h | No signature | The owner could not prove the file is genuine | receipt.json signed Ed25519 AND ML-DSA-65 over the manifest hashes |

## Checklist (each line gets its gate id BL-AWAM-DX-n WITH its code; the gate finds it in code)
- DX-1 SQL E277 `org_full_exports277`: append-only, forced RLS, RESTRICTIVE deny, ENABLE ALWAYS walls. State moves only ticket -> streaming -> done or failed.
- DX-2 `org_full_export_ticket277(org, actor)`: owner only, Business and above, brake 3 an hour and 10 a day, ticket stored only as SHA-256 + SHA-512, 10 minutes. Writes a chain line `export.full.ticket`.
- DX-3 `org_full_export_redeem277(ticket)`: used once, not expired. Answers the company and the owner, never the ticket.
- DX-4 `org_full_export_page277(job, kind, after, limit)`: a closed kind list (members, mail_threads, calendar_events, work_tasks, crm_leads, crm_deals), keyset (created_at, id), always `org_id = job's company`, at most 1000 rows a page.
- DX-5 `org_full_export_finish277(job, counts, sha256, sha512, signature)`: signature shape v1.kid.ts.ed.pq, both hashes the right length. Writes a chain line `export.full.done` with both hashes.
- DX-6 `org_full_export_fail277`, census (must be empty), DDL guard, selftest with refusals, install line on the E225 ledger, retry helper for GRANT and REVOKE (rule 6).
- DX-7 Rust `orgexp_core.rs`: pure rules (ticket shape, kinds, file names, JSON line, manifest text, receipt text, plain words), with tests.
- DX-8 Rust `orgexp_glue.rs`: door `org.export.ticket` in the signed `org.` area (WebTransport primary, HTTP/3 fallback through the kernel).
- DX-9 Rust download `GET /org/export/download?t=`: streaming ZIP (export_core ZipStream) with one JSON-lines file per kind, manifest.json (rows, bytes, SHA-256, SHA-512 per file), receipt.json (signed Ed25519 AND ML-DSA-65), README.txt in plain words. A failed page means no receipt and an error.
- DX-10 Installer module `orgexp` (the late_replace middleware pattern of filex), idempotent.
- DX-11 Browser `src/lib/org-export.ts`: ticket through rpc (the kernel road), then the download. Plain error words, never the Bun road.
- DX-12 Bun `/api/org/export` answers 410 moved_to_rust. The Lovable copy stays in lovable-gold for ever.
- DX-13 Endpoint map row RUST-FIRST `org.export.ticket`. The package table shows Business Bun-only 0.

## Order of work
SQL E277 + CHECK, then Rust core + glue + installer, then the browser and the Bun 410, then tests (scratch PostgreSQL, run twice, reverse test, cargo, bun), then the gate ids, then his two lines (SQL, WEB), his paste and my live Chrome. Only then GREEN.
