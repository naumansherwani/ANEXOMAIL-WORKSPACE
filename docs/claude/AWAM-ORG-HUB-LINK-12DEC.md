
# How ORG-S3 meets the Resolution Hub (12 Dec 2026 PKT, his 19:36 question)

SIDE: AWAM main line, phase BL-AWAM-ORG sub-phase ORG-S3, and its partner ORG-S4 (Hub lane). Docs only, no code. Read in the repo, nothing guessed.

His question (19:36): this is directly connected to the Hub; if we build it, how will the same things match in the Hub; what does the Hub have now; what is added and what is not.

## 1. What already exists (read in code)

| Side | What | Where |
|---|---|---|
| Hub | A staff member asks a company for support access with a case ref, a reason and a scope: message details 60 minutes, message headers 30, message content 15 | founder-web/src/desk/DeskConsent.tsx, desk_consent_pure.ts; SQL AD20 (desk.fadm_consent) |
| Hub on the awam database (schema cp, its own lane) | The request lands in the company's inbox; a hash-chained ledger of every request; no content, name, address or money is stored | SQL AD25 (cp.consent_inbox, cp.consent_ledger) |
| Hub on the awam database | The company owner or admin approves, denies or ends the request ONLY with a one-time passkey challenge bound to that exact request (120 s, one use) | SQL AD41, control-plane/src/customer.rs, server/customer-relay |
| Awam | The customer page "Support access requests" with Approve, Deny, End access | src/routes/app.consent.tsx (anexomail.com/app/consent; not in the sidebar) |
| Awam (ORG, E224) | Break-glass grant by the company admin (5 to 240 minutes) and the lockbox door org_staff_access224: a staff look is recorded ONLY while a break-glass grant is open, as a line on the company's own chain, scopes mail_metadata, mail_content, files, admin_settings, billing | docs/cursor-work/sql/E224_org_atomic_doors.sql |
| Awam (ORG, E225) | Signed heads (Ed25519 AND ML-DSA-65), witnesses a (own server) and b (Storage Box) | E225 + server/org-witness, GREEN |

## 2. The mismatch found

Two separate doors decide the same thing today: the Hub's support request (AD20, AD25, AD41) and the company's break-glass grant (E224). They use different words for the scope (metadata, headers, content against mail_metadata, mail_content, files, admin_settings, billing) and different time limits, and neither writes into the other's record. A company could approve support on one page and see nothing on its Org chain.

## 3. ORG-S4, the match (proposal, his word decides)

1. ONE door: the company's passkey approval of a Hub support request opens the company's own window; no second approval system. Break-glass stays only for the company's own emergency (its own admin locked out).
2. Every Hub look while the window is open writes one line on the company's chain through the one awam door (org_staff_access224 or its successor). No window, no line, and the Hub must stop.
3. One list of access words and time limits for both sides (the Hub's three scopes are the base).
4. The Hub keeps its own record (cp.consent_ledger, desk ledgers). Both lines carry the same request id, so an auditor can match them; neither side writes into the other's tables.
5. End access now on either side ends both at once; the time limit ends both by itself.
6. The request, its state and End access now appear inside Org Center, Security (demo v4 shows it); the Hub shows the receipt (RFC 9162 inclusion proof) of the line it wrote.

## 4. Never added

- No Hub screen that reads company data without an open approval.
- The Hub never writes company tables directly; only through the one door.
- No outside company in between, not even as a witness.
- We never push data out of the system; a company's own security system may only ask (no outbound calls).

## 5. The world's best, in plain words, and what it gives Anexomail

- Microsoft 365: Customer Lockbox (an admin approves within 12 hours, access up to 4 hours; in E5 or an add-on). The log is searchable and exportable; the page does not describe a way for the customer to check it.
- Google Workspace: Access Approvals (an add-on; approval lasts 5, 15 or 30 days; Google may skip it in urgent cases); Access Transparency logs; no customer check described.
- Anthropic Access Transparency (beta): staff access only, a log the customer can check, one signature, no witnesses.
- Anexomail with ORG-S3 and ORG-S4: support asks first, the company approves with a passkey for 15 to 60 minutes, every look and every admin action is on the company's own chain with two signatures, two of our own witnesses, receipts, a since-your-last-visit check and a public checker page. In the pages read, no business mail workspace documents all of these together.
- Benefit: a bank, a law firm or a government supplier gets proof instead of a promise, in every audit and dispute; it is a reason to buy Business Pro, Premium and Max.

Sources: https://learn.microsoft.com/en-us/purview/customer-lockbox-requests ; https://support.google.com/a/answer/12410469 ; https://platform.claude.com/docs/en/manage-claude/access-transparency-log
