# AWAM PACKAGE ORDER AND BUSINESS MAX START (his words 10 Dec 2026 00:4x PKT). Awam only. Docs, no site code.

## 1. His words, kept exact in meaning
- PRO is the ONLY awam package that is 100% GREEN (proof: docs/claude/PRO-LIVE-GREEN-26OCT.md, his word 20 Nov 05:12). It stays as it is.
- BASIC keeps the technology it runs on today.
- The LATEST technology that was promised stays (the footer list, docs/claude/AWAM-TECH-LAW-FOOTER-20NOV.md, source src/components/site/SiteFooter.tsx const stack).
- BUSINESS and BUSINESS PRO are ZERO in the repo (his word). Business MAX has almost everything unlimited.
- Everything written in the website footer comes to the other packages too.
- The awam colours stay intact; new UI is written in them.
- The awam gate is the SAME for every package. Only the decision "who gets which feature, how much" differs.
- ORDER: 1 Business MAX, 2 Business Premium, 3 Business Pro, 4 Business.
- The Delete/Export demo is RESERVED (kept, not deleted). The button name stays "Export my data".

## 2. What the repo says today (read 10 Dec, nothing changed)
| Package | In src/lib/plans.ts | State by his word |
|---|---|---|
| Basic | £40, 5 users, 15GB, 3 mailboxes | runs, keeps its technology |
| Pro | £105, 20 users, 300GB, 10 mailboxes | 100% GREEN |
| Business | £360, 60 users, 1.5TB | ZERO |
| Business Pro | £2,850, 570 users, 10TB | ZERO |
| Business Premium | not in plans.ts (code preserved, built = false) | back by his word; £21,000, 7,000 users, 70TB* (proposal section 6) |
| Business MAX | not in plans.ts | back by his word; £125,000 per month |

## 3. The order problem, said plainly
Each plan says "Everything in ..." the plan below it. Max-first therefore cannot wait for Business and Business Pro code. The way that keeps his rule "same gate, only the feature split differs": every feature is written ONCE behind the one entitlement function (src/lib/plan-surface.ts is the single place), Max gets all of it first, and the lower plans later only get a smaller list and smaller numbers. No feature is written twice.

## 4. Business MAX facts that are already decided (from AWAM-PACKAGES-PROPOSAL-07NOV.md, his words)
- £125,000 per month, FINAL (24 Nov 08:03). The card says unlimited users; backend AND SQL hold a strict cap of 125,000 users per company, reviewed per company, raised only by him. Near the cap: 90% yellow, 95% high alert, no block.
- Storage 250 TB*, attachment 250 MB*, ANEXOChat file 10 GB*, monthly transfer pool 500 TB included* (* = recommendation, not a public promise until Hetzner confirms in writing; no TB numbers on the public page).
- "Unlimited" means unlimited SEATS on the card, never unlimited storage or traffic.
- Mailboxes are created by the COMPANY for its own users, on the company's OWN domain (no @anexomail.com restriction).
- Yearly: 3 months free (the first months, shown in the billing screen as free months).
- Named migration and named support; the enterprise contract form is built in the founder workspace.
- Pool alerts 70% and 85% to the admin; at 100% big transfers slow down, mail keeps working, nothing is deleted, no surprise bill.

## 5. Web search 10 Dec (read from pages) feeding the Max checklist
- Google Workspace, Enterprise Plus page: client-side encryption, data-at-rest and processing region policies per organisational unit or group, advanced data exports, access transparency log events, security dashboards. The page lists no Plus-only support feature.
- Microsoft Purview Customer Key page: the customer controls the root keys, several data encryption policies, services need the customer's authorisation, revoking the keys leads to cryptographic deletion of the data.
- Proton for Business plans page: Enterprise adds storage as needed, several addresses per user, 10+ custom domains, a dedicated account manager; the page names no SSO, SCIM or audit log.
- Not used: the Japanese, Korean, Chinese and Taiwan sites were not searched for this phase; nothing is taken from them.

## 6. Where the checklist is
docs/claude/AWAM-MAX-FEATURE-CHECKLIST-10DEC.md (lines MX-1..MX-20). Gate ids BL-AWAM-MX-n are reserved and are added together with the code; the gate looks INTO the code for each line (Universal Law).
