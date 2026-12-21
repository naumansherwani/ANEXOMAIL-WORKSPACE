
# Microsoft 365 move-in: research, Anexomail original design, checklist (22 Dec 2026)

SIDE: AWAM (migrator phase P, line 8; Hub parts only in the Hub blueprint). Phase name MMI-PRODUCT stays
parked for customers until April or May 2027; this is the engine work under it (his 22 Dec 00:51 word:
"SHURU KERO", web search, inspiration only, originality Anexomail, gates get every line).

His vendor word (21 Dec, written in MOVE-IN-ANEXOMAIL-PLAN-21DEC.md): a Microsoft app registration is
allowed ONLY to read the customer's OLD mailbox during a move. Nothing else, no other Microsoft service.

## 1. Honest count

10 web searches (about 160 result links) and 8 pages read in full on 22 Dec 2026. NOT 100 websites.
Pages read: Microsoft Learn (RBAC for Applications in Exchange Online; IMAP/POP OAuth; Graph throttling
limits), Microsoft 365 Developer Blog (mailbox import and export Graph APIs GA, 7 May 2026), Zoho blog
(EWS retirement), Google Workspace help (Azure app for advanced Exchange Online migration), Proton
support (Easy Switch for business, Microsoft). Earlier rounds (21 Dec) added BitTitan, Quest, imapsync,
Dovecot, Fastmail, Japan (LINE WORKS, Cybozu), China (Alibaba Mail, Lark), Europe (Infomaniak, IONOS).

## 2. What the world does (facts, own words)

| Who | How they read Microsoft 365 | What they move | Limits they state |
|---|---|---|---|
| Google Workspace (advanced migration) | Customer makes a single-tenant Entra app, grants admin consent, gives client id, tenant id, client secret. Graph application permissions: Calendars.Read, Contacts.Read, Directory.Read.All, Group-Conversation.Read.All, Mail.Read, MailboxFolder.Read.All, MailboxItem.Export.All, MailboxItem.Read.All, MailboxSettings.Read, Tasks.Read.All, User.Read.All | mail, calendar, contacts, tasks, group conversations | secret shown once; whole tenant readable |
| Zoho Mail | Moved its Microsoft 365 migration to Microsoft Graph | mail; In-Place Archive still on EWS (Graph lacks it) | EWS blocked from 1 Oct 2026, removed 1 Apr 2027 |
| Proton (Easy Switch business) | Admin of both sides signs in with a Microsoft 365 admin and grants Proton's own multi-tenant app | mail, contacts, calendars, all users or batches | shared mailboxes not supported; on-premises not supported |
| Microsoft (Graph import/export, GA 7 May 2026) | "granular permission scopes" for read, export, import | full-fidelity items, opaque stream, primary and shared mailboxes | archive, public folders, group mailboxes not in GA |
| IMAP with OAuth (Microsoft doc) | delegated IMAP.AccessAsUser.All, or app-only IMAP.AccessAsApp + New-ServicePrincipal + Add-MailboxPermission per mailbox | mail only | SASL XOAUTH2 |
| Exchange Online throttling | per app and mailbox: 10,000 requests per 10 minutes, 4 at a time, 150 MB upload per 5 minutes | | |
| RBAC for Applications (Exchange Online) | role + management scope limits an app to chosen mailboxes; replaces application access policies; org-wide Entra consent must be removed or the scope does nothing | | changes take 30 min to 2 h |

## 3. What every one of them has (Anexomail must have it too)

W1 admin consent once, then every listed mailbox; W2 mail, contacts, calendars; W3 batches; W4 a
per-mailbox progress view; W5 an incremental re-run before the switch; W6 shared mailboxes (Google has
it, Proton does not); W7 throttling handled (Retry-After); W8 the old mailbox keeps working until the switch.

## 4. What ONLY Anexomail will have (original, Rule 52)

| # | Anexomail original | Rule 52 technology |
|---|---|---|
| A1 | The app can read ONLY the mailboxes on the customer's own move list: we give the customer the exact RBAC for Applications commands (management scope of those mailboxes, role Application Mail.Read) and refuse to start while an org-wide Mail.Read consent is also granted (the scope would do nothing) | least privilege, Exchange RBAC for Applications |
| A2 | No client secret ever: a certificate credential whose private key is made on our server and never leaves it; the customer uploads only the public certificate | OAuth client assertion (private_key_jwt), key file mode 600 |
| A3 | Every copied message gets a line on the E255 move chain with SHA-256 AND SHA-512 of the exact bytes received, so "copied" is proven per folder (E255 verdict) | SHA-256 + SHA-512 chain, RFC 9162 receipt |
| A4 | The customer gets a signed move receipt (Ed25519 AND ML-DSA-65) that his browser checks with the Rust WASM kernel | hybrid signature, kernel verify |
| A5 | Read-only by design: we ask only read and export scopes, never write, send or delete on the old tenant; the code has no write call to Microsoft | read-only scopes, test that refuses any write verb |
| A6 | The token lives only in memory for the run and is never written to disk or a log; buffers wiped | memory-only token, wipe |
| A7 | When the move ends we tell the customer the exact command to remove our app and its scope, and the move record marks "access removed" only after his confirmation | revocation step on the chain |
| A8 | Throttle-aware: at most 3 at a time per mailbox (below Microsoft's 4), obey Retry-After, daily budget per mailbox (G8 of the earlier gap list) | Tokio, backoff |

## 5. Order of work (each a numbered line; a gate id is added WITH its code)

| Line | Work | State |
|---|---|---|
| MIG-MS-1 | IMAP SASL XOAUTH2 sign-in (works for Microsoft 365 and Google), token never logged, buffers wiped, SASL-IR and non-SASL-IR, error JSON answered with an empty line | IN CODE (server/rust/mig_imap.rs, tested) |
| MIG-MS-2 | Certificate credential: key made on our server, client assertion signed, token request to login.microsoftonline.com for the customer's tenant (A2) | next |
| MIG-MS-3 | Consent check: read the app's own granted permissions, refuse org-wide Mail.Read, run Test-ServicePrincipalAuthorization equivalent for each listed mailbox (A1) | next |
| MIG-MS-4 | Graph folder list and message export (MIME through the documented MIME endpoint; the opaque import/export stream only where we re-import into Exchange, so not used) | next |
| MIG-MS-5 | Throttle and budget (A8) | next |
| MIG-MS-6 | Contacts and calendars (VCF, ICS) | next |
| MIG-MS-7 | Chain lines and signed move receipt (A3, A4), on E255 and E253 technology | next |
| MIG-MS-8 | Revocation step (A7) | next |
| MIG-MS-9 | Customer screen and Hub queue (Hub only in the Hub blueprint, demo first, UI law) | after his word |

## 6. What needs his hands, only later

He registers nothing for us. The CUSTOMER (the company moving in) makes the app in its own Entra and
runs the RBAC commands we give it; that keeps Anexomail out of any Microsoft vendor relationship beyond
reading the old mailbox, as he ruled. If he prefers one Anexomail multi-tenant app (the Proton way, easier
for the customer), that is a vendor decision for his word.
