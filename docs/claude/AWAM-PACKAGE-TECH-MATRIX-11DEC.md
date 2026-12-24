> SETTINGS CENTER BY PACKAGE (his 24 Dec 2026 05:55 word): docs/claude/AWAM-SETTINGS-CENTER-PACKAGE-TABLE-24DEC.md
> BUSINESS MAX TABLE (his 11 Dec 2026 18:56 order): what makes Max itself (numbers, plan name in every list, look, extra layers, words) is in docs/claude/AWAM-MAX-TABLE-11DEC.md; any change to Max is compared with that table and with the code first.

# AWAM PACKAGE TECHNOLOGY MATRIX: THE ONE STRICT TABLE (his order, 11 Dec 2026 00:45 PKT)

> **STRICT. ONE TABLE. NO DUPLICATE.** His words (11 Dec 2026 00:32 PKT): "YEH TABLE BANAO AB YEH TABLE STRICT FOLLOW HOGA, DUPLICATE KO ELIMINATE KERO." This file is the single source for WHICH technology goes into WHICH awam package. Older package or technology tables (AWAM-BUSINESS-RULE52-TECH-MAP-10DEC.md, the package table of AWAM-BLUEPRINT-DIAMOND-10DEC.md, the package chart of AWAM-PACKAGES-PROPOSAL-07NOV.md) keep their history and their other facts (endpoint counts, storage and file limits), but for the question "who gets which technology" THIS file wins. Every Claude reads it after compaction before touching a package, gate or plan.
>
> Written from the repo (prices, caps, promises, honest states) and from his pasted split of 11 Dec 00:32. Where his paste and the repo differ, the difference is listed in section 5 and waits for his word; nothing is silently changed.

## 0. WHO GETS WHICH TECHNOLOGY (his 22 Dec 2026 08:35 word; NEWEST, wins over an older line below)

His words: "JITNI BHI ADVANCE TECHNOLOGY HAI BUSINESS WALAY KO MILE GI LEKIN JO DUNIYA KI ADVANCE HAI WOH SIRF PREMIUM AUR MAX KO MILE GI ... BASIC AUR PRO IS SE BAHAR HAI."
Y = the package gets it. - = it does not.

| Technology / feature | Basic | Pro | Business | Business Pro | Premium | Max | State 22 Dec |
|---|---|---|---|---|---|---|---|
| TLS 1.3 AES-256-GCM + X25519MLKEM768, HTTP/3, WebTransport (footer promise to everyone) | Y | Y | Y | Y | Y | Y | live |
| Passkeys, Ed25519 + ML-DSA-65 answers checked by the Rust WASM kernel (footer promise to everyone) | Y | Y | Y | Y | Y | Y | live |
| RFC 9421 message signatures + RFC 9530 Content-Digest on signed answers | - | - | Y | Y | Y | Y | code written and tested, not installed |
| Service-to-service WIMSE signatures (between our own programs, not a per-customer switch) | - | - | Y | Y | Y | Y | not built |
| Signed company account receipt and witness (E258, E259) | - | - | Y | Y | Y | Y | live, no receipt seen yet |
| Hash-chained company audit with Merkle head (RFC 9162) | - | - | Y | Y | Y | Y | partly (Org chain live) |
| ANEXOChat with MoQ | - | - | Y | Y | Y | Y | not built |
| World's most advanced: post-quantum OpenPGP mail key directory (RFC 9980, SQL E260) | - | - | - | - | Y | Y | E260 GREEN, Rust doors installed (22 Dec); locking mail not built |
| World's most advanced: key transparency log checked on the person's own device, key watch, answers that live 2 minutes at most (SQL E261) | - | - | - | - | Y (120 s) | Y (30 s, highest strength advised) | written and tested, not installed |
| World's most advanced: dual-signed export receipts, Time Machine, Consent Timer | - | - | - | - | Y | Y | not built |
| World's most advanced: key directory (WKD), two-copy Merkle vault, Shadow Simulation, own machines | - | - | - | - | - | Y | not built |

Enforced today: the browser asks for and requires the RFC 9421 layer only for the four Business packages (src/lib/sig-mode.ts). The server-side plan gate of every door stays in P10 (restrictions come last).
Footer check: the footer names these technologies on every page, also to a Basic or Pro visitor. Nothing a footer line already gives Basic or Pro was taken away.

## 1. The three rules he locked (11 Dec 2026 00:32 PKT)

1. **IETF SCOPE IS NOT LOCKED (corrected 11 Dec 2026 00:55 PKT).** The sentence that `draft-hardt-httpbis-signature-key-09` runs ONLY on ANEXOChat came from the text he pasted from another assistant; it was NEVER his word, and my earlier line calling it his locked rule was my mistake. His word: the MAIL technology stays the most advanced in the world. So nothing is locked: ANEXOChat is where the draft is planned first (P11), and Mail, Calendar and CRM doors may take it too when he says so and the draft is stable. Today no awam door carries a Signature-Key header; the P4 answer header `x-ax-sig` stays as it is.
2. **`plan_tier` IS ENFORCED ON THE SERVER, never only on the screen.** Every backend door (Rust gate and SQL function) and every UI screen checks the package, so a lower package never receives a higher package's heavy cryptography or storage feature. Written here as the strict target. It is applied in the restrictions phase (P10) because his standing rule is that restrictions come LAST: Max first as the whole website, then every other package follows by price. The one source of the screen rail is src/lib/plan-surface.ts; the one source of the numbers is SQL (E201 package_fact and package_seat_cap, extensions only, applied E-files are never edited).
3. **TIME MACHINE ONLY BUSINESS PREMIUM AND BUSINESS MAX.** His word: the Time Machine is for the AWAM, only Business Premium and Business Max. It is a NEW awam phase (name proposed: AW-TIMEMACHINE, after P10), not the Hub Time Machine phase; Hub and awam stay separate (gate AWAM NO-MIX). No Time Machine screen or door appears for Basic, Pro, Business or Business Pro.

## 2. THE CHART (one block, table shape)

Price and user cap are from the repo (AWAM-PACKAGES-PROPOSAL-07NOV.md and SQL E201). Technology rows are LADDER LAYERS: a package gets every layer of the packages below it plus its own (the "Adds" column shows only what is new, so nothing is written twice).

| Package | Price per month | Users (backend cap) | ADDS (new at this package) | NOT included (upgrade hook) |
|---|---|---|---|---|
| Basic | £40 | 5 | L1 Core engine for everyone: Rust + Tokio + Axum, Rust WebAssembly kernel, HTTP/3 + WebTransport/QUIC, TLS 1.3 AES-256-GCM, Passkeys (2 trusted devices), SPF/DKIM/DMARC, ClamAV, PostgreSQL row-level security | DBSC, hash-chained audit and Merkle logs, post-quantum mail layer, dual-signed receipts, Time Machine |
| Pro | £105 | 20 | L2 4 trusted devices, Collision Guard, CRM, Web Forms, classical Ed25519 request verification | DBSC, audit ledgers, post-quantum layer, dual signatures, Time Machine |
| Business | £360 | 60 | L3 DBSC device-bound sessions, Device Safety Vault, hash-chained audit ledger with Merkle head (RFC 9162 in code, footer says 6962), File Evidence Chain, ANEXOChat (MoQ + Signature-Key, ANEXOChat doors only) | OpenPGP PQC, MTA-STS and DANE, whole-chain decision audit, dual-signed receipts, Time Machine |
| Business Pro | £2,850 | 570 | L4 MTA-STS and DANE (OpenPGP PQC moved up to Business Premium by his 22 Dec word), whole-chain conversation and decision audit, relay calls (size from his paste, to be verified), **ORG-S3 (12 Dec 2026): End access now, who was who, Anexomail staff access list with a chain line for every look, export CSV and JSON with expiring links, result and network address per line** | Ed25519 + ML-DSA-65 dual-signed export receipts, Signature-Key-Cache, Time Machine, Consent Timer |
| Business Premium | £21,000 | 7,000 | L5 OpenPGP PQC (RFC 9980) mail layer (his 22 Dec word: Premium and Max only), Full Ed25519 + ML-DSA-65 dual signatures on exports and receipts, ANEXOChat Signature-Key-Cache, **Time Machine (state replay + 60-second try)**, Zero-Knowledge Customer Consent Timer, **ORG-S3 (12 Dec 2026): signed head with witnesses and receipts, since your last visit, late state, key fingerprints, evidence pack, password and repeated export, auditor view** | Key Transparency Directory (WKD), Dual-Vault Merkle copies, Shadow Simulation, dedicated infrastructure |
| Business Max | £125,000 (card says Unlimited users, strict 125,000 only in backend and SQL) | 125,000 | L6 everything unlocked: Company Key Transparency Directory (WKD), Dual-Vault "Saved in 2 of 2 places" Storage Box Merkle copies, **Shadow Simulation Time Machine**, dedicated infrastructure | nothing held back |

Reading rule: a row is cumulative. Basic = L1; Pro = L1+L2; Business = L1..L3; Business Pro = L1..L4; Premium = L1..L5; Max = L1..L6.

## 3. WHAT IS REAL TODAY (honest state of each layer, so the chart is never read as "already live")

| Layer | State on 11 Dec 2026 | Phase that delivers it |
|---|---|---|
| L1 Rust engine | PARTLY: 162 of 386 awam endpoints have a Rust twin, 224 still Bun | P7 by area (Org first) |
| L1 kernel verifies answers (hybrid Ed25519 + ML-DSA-65) | CODE WRITTEN, TESTED, PUSHED, NOT INSTALLED; written for ALL packages, dashboard doors only (P4, commit 61d404c9a) | his install + my live Chrome look; other areas one by one |
| L1 HTTP/3, TLS 1.3 AES-256-GCM, X25519MLKEM768 | OPEN on awam (Caddy HTTP/2 today; Hub and founder have them) | P6 |
| L1 WebTransport | PARTLY (shared session exists; dashboard feed is the 30 s poll; WebTransport answers not signed) | P5 |
| L1 Passkeys, RLS, ClamAV, Storage Box attachments | LIVE | done |
| L1 SPF/DKIM/DMARC | NOT PROVEN on awam by a look on his server | mail phase AW4, read-only look first |
| L2 4 devices, Collision Guard, CRM, Web Forms, Ed25519 request verification | Pro areas are Rust-first and green by his word; the device counts (2 and 4) come from his paste and must be checked in code before they are written on any screen | read-only check |
| L3 DBSC and Device Safety Vault | OPEN on awam (Hub and founder have DBSC) | later phase, his order |
| L3 hash-chained audit + Merkle head | billing chain LIVE (E222); Org audit chain and Merkle head still to come | P7 Org |
| L3 File Evidence Chain | NOT PROVEN, to be read | P7 |
| L3 ANEXOChat with MoQ and Signature-Key | MoQ COMMITTED (his 10 Dec word); ANEXOChat shows Not available yet | P11 |
| L4 OpenPGP PQC, MTA-STS, DANE, whole-chain audit | NOT PROVEN / OPEN | mail phase AW4, P7 |
| L5 dual-signed export receipts, Signature-Key-Cache, Consent Timer | OPEN (the signing code of P4 is the base for receipts) | after P10 |
| L5 + L6 Time Machine | NEW awam phase, not started, no design, nothing built | AW-TIMEMACHINE |
| L6 WKD, Dual-Vault Merkle copies, Shadow Simulation, dedicated infrastructure | OPEN, no code; Hetzner capacity in writing needed first | after P10 |

## 4. Enforcement design (the target, applied in P10, nothing started)

- ONE package fact per layer in SQL (an extension file, never an edit of an applied E-file), read by the Rust gates and by plan-surface.ts. No feature is gated twice in two places with two different lists (today the plan lists live in nine Rust files and the SQL function chat_access; P10 collapses them onto the one source, area by area, never as a separate rebuild).
- A door of a layer the package does not own answers a plain "Not on your plan" and never executes the feature (server side); the screen hides or locks it (screen side).
- A new door or screen must name its layer (L1 to L6) in its checklist line, so the gate can find it in code.

## 5. Differences between his paste and the repo (written, NOT changed, his word decides)

1. **Max price.** Paste: £105k to £115k. Repo and his own G4 word: £125,000 per month. This file uses £125,000.
2. **ML-DSA-65 by package.** Paste gives dual signatures only from Premium and classical Ed25519 to Pro. The footer and sign-in promise Ed25519 + ML-DSA to everyone, and his 00:17 word said P4 is for Basic, Pro and all other packages. P4 therefore signs and verifies dashboard answers with both signatures for ALL packages (the kernel check of every answer). In this chart L5 "dual-signed export receipts" is a different, later feature (a signed document the customer keeps), which stays Premium and Max.
3. **X25519MLKEM768 by package.** It is a TLS key exchange on the connection, so it cannot be switched per package; the footer promises it to everyone. Only the mail features (OpenPGP PQC, MTA-STS, DANE) can be gated, so in this chart L4 carries those, and X25519MLKEM768 sits in L1 for all (P6).
4. **DBSC.** Paste: Business and above. Footer promises DBSC to everyone. The chart follows the paste (L3); the footer line must then be read by Basic and Pro as not included, which is his word to confirm before the wording on the site is touched.
5. **ANEXOChat.** Paste: Business and above. The Rust chat gate today lists Pro, Business and Business Pro and not Premium or Max (seen live as a 403 for Max). The chart follows the paste; the gate lists are corrected area by area in P7 and P10.
6. **Merkle logs RFC number.** Footer: RFC 6962. Code and Hub: RFC 9162, which replaces it. His wording to decide.
7. **Limits starred or unverified:** Premium 70 TB and the Max numbers (250 TB, 250 MB, 10 GB, 500 TB) stay unverified; the relay-call size, B13 and BL-48 named in his paste are not yet found in the repo by id.
8. **Time Machine.** Paste put full Time Machine in Premium and Shadow Simulation in Max; this chart keeps exactly that. Premium and Max only, by his word.

## 6. After every updated phase

The package endpoint table (starts-at counts and what the customer sees, from docs/claude/ENDPOINT-PACKAGE-MAP.csv) is still given at the end of each awam phase; this matrix is the technology table and is updated in the same step as any layer that changes state.
