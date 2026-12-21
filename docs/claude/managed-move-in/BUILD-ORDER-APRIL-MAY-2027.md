# MANAGED MOVE-IN: THE BUILD ORDER FOR APRIL OR MAY 2027 (READ THIS FIRST)

PHASE NAME: MMI-PRODUCT. Under the original numbers: migrator phase P (order line 8), AW-DX (order row 5),
Hub Managed Move-In lane (R4-11 / B7). No new order number.
STATE: PARKED by his word until April or May 2027 (after the awam launch). Size: at least 2 months, Hub and awam.

His word that made this file (22 Dec 2026 01:10 PKT): "YEH EK EK LINE MIGRATION YANI MANAGED MOVE IN MAIN JAYE GA
YEH BLUEPRINT KI TARTEEB BANAO YEH SAB EK EK LINE WAHIN LIKHO CLAUDE KE LIYE YEH DETAILS LIKHO TAKAY WOH MERE SAATH
JAB APRIL YA MAY MAIN TIME AYE GA MAIN YEH BUILT KERUN GA ... JAB BHI MAIN BOLOUN GA MUJHE YEH MANAGE MOVE IN KA
BLUEPRINT TARTEEB SE MILE GA YEH PEHLE P SERIES BANYE GA ... WEB SEARCH KI INFORMATION TARTEEB SE ... CLEAN CLEAR PERFECT".

## 0. Note for every Claude (how to use this file)

1. When he says "Managed Move-In blueprint do" or "Move-In shuru kero": open THIS file first, give him section 2
   (the order) as a table, and ask nothing that is already decided here.
2. Before the first line of code: read section 7 (open decisions) and ask ONLY those still open, one at a time.
   When Claude asks, that work stops until he answers.
3. Build strictly in the order of section 2. P series (engine) FIRST, screens after, Hub last in its own lane.
4. Every line becomes a checklist line with a gate id written WITH its code (gate CHECKLIST IN CODE).
5. Nothing here is GREEN until his server paste and a live Chrome look. Old code stays intact (section 1).
6. Founder, awam and Hub code are never mixed. Hub items only in the Hub lane, own install, Hub freeze rules.
7. Research is INSPIRATION ONLY. Anexomail stays original. Web pages are re-checked at phase start
   (Microsoft dates and APIs change; section 5 says what to re-check).

## 1. What is already built and stays (never rewritten)

| Part | Where | State |
|---|---|---|
| Copy engine (read-only IMAP, MIME, run loop) | server/rust/mig_core.rs, mig_imap.rs, mig_mime.rs, mig_run.rs, mig_glue.rs (G30) | installed |
| IMAP XOAUTH2 sign-in (Microsoft 365 and Google) = MIG-MS-1 | server/rust/mig_imap.rs xoauth2_initial, login_xoauth2 | in code, 58 tests, 22 Dec 2026 |
| Walled garden (the only road a migrated mail takes) | SQL E35 | GREEN |
| Paid deal opens itself, answers, plan accept, signed step receipts | SQL E251, E252, E253 | GREEN |
| Migrator work queue, move chain SHA-256 AND SHA-512, data-verified wall | SQL E255 (P-1..P-11) | GREEN 21 Dec 2026 |
| Customer Move-In page, M3 panel, receipts | src/routes/app.movein.tsx (unmounted while parked) | kept |
| Hub Managed Move-In card M5 (counts, paid only, sidebar only) | admin-desk + founder-web/src/desk | GREEN |
| Coming soon on every surface (one switch PARKED_PRODUCTS) | src/lib/coming-soon-pure.ts | GREEN |

## 2. THE ORDER (strict)

### Stage 1: P series = the engine (no screen yet)

| # | Line | Work | Rule 52 technology |
|---|---|---|---|
| 1 | P-12 | Rust worker part 2: EXISTS per folder, call movein_mig_refresh255, sign the head (E255 honest limit) | Rust, Tokio, Ed25519 AND ML-DSA-65 |
| 2 | MIG-MS-2 | Microsoft certificate credential: key made on our server (mode 600, never leaves), client assertion signed, token request to the customer's own tenant | OAuth client assertion (private_key_jwt) |
| 3 | MIG-MS-3 | Consent check: refuse to start while an org-wide Mail.Read consent exists; check each listed mailbox is inside the RBAC scope | Exchange RBAC for Applications |
| 4 | MIG-MS-4 | Microsoft Graph folder list and message export as MIME; IMAP XOAUTH2 (MIG-MS-1) as the second road | Graph, read-only scopes only |
| 5 | MIG-MS-5 | Throttle and daily budget: at most 3 at a time per mailbox (Microsoft allows 4), obey Retry-After | Tokio backoff |
| 6 | P-13 | Google: sign in with Google, admin domain-wide read, Gmail daily 2,500 MB planner | IMAP XOAUTH2 or Gmail API |
| 7 | P-14 | Every IMAP provider (Zoho, Yahoo, iCloud, IONOS, Fastmail): app password made by the customer, never kept | existing G30 engine |
| 8 | P-15 | File import: MBOX, EML, PST, VCF, ICS, CSV (Proton, old Exchange) | Rust parsers, ClamAV |
| 9 | P-16 | Attachment files to the Storage Box with ClamAV and the storage pool check | AWL-MI1, AWL-MI3 |
| 10 | MIG-MS-6 | Contacts and calendars (Graph, CardDAV, CalDAV, files) | VCF, ICS |
| 11 | MIG-MS-7 | Every message a line on the E255 chain (SHA-256 AND SHA-512 of the exact bytes), signed move receipt checked by the browser kernel | RFC 9162, Ed25519 AND ML-DSA-65, Rust WASM kernel |
| 12 | P-17 | Post-switch delta copy (the window after the MX switch) | E255 passes |
| 13 | MIG-MS-8 | Revocation: we give the customer the exact command to remove our app and scope; "access removed" only after he confirms; tokens and copies deleted (Article 28) | chain line |
| 14 | AW-DX | Export = the same engine reversed (EML, MBOX, ICS, VCF, CSV, JSON), signed manifest | same chain and receipts |

### Stage 2: awam screens (demo first, UI law)

| # | Line | Work |
|---|---|---|
| 15 | A1 | Sidebar item "Move in Anexomail" in every package (Basic to Max) |
| 16 | A2..A4 | Bring my mail in (provider, connect, mailboxes, start), the 8 mailbox states of E255, the folder table |
| 17 | A5 | My receipts: every move and export, signed, checked on the device, download |
| 18 | A15 | The Move-In booking and the four Polar bands opened again, public pages opened again (his word only) |

### Stage 3: Hub (own lane, own install, Hub freeze)

| # | Line | Work |
|---|---|---|
| 19 | H1 | PHASE 1: staff queue demo (case number, mailbox number, clock; no company, no address), then the screen |
| 20 | H3 | Look inside one move only after the customer's passkey approval, every look a chain line |
| 21 | H4 | The Move-In mailbox in the Hub UI, tied to the case number |
| 22 | H5..H7 | Four bands, provider states, export counts inside the M5 card (numbers only) |

Then MIG-MS-9 / A16 (ANEXOChat) stay separate products (ANEXOChat = P11 with MoQ).

## 3. What the world has (Anexomail must have it too)

W1 admin consent once, then every listed mailbox. W2 mail, contacts, calendars. W3 batches. W4 a progress view
per mailbox. W5 an incremental re-run before the switch. W6 shared mailboxes (Google has it, Proton does not).
W7 throttling handled. W8 the old mailbox keeps working until the switch.

## 4. What ONLY Anexomail will have (original)

A1 app reads ONLY the listed mailboxes (RBAC scope; org-wide Mail.Read refused). A2 no client secret, a certificate
whose key never leaves our server. A3 SHA-256 AND SHA-512 per message on the move chain. A4 signed move receipt
(Ed25519 AND ML-DSA-65) checked in the customer's browser. A5 read-only by design, no write call to the old tenant.
A6 token only in memory. A7 revocation step on the chain. A8 throttle below Microsoft's limit.
Plus from 21 Dec: a folder is "copied" only when the database verdict proves it (data-verified wall, G7 closed),
staff never hold an old password, every count audited.

## 5. Research facts (re-check these at phase start, they change)

| Fact (22 Dec 2026) | Source |
|---|---|
| Google: customer makes an Entra app, 11 Graph application permissions, client secret given to Google | Google Workspace help, advanced Exchange Online migration |
| Zoho moved to Graph; EWS blocked from 1 Oct 2026, removed 1 Apr 2027 | Zoho blog, EWS retirement |
| Proton uses its own multi-tenant app; shared mailboxes not supported | Proton support, Easy Switch for business |
| Graph mailbox import/export APIs GA 7 May 2026 (archive, public folders, group mailboxes not in GA) | Microsoft 365 Developer Blog |
| Exchange throttling per app and mailbox: 10,000 requests per 10 minutes, 4 at a time, 150 MB upload per 5 min | Microsoft Learn, Graph throttling limits |
| RBAC for Applications: role + management scope; org-wide consent must be removed; changes take 30 min to 2 h | Microsoft Learn |
| IMAP OAuth: IMAP.AccessAsUser.All or IMAP.AccessAsApp + New-ServicePrincipal + Add-MailboxPermission | Microsoft Learn |

Honest count of this research: 10 searches (about 160 links), 8 pages read on 22 Dec; earlier rounds on 21 Dec
(BitTitan, Quest, imapsync, Dovecot, Fastmail, LINE WORKS, Cybozu, Alibaba Mail, Lark, Infomaniak, IONOS, UK ICO).
Full text: MICROSOFT-365-MOVE-IN-RESEARCH-22DEC.md and docs/claude/MIGRATOR-PHASE-P-RESEARCH-AND-PLAN-21DEC.md.

## 6. Files of this product

README.md (his 14 lines), AWAM.md (A1..A16), HUB.md (H1..H8), MICROSOFT-365-MOVE-IN-RESEARCH-22DEC.md,
docs/claude/MOVE-IN-ANEXOMAIL-PLAN-21DEC.md (10-day plan), MOVE-IN-11-STEPS-21DEC.md, HUB-MOVEIN-BUSINESS-MACHINE-PLAN-21DEC.md,
MIGRATOR-PHASE-P-RESEARCH-AND-PLAN-21DEC.md, P-BL-AWAM-MIGRATOR-FEATURE-CHECKLIST-21DEC.md.

## 7. Open decisions (ask him only these, one at a time, at phase start)

| # | Question | Claude's proposal |
|---|---|---|
| D1 | Who makes the Microsoft app: each customer in its own Entra, or one Anexomail multi-tenant app the customer only Allows? | Customer makes it (no Microsoft vendor relationship for Anexomail; Google does it this way). Asked 22 Dec 2026, his answer: decide in April or May. |
| D2 | May Anexomail register a Google Cloud project for the Google road? | Same as D1: the customer's own project where possible |
| D3 | Sidebar name: "Move in Anexomail" | his 21 Dec word, keep |
| D4 | Contract words for the Move-In (no refund, stop before the switch) | his legal word |
| D5 | Which package gets which provider (restrictions come last, P10) | all packages, bands by mailbox count |
