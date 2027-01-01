# Max first: what every package gets (the master table, 24 Dec 2026)

His words (24 Dec 2026 07:26 PKT): "YEH CODES MAX KE BAAD MAIN PREMIUM KO JAYE GAY ... TABLE ... KAUN SE FEATURES KIS PACKAGE KO JAYE GAY USE KI UPDATE LATEST
BANA LO TAKAY BAAD MAIN HUM TABLE DEKH KE RESTRICTIONS LAGYE GAY ... MAX PACKAGE SE SHURU KERO KYUN KE YEH SAB SE ADVANCE AUR PURI WEBSITE HAIN ... JAB YEH 100% GREEN
HOGA PHIR BAKI PACKAGES KO USE KE HISAB SE ENDPOINTS, RESTICTIONS GATES ENTRY YA NO ENTERY DAI GAY ... PACKAGE CARD SE MATCH KERO FOOTER KE VAADA SE MATCH KERO."

This is the ONE master table. The detail of the Settings Center (30 rows) stays in `docs/claude/AWAM-SETTINGS-CENTER-PACKAGE-TABLE-24DEC.md`;
the layers of technology stay in `docs/claude/AWAM-PACKAGE-TECH-MATRIX-11DEC.md`. This file joins them with everything else built for Max.

## How to read it

- **Max** column = the state of the code today: GREEN (installed and seen live), IN CODE (written, tested, not yet installed or not yet seen), PART (some of it GREEN).
- The other columns say who gets the feature. Two kinds of mark:
  - **D** = DECIDED: his word, a package card line (`src/lib/plans.ts`) or an SQL rule that already enforces it. Changing it needs his word.
  - **P** = PROPOSAL: my advice. It is enforced in P10 only after his word, line by line.
  - **–** = the package does not get it.
- **Card** = the line on the package card. **Footer** = the promise line in `src/components/site/SiteFooter.tsx` (his words, never changed by me).
- Rule: a line on a card or in the footer is a promise. A package must never be sold a feature this table gives it a **–** for.
- Premium takes the Max code with its OWN colours and look. Premium and Max code are never mixed. No AI anywhere in awam.

## When Max is 100% GREEN, how the restrictions go on (P10)

1. One package at a time: Business Premium first, then Business Pro, Business, Pro, Basic.
2. For each row he says yes or no; each **P** becomes **D** or **–**.
3. Each **–** is enforced in three places, never on the screen alone:
   - SQL: the plan rule of that feature (`package_entitlements230`, the plan list of its E-file).
   - Rust: the door answers 403 with plain words.
   - Screen: `src/lib/plan-surface.ts` hides it (no lock, no upgrade nudge: his strict tier rule of 17 Dec).
4. The card of that package is then checked against this table (the gate PLAN SITES and the card tests).

## A. Look and dashboard

| # | Feature | Where in code | Max | Basic | Pro | Business | B. Pro | Premium | Card / footer |
|---|---|---|---|---|---|---|---|---|---|
| A1 | Max skin: frosted panes, sapphire ground, running light, coloured icon tiles, Ice caps folder names | max-skin-pure.ts, MaxPageFrame.tsx | GREEN | – | – | – | – | own skin (D) | – |
| A2 | Max dashboard clock (approved, never changed) | MaxDashClock.tsx | GREEN | own clock (D) | – | – | – | own clock (D) | – |
| A3 | Company crest with the company's own name + "Your day" line from real data | SQL E267, Rust maxday, MaxDashTop.tsx | GREEN | – | – | – | – | P | – |
| A4 | Every folder: page frame with one line of meaning per tab | max-page-frame.ts | GREEN | – | – | – | – | P | – |
| A5 | Wider sidebar (260 px), one column | AppShell.tsx | GREEN | D | D | D | D | D | – |
| A6 | Settings Center demo v4 look with the one Max switch | max-settings-look.ts, MaxSwitch.tsx | GREEN | – | – | – | – | own look (D) | – |

## B. Mail

| # | Feature | Where in code | Max | Basic | Pro | Business | B. Pro | Premium | Card / footer |
|---|---|---|---|---|---|---|---|---|---|
| B1 | Three-pane Max mailbox, Starred, Purchases, Important, Scheduled, All Mail, labels, subscriptions | SQL E263, MaxMailbox.tsx | GREEN | – | – | – | – | P | – |
| B2 | Thread law: a reply joins its conversation, reply brings it back to Inbox | Rust mail_glue, E263 6l | GREEN | D | D | D | D | D | – |
| B3 | Compose in its own window, formatting, send-later choices, outside and look-alike warnings, company footer added by the server | SQL E264, MaxComposeWindow.tsx | GREEN | – | – | – | – | P | – (card lines taken off by his 23 Dec word) |
| B4 | Undo send 30 seconds | mail_glue | GREEN | D | D | D | D | D | Basic card "undo send (30s)" |
| B5 | Attachment size | E201 package_fact | GREEN | 25MB D | 35MB D | 45MB D | 60MB D | 100MB D | every card |
| B6 | Every attachment checked by ClamAV before it is stored | attach_glue.rs | GREEN | D | D | D | D | D | every card; footer "ClamAV virus scanning" |
| B7 | Large files sent in checked parts that carry on after a dropped connection (WebTransport) | SQL E265, Rust attachup | GREEN | – | – | D | D | D | pricing table row |
| B8 | Photo location and device details removed before sending (JPEG, PNG, WebP, HEIC, AVIF) | photo-strip-pure.ts | GREEN | P | P | P | P | P | – |
| B9 | Read receipts (RFC 8098, own company only), retention window, new mail alerts | SQL E271 | GREEN | P | P | P | P | P | – |
| B10 | Delivery notice "Not delivered" with the refused address in plain words | mail_core.rs | GREEN | D | D | D | D | D | – |

## C. Mail keys and post-quantum

| # | Feature | Where in code | Max | Basic | Pro | Business | B. Pro | Premium | Card / footer |
|---|---|---|---|---|---|---|---|---|---|
| C1 | Post-quantum mail key per mailbox (RFC 9980), both key signatures checked | SQL E260, pqcsig | GREEN | – | – | – | – | D | Premium + Max cards; footer "OpenPGP PQC (RFC 9980)", "both key signatures checked" |
| C2 | Key record checked on your own device, key watch | SQL E261, mail-key-watch.ts | GREEN | – | – | – | – | D (2 minutes) | Max 30 seconds, Premium 2 minutes; footer "Key transparency log" |
| C3 | Mail locked with the recipient's key, subject and files inside, company "always lock" send gate | SQL E262, pqclock | PART (engine and wall GREEN, compose lock button not built) | – | – | – | – | D | pricing row says Coming soon until the button is live |
| C4 | Public key directory for other mail systems (WKD) + witnesses | SQL E266, Rust wkd | GREEN | – | – | – | – | – (D) | pricing row: Max only |

## D. Company, people and sign-in

| # | Feature | Where in code | Max | Basic | Pro | Business | B. Pro | Premium | Card / footer |
|---|---|---|---|---|---|---|---|---|---|
| D1 | Organisation Center: roles, departments, policies, audit ledger with SHA-256 AND SHA-512 chain, staff access, risk scan | SQL E224, E231, E232 | GREEN | – | – | D | D | D | Business card "Roles & departments", "Policies & audit ledger" |
| D2 | Export of the audit ledger (CSV, JSON, expiring link), who was who | SQL E231, E232 | GREEN | – | – | P | D | D | – |
| D3 | Signed heads of the company record (Ed25519 AND ML-DSA-65) and our own witnesses | SQL E225, Rust orghead | GREEN (live head waits for a real admin action) | – | – | – | – | D | footer "Merkle logs (RFC 9162)" |
| D4 | Seats counted by the buyer, held seats, release in 48 business hours | SQL E238 | GREEN | D | D | D | D | D | every card "Up to N users" |
| D5 | Sign in with the company address too (two names, one account) | SQL E242 | GREEN | – | – | D | D | D | Business cards (COMPANY_SIGNIN_LINES) |
| D6 | Passkey-only sign-in after the first sign-in, signed recovery vault, 24 hour pause on sensitive changes | SQL E269 | GREEN | D | D | D | D | D | footer "Passkeys" |
| D7 | Trusted devices: 2, 4, 10, 50, no limit on Premium and Max | sessx_core.rs | GREEN | 2 D | 4 D | 10 D | 50 D | no limit D | Basic "2 trusted devices", Pro "4 trusted devices" |
| D8 | Company account in one step on a verified domain, signed receipt | SQL E257, E258, E259 | PART (form and receipt GREEN, one real account through the form not yet seen) | – | – | D | D | D | – |
| D9 | No two-step anywhere (his 10 Nov law); old Lovable setting superseded | SQL E268 | GREEN | D | D | D | D | D | – |
| D10 | Device bound sessions (DBSC), observe mode | SQL E239, Rust dbscx | PART (observe ON; enforce on his word) | D | D | D | D | D | footer "DBSC device-bound sessions" |
| D11 | **Sharp profile photo (720 + 192) in the vault, kernel-checked, designation under a big photo** | SQL E272, Rust photox, ProfileHero.tsx | IN CODE (24 Dec 07:23, not installed) | P | P | P | P | P | – (no card line until seen live) |

## E. Calendar

| # | Feature | Where in code | Max | Basic | Pro | Business | B. Pro | Premium | Card / footer |
|---|---|---|---|---|---|---|---|---|---|
| E1 | Calendar core, Find a time, 1 booking link | cal_core.rs | GREEN | D | D | D | D | D | Basic card Calendar heading |
| E2 | Availability, load, files and aim on a meeting | cal_core.rs | GREEN | – (D) | D | D | D | D | Pro card |
| E3 | Public booking links | SQL E246, E248 | GREEN | 1 D | 2 D | 20 D | 50 D | no limit D | every card |
| E4 | Meeting rooms | SQL E248 | GREEN | – D | – D | 10 D | 50 D | no limit D | Business cards |
| E5 | Signed meeting record (receipt, RFC 9162 proofs) | SQL E249, Rust calrec | GREEN (no meeting yet to show the ticks) | – | – | – | – | D | – |
| E6 | Company meeting cost report | SQL E249 | GREEN | – | – | – | – | D | – |
| E7 | Time format 12/24 hour, city and area found by itself | max-time-place.ts | IN CODE, installed by the 06:3x WEB line, live look pending | P | P | P | P | P | Calendar section of every card |

## F. Settings Center

All 30 rows are in `docs/claude/AWAM-SETTINGS-CENTER-PACKAGE-TABLE-24DEC.md`. Summary: every row is built for Max (SQL E270, E271); rows 1, 2, 4 to 7, 9, 12 to 15, 18 to 22 and 29 are proposed for every package; rows 23 and 27 are Premium and Max only (decided by the mail key and signed head rows above).

## G. Money and limits

| # | Feature | Where in code | Max | Basic | Pro | Business | B. Pro | Premium | Card / footer |
|---|---|---|---|---|---|---|---|---|---|
| G1 | Monthly transfer meter, alerts at 70, 85, 100 percent | SQL E245, Rust meterx | GREEN (the slow-down at 100 percent is not built: CORE FREEZE file) | 250GB D | 1TB D | 3TB D | 28.5TB D | 350TB D | every card (Max 500TB) |
| G2 | Shared storage | E201 package_fact | GREEN | 15GB D | 300GB D | 1.5TB D | 10TB D | 70TB D | every card (Max 250TB) |
| G3 | Billing rhythm (Max monthly, 3 or 6 months, strict alternation), never closed for a payment, 3 grace days, freeze at 12:00 UTC | SQL E256 | GREEN | D (grace) | D (grace) | D (grace) | D (grace) | D (grace) | billing policy page |
| G4 | Payment receipts checked on the device (Ed25519 AND ML-DSA-65) | SQL E250, E254 | GREEN | D | D | D | D | D | – |

## H. Every answer and the road

| # | Feature | Where in code | Max | Basic | Pro | Business | B. Pro | Premium | Card / footer |
|---|---|---|---|---|---|---|---|---|---|
| H1 | Signed answers checked by the Rust WASM kernel: Ed25519 AND ML-DSA-65, HMAC, SHA-256 + SHA-512 seal | ansign, answer-verify.ts | GREEN | D | D | D | D | D | footer "A Rust WebAssembly kernel verifies every answer", "Ed25519 + ML-DSA" |
| H2 | WebTransport first, signed HTTP/3 fallback | wtrpc | GREEN | D | D | D | D | D | footer "WebTransport · QUIC · HTTP/3" |
| H3 | TLS 1.3 AES-256 only, X25519MLKEM768 | awam edge | GREEN | D | D | D | D | D | footer |
| H4 | HTTP Message Signatures (RFC 9421) with Content-Digest SHA-256 AND SHA-512 | ansign | GREEN | – | – | D | D | D | footer "RFC 9421" |
| H5 | Workload identity between our own programs (IETF WIMSE) | wimse | GREEN | D | D | D | D | D | footer "IETF WIMSE" |
| H6 | Media over QUIC for ANEXOChat | – | NOT BUILT (P11, his word: committed) | – | – | D | D | D | footer "Media over QUIC (IETF MoQ)" |

## I. Card and footer against the code: what does not match yet (honest)

| # | Promise | Where | State |
|---|---|---|---|
| I1 | "MTA-STS · DANE" | footer, Mail trust | Not proven on awam mail yet (promise file P-lines). |
| I2 | "DBSC device-bound sessions" | footer, Sessions | Observe mode only; enforce needs his word. |
| I3 | "Media over QUIC (IETF MoQ)" | footer | Not built; ANEXOChat is P11. The cards already mark ANEXOChat lines Coming soon. |
| I4 | "OpenPGP PQC (RFC 9980)" | footer | Keys and the lock engine are GREEN; the compose lock button is not built (C3). The pricing row says Coming soon. |
| I5 | "PostgreSQL 16" | footer, Data | The version on his live database is not proven by me. |
| I6 | Sharp profile photo and designation | none yet | No card line is written until it is installed and seen live (D11). |

## J. Rows that need his word before P10 (the proposals that matter most)

1. Does every package get the sharp photo vault and the designation (D11)? My advice: yes, it is basic dignity, not a premium feature.
2. Does Business Premium get the Max dashboard crest and "Your day" (A3) and the Max mailbox (B1) in its own colours? My advice: yes.
3. Does Business get the ledger export and who-was-who (D2)? My advice: yes; today the card says "Policies & audit ledger".
4. Photo cleaning (B8), read receipts and retention (B9): every package? My advice: yes, privacy is for everyone.

## His decisions of 24 Dec 2026 07:39 and 07:45 (D = decided by his word, written into the code)

The four questions: "SAB PE HAAN HAI REPO MAIN LIKH DO".

| # | Feature | Basic | Pro | Business | Business Pro | Business Premium | Business Max | Code |
|---|---|---|---|---|---|---|---|---|
| 1 | Sharp photo and designation | D | D | D | D | D | D | SQL E272, photox, ProfileHero, colleague list on Members |
| 2 | Max dashboard crest and Max mailbox look | – | – | – | – | D (own colours) | D | E267, E263; Premium skin step later (P10) |
| 3 | Audit ledger export and who-was-who | – | – | D | D | D | D | E231, E232 (already for Business and above) |
| 4 | Photo cleaning, read receipts, retention | D | D | D | D | D | D | O-86 (photo strip today Max only, widened in P10), E271 |
| 5 | MTA-STS (07:45) | D | D | D | D | D | D | SQL E273 matrix, Rust mtasts |
| 6 | DANE (07:45) | – | – | – | D automatic rollover (08:17) | D automatic rollover | D automatic rollover | SQL E273 matrix, rollover guard |
| 7 | OpenPGP PQC compose lock button (07:39) | – | – | – | – | D | D | compose-lock.ts, E262 |
| 8 | DBSC enforce (07:39) | D | D | D | D | D | D | E239 + E273 4j, dbscx enforce |

The matrix of rows 5 to 8 is data in public.mail_trust_packages273 (E273), changed only through its one door with a ledger line; CHECK_E273 proves it equals his word.

## HIS CARD DECISIONS, 30 Dec 2026 11:33 PKT (card, price table and database change together with SQL E293)
| Package | Leaves the card | Comes on the card |
|---|---|---|
| Business | Email open tracking, click tracking | No open or click tracking |
| Business Pro | - | - |
| Business Premium | Clients pay online | Two people write one quote together (Coming soon) |
| Business Max | Single sign-on, 99.99% uptime, dedicated server, private cloud, account manager, engineer line, security papers, move-in by our team | Two people write one quote together (Coming soon) |
Training sessions and quarterly review (Business Max): deleted by his 30 Dec 2026 12:11 word. The cards and the price table carry all of this since 30 Dec 12:2x; the database follows with SQL E293. ANEXOChat stands as one equal list on Business (500MB, 8 people), Business Pro (1.5GB, 40), Business Premium (4GB, 40) and Business Max (10GB, 40).

30 Dec 2026 13:20 PKT, his word: ANEXOChat stands on no price card and in no price table row until P11; numbers per package kept in docs/claude/ANEXOCHAT-STANDALONE-PACKAGES-PLAN-13DEC.md.

30 Dec 2026 20:1x PKT, his 20:11 word: a feature goes on a package card or into Feature Matrix by Plan only after it was seen working live in that package; a card takes only what sets us apart; every Coming soon is built and seen live. 27 matrix rows and 79 card lines still wait. Gate check CARD LIVE LAW.

30 Dec 2026 21:2x PKT: no package line changed. Every public card leans the same 2.4 degrees in every package; price page demo V2 waits for his yes.

31 Dec 2026 23:3x PKT: the public status and live monitor belong to every visitor and every package, no package restriction. CRM parts by package (E293): Business today and next step; Business Pro adds deal room, lost reason, stalled, command bar, meeting clock, restore; Business Premium adds health, role views, 3D pipeline, proof; Business Max adds the group view.

31 Dec 2026 23:4x PKT: live monitor and status GREEN for every visitor and every package.

1 Jan 2027 00:1x PKT: SQL E294 (CRM screen facts) written and tested, not installed. The parts by package do not change: Business 2, Business Pro 8, Business Premium 12, Business Max 13.

1 Jan 2027 00:4x PKT: SQL E294 read again and cured; the parts by package do not change.

1 Jan 2027 00:5x PKT: SQL E295 (card to sign-up) written and tested, not installed. Every package can be chosen; prices come from the price book, no package changes.

1 Jan 2027 01:1x PKT: SQL E294 and E295 GREEN on his server. The page Create your workspace offers all six packages with the prices of the price book; no package changes.

1 Jan 2027 02:2x PKT: CRM Settings, the reason of a lost deal and the daily bank rate go to Business and above by the parts table of E293; no package number changes. The sign-up flow is GREEN for all six packages.

1 Jan 2027 02:5x PKT: CRM Settings, own rates, lost reason and bank rate are GREEN on his server for Business and above; no package number changes.

1 Jan 2027 04:0x PKT: the wall of the closed countries stands for every package alike; no package number changes.

1 Jan 2027 04:4x PKT: SQL E296 (closed countries) GREEN for every package alike; no package number changes.

1 Jan 2027 05:3x PKT: one person one account and the stamp of I agree (SQL E297) for every package alike; no package number changes.

1 Jan 2027 05:5x PKT: SQL E297 is GREEN for every package alike; no package number changes.

1 Jan 2027 06:0x PKT: SQL E298 (passkey first) is for every package alike; no package number changes.

1 Jan 2027 06:3x PKT: SQL E298 GREEN on his server, every package alike; no package number changes.

1 Jan 2027 07:1x PKT: passkey first in code for every package alike; no package number changes.

1 Jan 2027 08:1x PKT: sign-in card, same for every package; no package number changes.

1 Jan 2027 08:5x PKT: fair blocks and appeals, same for every package; no package number changes.

1 Jan 2027 09:53 PKT: the browser wall, same for every package; no package number changes.

1 Jan 2027 10:59 PKT: Business Max counted from the list: 367 endpoints, 226 new road, 141 left, all ANEXOChat; no package gained or lost a feature.

1 Jan 2027 11:43 PKT: the one sign-in button is the same for every package; no package gained or lost a feature.

1 Jan 2027 12:16 PKT: the iron doors are the same for every package; no package gained or lost a feature.
1 Jan 2027 13:04 PKT, his word: Business Max is counted without ANEXOChat: 226 endpoints, 226 new road, 0 left. ANEXOChat (P11) is its own line, 141.
