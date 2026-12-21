
# MOVE IN ANEXOMAIL: ONE ENGINE FOR BRING-IN AND EXPORT (PLAN FOR DISCUSSION, 21 DEC 2026)

SIDE: AWAM (customer side) with its Hub match (Resolution Hub lane, own install, never mixed).
Under the original numbers only: migrator phase P (order line 8) + AW-DX (order row 5). No new number.
STATE: PLAN ONLY. Nothing here is built. Code starts only on his word, screens only after his demo approval (UI law).

## 0. His words of 21 Dec 2026 22:25 PKT, one line each (STANDING)

1. E255 = GREEN by his paste (CHECK_E255 14 of 14 OK).
2. "YEH MICROSOFT KA BHI AANA HAI": Microsoft 365 mailboxes must move in too. This is his yes for the Microsoft way (see section 3, vendor note).
3. "GOOGLE WORKSPACE WALAY KAISE MERE PASS AYE GAY": Google Workspace customers must move in too; he asks how.
4. "Mailbox-wise status ... YEH BHI ANA HAI": the 8 per-mailbox states must reach a screen.
5. "Staff queue ... Hub screen (pehle demo YEH DEMO BHI ANA HAI YEH PHASE 1 NAAM RAKHO)": the staff queue demo is named PHASE 1.
6. "YEH MASSIVE HAI": every provider (Microsoft, Zoho, Google Workspace, Proton and all the others) must be made compatible with Anexomail; this is the biggest problem.
7. "YEH SIDE BAR MAIN HER PACKAGE KE AYE GA MOVE IN ANEXOMAIL": a sidebar item "Move in Anexomail" in EVERY package.
8. "IS KE ANDAR SARA USER KA DATA HOGA JO KE HASH AUR JITNE BHI HAI": inside it, all of the user's moved data with its hashes and proofs.
9. "DUSRI TARAF YEH KAAM HUB PE BHI MATCH KERNA HAI": the same work must match on the Hub.
10. "EXPORT WALA BHI YEHI EXACTLY BAAT THI, DATA EXPORT YA MOVE IN EK HI BAAT HAI": export and move-in are ONE thing (one engine, two directions).
11. "YEH KAAM KAM SE KAM 10 DIN SE KAM NAHI HAI": the plan is at least 10 working days; discuss before code.

## 1. One engine, two directions

| Direction | What happens | Engine part |
|---|---|---|
| IN (Move in Anexomail) | Old provider -> Anexomail mailbox, counted per folder, signed | existing G30 mig_* Rust + E35 walled garden + E255 |
| OUT (Export) | Anexomail mailbox -> files the customer keeps (EML, MBOX, ICS, VCF, CSV, JSON) | the same chain and receipts, reversed (AW-DX) |

Both write to the SAME ledger shape (SHA-256 AND SHA-512 chain, head signed Ed25519 AND ML-DSA-65, RFC 9162 receipt checked by the Rust WASM kernel in the browser). A receipt of a move-in and a receipt of an export look the same to the customer.

## 2. How each provider becomes compatible (the biggest problem, his line 6)

Rule: Anexomail never asks the customer for a password it keeps. The customer connects in his own browser; staff never see a secret (OS-FINAL-DECISION B2, B3). Details of every provider are checked again by web search at the start of its step; nothing below is promised to a customer before it is proven live.

| Provider | Mail | Contacts | Calendar | How it connects | His word needed |
|---|---|---|---|---|---|
| Google Workspace / Gmail | yes | yes | yes | Sign in with Google (OAuth) once per user, IMAP with XOAUTH2 or Gmail API; or the company admin grants domain-wide access once for all users | yes: a Google Cloud project for Anexomail (OAuth client, Google review) |
| Microsoft 365 / Outlook | yes | yes | yes | Sign in with Microsoft (OAuth), the company admin consents once for the tenant; IMAP with XOAUTH2 or Microsoft Graph | GIVEN 21 Dec: a Microsoft Entra app registration |
| Zoho Mail | yes | yes | yes | IMAP with an app password the customer makes himself, or Zoho OAuth | none for IMAP |
| Proton Mail | via export | via export | via export | Proton has no open IMAP for a server; the customer exports with Proton's own tools (EML/MBOX, VCF, ICS) and uploads the files | none |
| Yahoo, iCloud, GMX, Web.de, Fastmail, IONOS, any IMAP | yes | where CardDAV exists | where CalDAV exists | IMAP with an app password the customer makes himself | none |
| Old Exchange on premises, PST files | via files | via files | via files | the customer uploads PST/MBOX/EML; Rust reads them | none |
| Any other | via files | via files | via files | upload EML/MBOX/VCF/ICS/CSV | none |

Every route ends in the SAME place: the walled garden (E35), the folder verdict (E255), the move chain and the receipt. So every provider gets the same proof.

## 3. Vendor note (his law)

His vendor law allows only Caddy, Namecheap (his hands), Hetzner and his own Rust. Microsoft and Google are the CUSTOMER'S OLD providers, not Anexomail's suppliers; registering an app at them is the only way their servers let a customer give read access to his own old mailbox. By his word of 21 Dec 2026 22:25 the Microsoft registration is allowed for that single purpose (reading the customer's old mailbox during a move, read only). The Google registration is the same case and is asked of him in section 7. Nothing of Anexomail is hosted at either; no data is sent to them; the tokens live only for the move and are deleted at the end (E255 chain line).

## 4. What the customer sees: "Move in Anexomail" in every package (his line 7, 8)

One sidebar item in EVERY package (Basic, Pro, Business, Business Pro, Business Premium, Business Max). Inside it (demo first):

| Section | What it shows |
|---|---|
| Bring my mail in | choose provider, connect, choose mailboxes (Business: many), start |
| Mailbox-wise status | the 8 states of E255: not connected, copying, sign-in failed, retrying, gap found, large mail waiting, verified, cancelled |
| Folder table | per folder: on old server, copied, duplicate, too large, failed, verdict |
| My receipts | every move and every export with its signed receipt; Check receipt (kernel), Download |
| Export my data | the same screen in the other direction: files out, signed receipt |
| Managed Move-In | for a paid move: Step N of 11 (existing M2), the plan, accept |

Package difference (applied last, P10): number of mailboxes per move follows the package seats; Managed Move-In is the paid service; the self-serve way and the export are for every package.

## 5. What the Hub sees (his line 9), Hub lane, own install

| Hub part | What | Rule |
|---|---|---|
| Managed Move-In card (GREEN, M5) | counts only | unchanged |
| PHASE 1: Staff queue screen | case number, mailbox number, state, clock, overdue, assignee as a hash | no company name, no address, no mail content, no password; demo FIRST |
| Look inside one move | only after the customer's passkey approval (existing consent door), every look a chain line | unchanged rule |
| Export requests | counts and states only | Hub U13 |

## 6. The 10-day plan (proposal; his word decides the order)

| Day | Part | Side | Output |
|---|---|---|---|
| 1 | PHASE 1: Hub staff queue demo + customer "Move in Anexomail" demo (8 states, folder table, receipts) | Hub + awam demos | two demos, no code |
| 2 | Rust worker part 2: report EXISTS per folder, call refresh, sign the move head (Ed25519 AND ML-DSA-65) | awam Rust | E255 fully wired |
| 3 | Attachment files to the Storage Box with ClamAV (AWL-MI1) + storage pool check (AWL-MI3) | awam Rust + SQL | full mail, not names only |
| 4 | Google: OAuth sign-in, IMAP XOAUTH2, daily 2,500 MB budget planner | awam Rust | Gmail and Workspace move |
| 5 | Microsoft: OAuth sign-in (Entra app), IMAP XOAUTH2 or Graph, tenant admin consent | awam Rust | Microsoft 365 move |
| 6 | Contacts and calendars: CardDAV, CalDAV, Google and Microsoft APIs, VCF and ICS import | awam Rust + SQL | contacts and calendar move |
| 7 | File import: MBOX, EML, PST, VCF, ICS, CSV (Proton, old Exchange, any other) | awam Rust | every other provider |
| 8 | Export (AW-DX): the same engine out, signed manifest, receipts | awam Rust + SQL | one-click export |
| 9 | "Move in Anexomail" screens in every package (after the demo is approved) + the Hub staff queue screen (Hub lane) | awam + Hub | screens wired |
| 10 | Post-switch fetch window (delta pass after MX), Article 28 items (tokens deleted, copies removed), full audit, live looks | awam + Hub | GREEN with his pastes |

Honest note: each day is a target, not a promise; a day closes only with tests, his install and the live look. If one provider takes longer (Google review of the OAuth app can take days outside our control), the others go on.

## 7. Open questions for him

1. Google: may Anexomail register a Google Cloud project (OAuth client) only to read the customer's old Gmail/Workspace mailbox during a move? (Same case as his Microsoft yes.)
2. The sidebar name: "Move in Anexomail" exactly as he wrote, or "Move to Anexomail"?
3. Which day first: PHASE 1 demos (proposed) or the Rust worker?
