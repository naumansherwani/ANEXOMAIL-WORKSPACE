# RULE 52 = ADVANCE TECHNOLOGY FOR ANEXOMAIL: what runs on the ADMIN DESK (whole rule: docs/claude/RULE-52-ADVANCE-TECHNOLOGY-FOR-ANEXOMAIL.md) (updated 23 Nov 2026 02:3x PKT, his order 02:20)
Rule 52 (unchanged in meaning, extended today): EVERY Desk answer, stream frame and lookup is Desk-signed (Ed25519) and verified by the Desk's OWN Rust WASM kernel in the browser; requests carry the HKDF/HMAC MAC + replay nonce; since D5a-5 a customer lookup reaches a screen only through the kernel's `lookup_view` (fresh 15 s vs the Desk's signed time, this request id, this company, HTTP 200). Any doubt = "Data unavailable", never an old answer.

## What is REALLY running on the Desk today (each line has its proof; nothing here is a wish)
| Layer | Technology | Proof |
|---|---|---|
| Backend | Rust 2024, Tokio, Axum 0.8, own binary `anexomail-desk`, systemd-hardened | live on his server |
| Network | HTTP/3 (quinn + h3) on UDP 4400, TLS 1.3, AES-256-GCM only, X25519MLKEM768 hybrid post-quantum key exchange; WebTransport (QUIC) /wt/bridge | his server H3CHECK OK; browser page still h2 (phase 1a open, browser side) |
| Rule 52 | Ed25519-signed answers + frames, HKDF/HMAC request MAC, replay nonce, Desk-own Rust WASM kernel (verify_answer, verify_frame, lookup_view) | live kernel sha 6dc834aa... = repo build, 23 Nov 02:3x |
| Sessions | Argon2id, constant-time, HttpOnly cookie, DBSC device binding (observe mode) | live; DBSC signed-in proof open |
| Database | PostgreSQL 16, row-level security, role `desk_app` with EXECUTE only, append-only ledgers, SHA-256 hash chains, RFC 6962 Merkle checkpoints, audit-first lookup (AD4b) | his CHECK 21/21 |
| Outside copy | Ed25519-signed checkpoint files on disk AND his Hetzner Storage Box, verified without the database, timer every 10 min | his paste: AUDIT EXPORT OK on both |
| Control Plane | own process UDP 127.0.0.1:4410, signed answers, replay/wrong-key refused | LOOKUP SELFTEST OK |
| Fail-closed (D5a-5) | 6 s deadline, 15 s freshness, circuit breaker, no-store, one unavailable shape, D20 DB-down tests | 62 server + 9 kernel tests; live bundle + kernel = repo |
| Web | React 19, TypeScript, Tailwind 4, Three.js (lazy), Framer Motion, Vite 8, one build for 390/820/1200+ | live bundle desk-C-GRp42D.js |
## Listed for the Desk but NOT yet in code (open gaps, never called green)
- Browser HTTP/3 page load (phase 1a): Alt-Svc is live, Chrome still shows h2.
- ML-DSA + Ed25519 hybrid signatures and OpenPGP PQC on the Desk: not built.
- MoQ stream infrastructure (phase 1n F).
- DBSC enforce mode (observe only today).

## B12 BL-48 KEY TRANSPARENCY + SEALED VAULT: Rule 52 and the technology really in code (30 Nov 2026, his order)
Rule 52 COMBO for this phase: S = RFC 9421 literal signatures (HMAC-SHA-256 everywhere, HMAC-SHA-512 REQUIRED under /desk/v1/vault/, HKDF-SHA-512 key, kernel and server byte-for-byte vector test; the guard refuses a vault call without Signature headers) plus Ed25519 + ML-DSA-65 signed answers and key log head; M = N/A (no mail path); L = OWASP Logging: ledger lines carry ids, counts and closed words only, never a key, PRF output or ciphertext.
| Technology | Where | Proof |
|---|---|---|
| Rust WASM kernel (one kernel) | kernel/src/vault.rs + wire.rs + keylog.rs, 35 cargo tests | live kernel anexomail_desk_kernel_bg-DfpNlRSS.wasm sha 077e9f70a0f5 = repo (his paste) |
| rPGP 0.21.1 pqc + wasm, OpenPGP v6 (RFC 9580 + RFC 9980) | key made in the browser: ML-DSA-65+Ed25519, ML-KEM-768+X25519, signed revocation | real Chromium wasm run, key in 87 ms; not yet used live with his keys |
| AES-256-GCM, HKDF-SHA-256 | seal with the database AAD, one KEK per passkey | cargo + Chromium: open with each key, wrong PRF / AAD / tampered refused |
| WebAuthn L3 PRF (hmac-secret) | desk_vault.ts + passkey.rs (ES256 verify with ring) | real Chromium virtual CTAP2.1 PRF authenticator payloads verified by the server (fixture test) |
| RFC 9421 HMAC-SHA-512 | http_sig.rs, signed.rs guard, kernel wire.rs | vector test both sides |
| HTTP/3 (QUIC) only, TLS 1.3, AES-256-GCM, X25519MLKEM768 | Desk server | live page badge "HTTP/3 QUIC, TLS 1.3, AES-256-GCM, X25519MLKEM768" seen in Chrome 30 Nov |
| PostgreSQL 16 forced RLS, SECURITY DEFINER doors, append-only, hash chain | AD45..AD51 | his CHECK pastes (AD49 13/13, AD50 10/10, AD51 10/10) |
| Merkle key log (RFC 9162 style) + ML-DSA hybrid head | AD45, AD47, kernel key_log_view | his earlier CHECK pastes |
| React 19, TypeScript, Vite 8, Tailwind 4 | DeskVault.tsx, desk_vault.ts (bun 208 pass, tsc clean) | live bundle desk-D9w4lDWJ.js = repo (his paste + my Chrome) |
SQL IN THIS PHASE (B12): AD45 (key directory + key log, 43 selftest facts), AD46 (readable head, 24), AD47 (post-quantum head, 32), AD48 (security@ + no private key guard, 22), AD49 (sealed vault table, 22), AD50 (passkey touch gate, 29), AD51 (publish behind a touch, 15). SEVEN files; all seven installed on his server with CHECK true.
OPEN (never called green): the vault screen has not been seen live (it sits behind his sign-in and needs his two hardware keys), WKD from outside, his signed-in screenshot, DBSC enforce mode, MoQ.
