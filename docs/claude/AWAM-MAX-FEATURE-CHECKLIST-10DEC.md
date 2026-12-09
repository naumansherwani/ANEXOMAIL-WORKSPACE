# AWAM BUSINESS MAX FEATURE CHECKLIST (10 Dec 2026). Phase name MX is a proposal; only he names phases. Docs and demo only, no site code yet.
Universal Law: every line is converted into advance CODE; the gate looks INTO the code for each line (ids BL-AWAM-MX-n, reserved, added with the code); web-search lines and Rule 52 technology are part of the same list. Awam and founder and Hub code are never mixed (copy by manifest, never import).
Rule 52 combo for the whole phase: S = yes (Ed25519 AND ML-DSA-65 on every signed record), M = N/A, L = yes (ledger).

## A. Plan and numbers (his decided words)
- MX-1 Plan entry "Business Max", £125,000 per month, flat for the whole company, card says unlimited users. One new entry in src/lib/plans.ts behind a built flag; the four live cards are not touched. Tech: TypeScript, one source of truth.
- MX-2 Strict cap 125,000 users per company in SQL AND Rust (a CHECK plus a guarded add-user door), reviewed per company, raised only by the founder through a signed record. Tech: PostgreSQL forced RLS, append-only cap ledger with SHA-256 chain, Rust Axum door.
- MX-3 Near-cap alerts: 90% yellow, 95% high, never a block; seen in the company admin and sent to the founder side as a counts-only record. Tech: Tokio worker, advisory lock, hybrid-signed record.
- MX-4 Pools shown as pools: storage, monthly transfer, with 70% and 85% admin alerts, slowing (never deleting) at 100%, no surprise bill. Numbers marked * stay off the public page until Hetzner confirms in writing. Tech: SQL meters, Rust.
- MX-5 Own-domain mailboxes created BY THE COMPANY for its users (no @anexomail.com restriction); domain proof with DMARC, MTA-STS, DANE. Tech: Rust, SQL RLS, DNS checks.
- MX-6 Yearly offer: 3 months free, the FIRST months, shown in the billing screen as free months, then paid months. Tech: billing view, SQL.
- MX-7 Named migration and named support: a person card (name, role, how to reach) filled by the founder; no response-time number invented (OPEN: his number).
- MX-8 Enterprise contract form is built on the founder side; the company page shows only its signed state (no mixing).

## B. Everything below it, once, behind one entitlement function
- MX-9 "Everything in Basic, Pro, Business, Business Pro": every feature of those plans is written ONCE behind src/lib/plan-surface.ts; Max gets all of it first, the lower plans get a smaller list later. No feature is written twice.
- MX-10 Footer technology on every Max screen, nothing else: Rust WebAssembly kernel verifies every answer; Rust, Tokio, Axum; WebTransport, QUIC, HTTP/3, Media over QUIC with HTTP Message Signatures (RFC 9421) and WIMSE for ANEXOChat; TLS 1.3 AES-256-GCM with X25519MLKEM768; Ed25519 plus ML-DSA hybrid signatures, OpenPGP PQC (RFC 9980); MTA-STS, DANE, DMARC; passkeys, DBSC; PostgreSQL row-level security, hash chains, Merkle logs (RFC 6962); React 19, TypeScript, TanStack, Vite 8, Tailwind 4, Radix/shadcn, Framer Motion, GSAP, Three.js; Hetzner Storage Box, ClamAV. A listed technology missing = OPEN GAP, never green.

## C. From the web search (pages read 10 Dec) and what only Anexomail can add
- MX-11 Company key vault: the company holds the root key of its own data, revoking it deletes the data cryptographically and the company gets a signed deletion receipt (seen at Microsoft Customer Key; Anexomail adds the hybrid ML-KEM key wrap and the receipt checked in the browser). Needs a design before any code; OPEN.
- MX-12 Region record: the company page states in plain words where its data sits (Hetzner) as a signed record, never a number invented. Region choice per unit is NOT promised (Anexomail has no such choice today).
- MX-13 Access transparency: every time staff or the founder side reads or acts on a company's data it lands in the company's own hash-chained ledger with a Merkle head (RFC 6962), checkable in the company's browser by the Rust kernel. Only the company can read it.
- MX-14 Advanced exports: whole-company export in the same ONE-BUTTON way as the personal export (DX-17..23), carried into the company's own private folder on the Storage Box, sealed, link dies after download. The software only carries; the Hub sees counts and signed records.
- MX-15 Many company domains and many addresses per user (Proton Enterprise lists 10+ domains and several addresses per user): Max number OPEN (his word).
- MX-16 Security dashboard for the company admin from its own signed records only (sign-ins, devices, passkeys, refused crossings counted); no invented score.

## D. Cinematic UI (awam colours intact)
- MX-17 The Max card and the Max workspace home get a cinematic layer built on the awam tokens (src/styles.css) using the preserved Premium/Max palette (docs/claude/anexomail-command-center/admin-desk/codes/DESK-PALETTE-PREMIUM-MAX.md: sky #060B19 to #0F3460, accent #5FA8FF/#9CCBFF, amber rim light). Existing awam screens stay untouched; the layer exists only for the Max plan.
- MX-18 A light switch (default on) and the reduced-motion rule stop all motion and keep the colours, like the Settings light switch.
- MX-19 One build for phone, tablet and laptop; seen at 390, 820 and 1200+ before GREEN; 44 px targets; no sideways scroll.
- MX-20 Plain words only, international standard wording, no invented jargon, no sample numbers on a real screen.

## E. Open facts (nothing is guessed)
Response-time number for Max support; number of domains and addresses per user; exact Hetzner limits behind every * figure; key vault design; whether the cap sentence appears on the card (he said the card says unlimited).
