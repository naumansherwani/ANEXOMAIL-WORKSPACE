# AWAM BUSINESS PACKAGES: WHICH RULE 52 / FOOTER TECHNOLOGY APPLIES WHERE, MATCHED TO THE HUB (his 10 Dec 2026 22:05 PKT word, STANDING)
> **WHO GETS WHICH TECHNOLOGY: the single strict table is docs/claude/AWAM-PACKAGE-TECH-MATRIX-11DEC.md (his order 11 Dec 2026 00:32 PKT). This map keeps the Hub vs awam comparison; for the package split that file wins.**

HIS WORD: THE WHOLE HUB SYSTEM APPLIES TO THE BUSINESS PACKAGES TOO, IN TERMS OF RULE 52 AND THE FOOTER ADVANCE TECHNOLOGY. Founder, awam and Hub code is never mixed: a technology that fits two sides is built twice as a COPY, never as an import. Sources read: RULE-52-ADVANCE-TECHNOLOGY-FOR-ANEXOMAIL.md, RULE-52-TECHNOLOGY-FIT-REPORT-08DEC.md, RULE-52-HMAC-LOCK-09DEC.md, RULE-52-COMBO-LAW-24NOV.md, WEBSITE-PROMISES.md, blueprint AW0..AW6.

STATE words: LIVE = in code and seen on his server; CODE = written, in the awam repo; OPEN = promised, not in code; TARGET = what the Org phase must carry before it can be GREEN. Nothing here is a new claim on any awam screen (footer, sign-in and sign-up words are promises and stay as they are).

| Layer | Hub today (proof) | Awam / Business today | Business target (Org phase and every Business area) |
|---|---|---|---|
| Engine | Rust, Tokio, axum 0.8, own binary | LIVE: anexomail-rust (Pro 51 and 107 Basic endpoints Rust-first); 306 gold endpoints still Bun | Rust twin per endpoint, parity test Rust == Bun, Bun fallback off per package only when its areas are green (Pro keeps it) |
| Browser kernel | Rust WASM kernel verifies Ed25519 AND ML-DSA-65 before any number reaches a screen; "Data unavailable" otherwise | PARTLY: kernel loaded (attachments, chat files, outcomes, live ticks); only hmac_verify exists, NO screen verifies an answer | OPEN = phase P4: every answer verified (HMAC + SHA-2 + Ed25519 + ML-DSA-65) |
| Signing | Hybrid Ed25519 AND ML-DSA-65 (composite, both must verify) on requests and answers | OPEN: awam answers carry no per-answer signature | Org: answers of admin actions (revoke, break-glass grant, policy toggle) signed by both; audit heads signed by both |
| Service calls (S) | RFC 9421 two labels + RFC 9530 digest + 60 s freshness + one-time nonce + key fingerprint binding + WIMSE echo, fail closed | OPEN for awam admin and billing calls | Org write doors (revoke, kill session, toggle, break-glass) become signed calls (copy of the Hub door shape, awam keys) |
| Logging (L) | Hash-chained append-only ledger, failures logged, intent before outcome, never secrets (OWASP) | CODE: org audit + audit/verify exist on Bun (gold), billing ledger hash chained | Org audit in SQL: SHA-256 chain, ENABLE ALWAYS trigger, RFC 9162 Merkle checkpoint + signed head, selftest, sim-twice |
| Hashing | HMAC-SHA-512 only on Vault and Photos doors; SHA-256 everywhere else (HMAC LOCK, decided inside the kernel) | not applied | Same rule copied: SHA-256 on fast doors; SHA-512 only for secrets and pictures (break-glass secret, photos) |
| Transport | HTTP/3 only, TLS 1.3, AES-256-GCM only, X25519MLKEM768 (proved by h3check) | OPEN = promise P2: Caddy HTTP/2 today (K5b not done) | P6: same stack on awam; his openssl proof first |
| Live feed | WebTransport /wt/bridge, signed frames, seq, 12 s stale | OPEN: 30 s poll (honest fallback) | P5: WebTransport primary, 30 s poll stays as honest fallback for EVERY plan |
| Sessions | Passkey, DBSC, fresh hardware touch for urgent actions (NIST 800-63B AAL3 style) | passkey-only sign-in LIVE (no 2FA by his word); DBSC awam OPEN | break-glass grant needs a fresh passkey touch with a stated reason; DBSC on awam later |
| Database | PostgreSQL 16, forced RLS, append-only ledgers, role with EXECUTE only, row-count guards | LIVE: RLS per company, E201 caps, E222 money wall | every Org table: forced RLS per company, ledger append-only, EXECUTE-only role |
| Mailbox | Founder mailbox: mail-auth, DKIM, ClamAV, sealed mail | TARGET AW4: Rust mail-auth, ClamAV, AES-256-GCM / ML-KEM-768 sealed mail, DKIM Ed25519 + RSA, SPF/DKIM/DMARC/ARC trust ring, letter M (RFC 7489) | Business mailboxes (employee mailbox, company domain) built as the founder mailbox moulded; own phase after Org, nothing claimed before |
| Screen safety | strict CSP, Trusted Types | not applied on awam | later, with its own phase; no new claim |
| Real-time voice/chat | MoQ later | OPEN: ANEXOChat "Not available yet" | P11, last |

ORG PHASE (first Business phase) carries: Rust twins for 19 procedures; S (signed write doors), L (audit chain + Merkle head + selftest), kernel-verified answers once P4 exists, fresh passkey touch for break-glass. It is NOT GREEN until WIRED: YES / REAL: YES with his server paste and my live Chrome look.

WEB SEARCH OF THE ORG PHASE (10 Dec 2026): two searches (admin console break-glass, session revoke, tamper-evident audit; NIST SP 800-53 AU-9 / AU-10) returned only result lists, so NO page was read and no sentence is quoted; the rules applied are those the Hub code already enforces (fresh strong authentication for break-glass, append-only chained audit with signed heads, least information). Where it becomes code: the Org checklist ids (BL-AWAM-ORG-n) when the code is written.
