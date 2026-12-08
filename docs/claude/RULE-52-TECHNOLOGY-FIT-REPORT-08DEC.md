# RULE 52 TECHNOLOGY FIT REPORT: WHICH ADVANCE TECHNOLOGY BELONGS WHERE (whole website)

His order, 8 Dec 2026 21:27 PKT: one detailed research report for the WHOLE website (Founder, Awam, Resolution Hub): which Rule 52 advance technology has its biggest impact on which job, and where it will be used. Research only. No code is changed by this report.

Sides: FOUNDER (founder.anexomail.com, Command Center), AWAM (the customer website: mailbox, AnexoChat, packages, billing), HUB (Resolution Hub, commandcenteros.anexomail.com). Founder, Awam and Hub code is never mixed; a technology that fits two sides is built twice as a copy, never as an import.

How to read it: IMPACT = how much the technology changes the job (VERY HIGH, HIGH, MEDIUM, LOW). STATE = what the repo holds today (IN CODE with where, PARTLY, NOT IN CODE). Every NOT IN CODE line is told to him with a reason; nothing here is built until his haan.

## 1. The one-page answer

| # | Technology | Best job | Side | Impact | State |
|---|---|---|---|---|---|
| 1 | RFC 9421 HTTP signatures + IETF WIMSE (letter S) | Every signed API call: Hub doors, Bridge, founder doors, later awam admin and billing calls | All three | VERY HIGH | IN CODE (Hub + Bridge + founder); awam admin calls NOT yet |
| 2 | RFC 9530 Content-Digest | Proof that the body was not changed in flight (uploads, photos, mail send) | All | HIGH | IN CODE (Hub, Bridge) |
| 3 | Hybrid Ed25519 AND ML-DSA-65 (composite, both must verify) | Anything that must stay provable for years: audit heads, Bridge, vault, signed receipts | Founder, Hub; awam receipts later | VERY HIGH | IN CODE (Hub, Bridge, kernel); awam receipts NOT yet |
| 4 | X25519MLKEM768 key exchange + AES-256-GCM | Every TLS and QUIC listener: stops record-now-decrypt-later | All | VERY HIGH | IN CODE founder + Hub; awam = phase K5b, OPEN |
| 5 | HTTP/3 over QUIC only | Hub and founder pages and doors; fast on bad phone networks | Founder, Hub (awam later) | HIGH | IN CODE founder + Hub; awam NOT yet |
| 6 | WebTransport | Live streams: Bridge, mailbox push, AnexoChat delivery and typing, upload progress | All | HIGH | PARTLY (Hub wt.rs Bridge stream, founder live); awam NOT yet |
| 7 | Media over QUIC (MoQ) | AnexoChat live voice rooms and broadcast, later | Awam | MEDIUM now, HIGH later | NOT IN CODE (founder order has it as phase M) |
| 8 | MLS (RFC 9420) + post-quantum cipher suites (IETF draft) | AnexoChat group chats with end-to-end encryption | Awam | HIGH if he wants true end to end | NOT IN CODE |
| 9 | DBSC (Device Bound Session Credentials) | Stops stolen session cookies on every sign-in | All | VERY HIGH | IN CODE founder (K7, observe mode) and Hub; awam NOT yet |
| 10 | WebAuthn passkeys + PRF extension | Passwordless sign-in; PRF gives a key that never leaves the device | All | VERY HIGH | IN CODE (passkeys all sides, PRF in founder files); PRF as a mailbox key NOT yet |
| 11 | ECH (Encrypted Client Hello, RFC 9848 + RFC 9849) | Hides which of his hostnames a visitor opens | All public names | MEDIUM | NOT IN CODE (one stray mention only) |
| 12 | DMARC revised standard RFC 9989 (letter M) | Awam domain checks, Hub deliverability and mail guard, customer onboarding | Awam, Hub | HIGH | PARTLY (checks exist; RFC 9989 tags NOT yet) |
| 13 | MTA-STS, TLS-RPT, DANE | Mail transport safety for sent and received mail | Awam, founder mail | HIGH | IN CODE (checks and wiring) |
| 14 | DKIM2 drafts | Next mail signing, per hop | Awam, founder mail | MEDIUM, wait | DESIGN ONLY (DKIM2-ANEXOMAIL-BUILDS-IT-17NOV.md, his decision: no work yet) |
| 15 | RFC 9162 Merkle logs + signed tree heads + off-database copy | Tamper-evident audit: Bridge, ledger, vault | Founder, Hub | VERY HIGH | IN CODE (E210, E211, AD53, AD54) |
| 16 | OWASP Logging (letter L) | What is logged, never secrets, intent before outcome | All | HIGH | IN CODE as the rule of every phase |
| 17 | HMAC-SHA512 inner shield (HKDF info http-sig-9421-512) | Second inner signature on the most private doors (vault, photos) | Hub (founder copy) | HIGH | IN CODE (vault, photos) |
| 18 | CSP + Trusted Types | Stops script injection in every screen | All | HIGH | IN CODE (Hub strict CSP; Trusted Types in 9 files) |
| 19 | WebGPU + Three.js | Orb, Bridge map, AnexoChat cinematic look | Founder, awam chat | MEDIUM (look, not security) | IN CODE (58 files); UI law applies |
| 20 | WebCodecs | AnexoChat voice message recording and playback, photo pipeline | Awam, Hub photo | MEDIUM | PARTLY (2 files); photo uses canvas today |
| 21 | OpenPGP post-quantum (RFC 9980) | Optional PGP for customers who want it | Awam, founder mail | LOW to MEDIUM | NOT IN CODE (one mention) |
| 22 | JMAP | Modern mailbox sync, instead of IMAP | Awam | MEDIUM | NOT IN CODE (2 mentions) |
| 23 | NIST backup signatures (SLH-DSA, FN-DSA) | A second, different maths family for the yearly log archive | Founder, Hub | LOW now | NOT IN CODE |
| 24 | Compression Dictionary Transport | Smaller page updates on every deploy (the Hub bundle is about 940 kB) | All | MEDIUM | NOT IN CODE |
| 25 | Web Bot Auth style signed agents | Not needed now | none | LOW | NOT APPLIED |

## 2. Technology by technology: where it fits and why

### 2.1 RFC 9421 + WIMSE (S): the signed request
What it is: every request and answer carries a signature over chosen parts (method, path, body digest, time, one-time nonce). WIMSE adds the rule that the answer echoes the nonce and that a retry is a new signature.
Best fit: the doors that move money, secrets or staff actions. Hub doors and the Bridge already use it (checklists D2, D3, F2, F3; Hub kernel signs, server verifies). Founder doors use it for the Bridge.
Where next: AWAM admin and billing calls (plan change, refund, package change), and the signed answer on every Hub case action. Reason: it replaces the banned callback style with a signed request and signed answer, so a leaked URL alone does nothing.
Risk: clock drift (freshness window must stay 60 s created, 5 s future).
Decision: awam use waits for the awam phase list; copy of the Hub code, never an import.

### 2.2 RFC 9530 Content-Digest
Proves the body is the body. Already in the Hub and Bridge. Best next use: mail send and attachment upload (awam), where a changed body would be a silent loss. Impact HIGH, small code because the digest helper exists.

### 2.3 Hybrid Ed25519 AND ML-DSA-65 composite
Rule: valid only if BOTH verify (IETF LAMPS composite style, id-MLDSA65-Ed25519-SHA512). Quantum-safe today, classical-safe if ML-DSA ever breaks.
Best fit: things that must stay provable for years: Bridge records, signed tree heads, the vault, passkey ceremonies in the Hub. In code through the fips204 crate (Rust) and the Hub kernel (browser, WASM).
Where next: awam signed receipts (invoice, plan change), exported audit files. Not for chat messages (too large per message).
Risk: signature size (about 3.3 kB for ML-DSA-65): fine for records, wrong for every packet.

### 2.4 X25519MLKEM768 + AES-256-GCM
Stops record-now-decrypt-later. In code: founder and Hub listeners (rustls with post-quantum, fips203 present). Awam: the awam side still runs on its own plan (K5b); this is the biggest open item of this table because the awam site carries the most customer mail. Impact VERY HIGH, effort MEDIUM (it is a listener change plus his one install and a proof from his openssl line, as promised on the website TLS promise P2).

### 2.5 HTTP/3 only
Fast on a phone that changes network, no head-of-line blocking. Hub and founder are HTTP/3 only by his law. Awam: planned with the K5 line. Known small open item: the Hub page still shows h2 in Chrome for the first load (open item A in his blueprint).

### 2.6 WebTransport
Best fit: server pushes that must arrive in order and fast: Bridge live crossing (Hub wt.rs), mailbox new-mail push, AnexoChat delivery ticks, typing, upload progress. Browser support in 2026: Chromium, Firefox, and Safari from iOS 26.4 (source: MoQ intro article, stored copy 14 Nov 2026). So a plain web app can use it on every phone now.
NOT APPLIED (told to him): the Hub profile photo fetch. A one-shot 30 kB request and answer is already signed by the kernel on the same QUIC connection; a stream adds sequence numbers and a heartbeat for no gain. His haan needed to change this.
Where it does earn its place: AnexoChat (many small ordered messages) and mailbox push (replaces the SSE fallback).

### 2.7 Media over QUIC (MoQ)
Status in Dec 2026: IETF draft still moving (the 2026 article cites draft-ietf-moq-transport-17; the draft list shows later numbers). Eleven vendors showed interop at NAB 2026. Library of note: the Rust moq-rs stack, which matches his Rust backend. The same article advises WebRTC for small rooms and MoQ only for sub-second at large scale with a relay you run.
Best fit for Anexomail: AnexoChat live voice rooms and one-to-many broadcast later (the cinematic voice blueprint). Not for voice messages (recorded clips are plain files).
Decision: stays phase M in his order; no code now. Risk: draft changes between versions, young relay tooling.

### 2.8 MLS (RFC 9420) and post-quantum MLS
Status: IETF draft draft-ietf-mls-pq-ciphersuites (revision 06, July 2026) defines post-quantum suites.
Best fit: AnexoChat GROUP chats where the company should not read content. Trade-off he must decide: end-to-end means the server can no longer scan chat for viruses or search it; mail does not change.
Decision: NOT APPLIED, TOLD TO HIM. Needs his word on end-to-end for chat.

### 2.9 DBSC
Status: generally available in Chrome 146 on Windows; macOS announced for a later Chrome; the Google page says nothing about other browsers. The key lives in TPM or Secure Enclave and cannot be exported; each session gets its own key, short-lived cookies are issued only after proof.
Best fit: the sign-in of all three sides, since a stolen cookie becomes useless. In code on the founder side (K7, observe mode ON) and the Hub (his devices page, "Stop requiring device-bound session" button).
Where next: awam customer sessions (largest number of users, mostly Windows Chrome). Fallback must stay for browsers without it (passkey re-touch).
Risk: his own note: the Hub already refused Unlock while the rule was on; the owner needs the stop button path (exists).

### 2.10 Passkeys + PRF extension
Passkeys are the only sign-in (awam passkey-only, no 2FA by his word). The PRF extension lets a passkey produce a secret key on the device without a password.
Best fit beyond sign-in: unlock the Hub vault, and later a mailbox key that never leaves the device. In code: passkey on all sides; PRF appears in founder files. A mailbox key from PRF is NOT in code (idea for the founder mailbox phase Q).

### 2.11 ECH (Encrypted Client Hello)
RFC 9848 (DNS bootstrapping, the "ech" parameter in the HTTPS DNS record) and RFC 9849 (the TLS part), March 2026.
What it does for him: a network watcher no longer sees WHICH of his names a visitor opens (founder host versus Hub host versus awam).
What it needs: the front that ends TLS must hold the ECH keys and every IP of that name must serve them; his own DNS (Namecheap or his Rust DNS) publishes the record; mixed records are discouraged because they allow downgrade.
Already tracked: the Hub feature list (admin-desk/gates/DESK-FEATURES.json, id QUIC-ech) holds ECH as OPEN until rustls server-side ECH is stable (deadline 10 Jan 2027); the same file holds QUIC-moq (MoQ, 31 Jan 2027) and QUIC-v2 (QUIC version 2, RFC 9369, 10 Jan 2027). Decision: NOT APPLIED, TOLD TO HIM; first check that the front (Caddy or his Rust listener) supports the server side. Impact MEDIUM: privacy of the hostnames, not of content.

### 2.12 DMARC revised standard, RFC 9989 (letter M)
Status: Proposed Standard (May 2026), replaces RFC 7489. Per the source read: tree walk instead of the Public Suffix List; psd tag; tags pct, rf, ri REMOVED; testing mode t=y or t=n replaces the old pct use. (The np tag was not confirmed on the page I read, so it is not claimed here.)
Best fit: AWAM customer domain onboarding and the Hub Deliverability and Mail Guard screens, which today explain DMARC in the old words. Impact HIGH because customer mail acceptance depends on it.
Gap (honest): the repo has DMARC checks and wording (deliverability and mail guard files) but no line yet for RFC 9989 semantics. Proposed next step: update the checker and the plain words (Zendesk-class wording) to RFC 9989; one phase, text and checker only.

### 2.13 MTA-STS, TLS-RPT, DANE
Transport safety for sent and received mail. Present in code and in the Hub mail guard. Keep as is. Next: show the TLS-RPT reports in the Hub Deliverability page as a failure list (the way delivery logs are shown).

### 2.14 DKIM2
Drafts only. His decision stands (DKIM2-ANEXOMAIL-BUILDS-IT-17NOV.md): no work until the standard settles.

### 2.15 RFC 9162 Merkle logs, signed heads, copy outside the database
The strongest tamper-proof pattern in the repo. In code: E210 (founder Bridge audit), E211 (head copy + consistency proof), AD53 and AD54 (Hub). Next best use: the same pattern for the awam admin audit (who changed a plan) and for the vault.
Open: Hub head-signing worker and census (D4), noted in his blueprint.

### 2.16 OWASP Logging (L), 2.17 HMAC-SHA512 shield
L is in every phase line. The SHA-512 shield sits on the vault and (since commit 4b6c30287) the photo doors, same vector in server and kernel. Best next use: any Hub door that returns staff personal data (staff list, customer notes).

### 2.18 CSP + Trusted Types
Hub CSP is strict (`img-src 'self' data:`). Photos therefore use data: addresses, never blob:. Trusted Types is already present in 9 files; extend the same lock to awam mail HTML rendering (ammonia is in the founder crate list for the mail body), where script injection risk is highest.

### 2.19 WebGPU + Three.js; 2.20 WebCodecs
Look and media, not security. UI law: founder orb and BridgeMap are never edited without his demo and haan. WebCodecs best fit: AnexoChat voice message encode (Opus) with less battery use than a canvas or MediaRecorder path; photos in the Hub use the canvas re-encode (WebP and JPEG, 512 and 96 px), which is enough.

### 2.21 OpenPGP PQC (RFC 9980), 2.22 JMAP
Both optional for customers. PGP only if business customers ask for it. JMAP is a cleaner mailbox sync than IMAP and would suit the new awam mailbox UI, but IMAP clients are still what customers use today: LOW priority until after the 16 Dec awam deadline.

### 2.23 NIST backup signatures, 2.24 Compression Dictionary Transport, 2.25 Web Bot Auth
23: keep a hash-based signature (SLH-DSA) in mind for the yearly archive signature; no work now. 24: the Hub script is about 940 kB (gzip 279 kB); dictionary compression would cut each update to a small delta; MEDIUM. 25: not applicable.

## 3. By job (answer to "kis kaam pe kaunsi technology")

| Job | Best technologies |
|---|---|
| Sign in and keep the session | Passkeys + PRF, DBSC, RFC 9421 signed doors |
| Staff actions in the Hub (cases, escalations, photos, vault) | RFC 9421 + WIMSE, hybrid signatures, HMAC-SHA512 shield, Merkle audit, strict CSP |
| Bridge between Founder and Hub | HTTP/3, WebTransport stream, hybrid signatures, RFC 9162 heads, off-database copy |
| Customer mail (awam) | X25519MLKEM768 on TLS, MTA-STS, TLS-RPT, DANE, DMARC RFC 9989, later DKIM2 |
| Mail body safety | Trusted Types, ammonia sanitiser, ClamAV, Content-Digest on attachments |
| AnexoChat | WebTransport now, MoQ for live voice later, MLS only if end-to-end is chosen, WebCodecs for voice messages |
| Billing and plan changes (awam) | RFC 9421 signed calls, hybrid signed receipts, Merkle audit |
| Privacy of the network path | ECH, HTTP/3 and QUIC, post-quantum key exchange |
| Page speed on phones | HTTP/3, compression dictionaries |

## 4. Priority order proposed (his word decides)

1. Awam X25519MLKEM768 + AES-256 listener (K5b): biggest customer impact, already planned.
2. DBSC for awam sessions with passkey fallback.
3. DMARC RFC 9989 update in the checker and the Hub words (text and checker only).
4. RFC 9421 + hybrid signed receipts and Merkle audit for awam admin and billing.
5. WebTransport for mailbox push and AnexoChat delivery.
6. Trusted Types on the awam mail body viewer.
7. ECH after checking the front supports it.
8. Compression dictionaries.
9. MoQ (phase M), MLS (only on his word about end-to-end), PQC OpenPGP, JMAP: later.

## 5. NOT APPLIED, TOLD TO HIM (honest list)
WebTransport for the photo fetch; ECH; MoQ; MLS and PQ MLS; Compression Dictionary Transport; OpenPGP PQC; JMAP; NIST backup signatures; DMARC RFC 9989 wording; awam use of RFC 9421, hybrid signatures and DBSC. Each needs his haan; none is built by this report.

## 6. Sources read (Dec 2026)
- Google Security Blog, device bound session credentials: generally available on Chrome 146 for Windows; macOS later; hardware-bound key, short-lived cookies.
- RFC 9848 (ech in DNS SVCB and HTTPS records), rfc-editor.org: server operator rules, privacy limits.
- Red Sift note on RFC 9989 (DMARC): Proposed Standard, tree walk, psd, removed tags, t testing tag.
- dev.to "Media over QUIC in 2026": WebTransport in Safari and iOS 26.4, moq-rs, draft maturity, WebRTC advice for small rooms.
- Search listings only (titles read, pages not opened): draft-ietf-mls-pq-ciphersuites-06; draft-ietf-moq-transport later revisions; NIST post-quantum signature items (SP 800-230, SLH-DSA, FN-DSA); RFC 9849; DKIM2 drafts.
- Repo: docs/claude/RULE-52-COMBO-LAW-24NOV.md, Cargo.toml of the founder and Hub servers, ANEXOCHAT-CINEMATIC-VOICE-BLUEPRINT.md, AWAM-PACKAGES-PROPOSAL-07NOV.md, TECH-LAW-GATE.json.
Limits of this report: the search-listing items above were not opened page by page, so their status lines are marked as listings; no number here is a promise of delivery date.

RULE 52 COMBO: S=yes M=N/A L=yes. TECH-LAW CHECKED.
