# B12 founder Security folder: his whole list, line by line (his 1 Dec 03:11 order)
Status words: BUILT = in repo code and tested on scratch; GREEN = proven on his server; OPEN = not built. Nothing here is GREEN until his install paste + my live Chrome look (WIRED: YES / REAL: YES / TECH-LAW CHECKED).

| # | His line | State | Proof / gate id |
|---|----------|-------|-----------------|
| 1 | New locked Security folder in the founder command center (vault card, key log, seal/open) behind founder sign-in | BUILT, NOT installed | FounderVault.tsx + FounderKeyLog.tsx in App.tsx security view; FV-13 |
| 2 | Open = fresh passkey touch; 5 min auto-lock; lock on hide and close | BUILT (browser), NOT installed | FounderVault.tsx visibilitychange + pagehide + 5 min timer |
| 3 | Lock enforced on the SERVER | GREEN (SQL E203 on his server, 5 min server lock) | FV-12 |
| 4 | Sealed key stays, only ciphertext moves | BUILT (put/open doors + E203 ciphertext + hash chain) | FV-1..FV-4 |
| 5 | Passkeys re-registered on the founder domain | OPEN: needs his hands after install (FV4b/FV6); rpId = founder host | FV-6 |
| 6 | User verification required (fingerprint-only is a phone setting) | BUILT (client userVerification required + server rejects missing UV flag) | vault_wa.rs pk_no_verification |
| 7 | Recovery: 2-of-3 passkeys, email only starts 72 h time-lock, hourly alerts, one-click cancel, never opens vault | OPEN: NOT BUILT, no code anywhere (FV7) | FV-14 |
| 8 | Hybrid: ML-DSA-65 + Ed25519 key log | BUILT (kernel keylog@1 0.23.0, server keylog.rs), NOT installed | FV-13 |
| 9 | ML-KEM-768 + X25519 in key, AES-256-GCM + HKDF-SHA-256 seal | BUILT as byte-identical carbon copy of the Desk core (vault-match 11 Rust + 7 TS); real-data run owed after install | FV-10 |
| 10 | RFC 9421 HMAC-SHA-512 signed doors | OPEN, HONEST GAP: founder doors sign HMAC-SHA256 over method/path/ts/body-hash (api.ts writeHeaders, sign.rs). SHA-512 and literal RFC 9421 headers are not there. | FV-15 |
| 11 | WebTransport / HTTP/3 | api.ts routes founder calls through the kernel; vault and keys doors not yet shown live | FV-16 (check at live look) |
| 12 | OS not connected to the vault via Bridge; only the public certificate goes to the OS key log by his hand | BUILT: no Bridge code; publish door writes the founder key log only | FV-13 |
| 13 | One server line only | DONE: founder-install.sh | rule 75 |
| 14 | Research + plan in blueprint before the move | DONE (D6-B12 research lists, plan docs) | FV-1 |
| 15 | Desk vault removal | SUPERSEDED by his later order: Desk code is NOT deleted, carbon copy keeps it matched | FV-5 |
| 16 | Founder Mail/QUIC heartbeat (FH) | OPEN, not built | FH-1 |
| 17 | WKD public key route | OPEN: needs his read-only Caddy paste first | FV-17 |

## LIVE STATE (1 Dec 2026, no clock time)
Installed on his server (2 pastes OK). My Chrome look: Security folder shows vault card + Company keys card, keys/state over h3. Not yet: his two passkeys, key make + publish, 390/820 screenshots, rows 5, 7, 10, 16, 17.

## STATUS UPDATE (1 Dec 2026, after install + frame fix 4dc09a74)
BUILT + ON HIS SERVER: Security folder (vault card + Company keys), server lock E203, UV required, key log ML-DSA-65 + Ed25519, no Bridge, plan in blueprint.
BUILT, NOT YET PROVEN LIVE: touch + 5 min auto-lock, ML-KEM/AES seal, vault doors over h3, frame fix (install pending).
NOT BUILT: recovery, SHA-512 RFC 9421 doors, WKD, FH heartbeat, ciphertext move, his passkeys on the founder domain.

## STRICT ORDER (never skipped, one step closes with proof before the next)
1. His install (frame fix) -> my live Chrome look at the frame (border + glass computed style) + his 390/820/1200 screenshots.
2. FV4b/FV6 his hands: two passkeys on the founder domain, make key, seal, publish -> my live look: touch, auto-lock 5 min + hide, key log entry verified, vault doors on h3. Closes FV-16 and rows 2, 5, 9.
3. FV-15 RFC 9421 HMAC-SHA-512 doors (every founder door, one signing form; research line in blueprint first, then CURRENT.md, code, tests, gate, his ONE install, live look). Before recovery, so recovery is built on the final signing.
4. FV-14 recovery (FV7): research line + plan in blueprint, SQL (schema-first), Rust doors, kernel, UI; 2-of-3 passkeys, 72 h time-lock, hourly alerts, one-click cancel, never opens the vault; his third passkey (safe). His install, live look.
5. FV-17 WKD route: after his read-only Caddy paste (server-first law).
6. FH-1 founder heartbeat (gate fail_after 6 Dec).
7. Ciphertext move from the Desk: needs his decision, because the passkeys differ per domain, the Desk key cannot be opened with founder passkeys; default = a new key on the founder side.
