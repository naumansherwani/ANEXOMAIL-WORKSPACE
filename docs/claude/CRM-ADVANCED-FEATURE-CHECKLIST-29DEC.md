# CRM, his whole list without duplicates (SIDE: AWAM; 29 Dec 2026 05:22 PKT)
His exact words: docs/claude/CRM-HIS-LIST-29DEC-0522.md. Every line stands in demo V4. Nothing here is built yet; a line turns ok only when its code is found by the gate.
His orders: "IN MAIN SE DULICATE KO FLTER KERO. BAKI INTACT KERO", "IN MAIN SE KUCH FEATURES AISAY HAIN JO FUTURE MAIN ANEXOCHAT SE DIRECTLY CONNECT HOGAY", "YEH CRM MAIN JAYE GA. YEH PRICE MATRIX MAIN JAYE GA".
Laws that hold: AI is a separate product; no 2FA in awam (passkey); no outside vendor except Polar for payments; no tracking without consent; mail content never opens on our server.
Footer technology on every line: WebTransport primary, HTTP/3 fallback; answers signed Ed25519 AND ML-DSA-65, checked by the Rust WASM kernel; Rust + Tokio + Axum engine.

| No. | Group | Feature | Business | Business Pro | Business Premium | Business Max | Package said by | When | Rule 52 technology | Note | Gate id | State |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| CRM4-1 | Contacts | Contacts with the full timeline of one person: every email, call note, invoice, case | Haan | Haan | Haan | Haan | his 05:22 table | CRM | forced RLS, SHA-256 AND SHA-512 ledger | - | BL-AWAM-CRMV4-1 | planned |
| CRM4-2 | Contacts | Tags and your own fields on a contact | Haan | Haan | Haan | Haan | his 05:36 list | CRM | forced RLS, SHA-256 AND SHA-512 ledger | Today in code:: Business 25 fields | BL-AWAM-CRMV4-2 | planned |
| CRM4-3 | Contacts | Smart lists that update by themselves (segments) | Haan | Haan | Haan | Haan | his 05:36 list | CRM | forced RLS, SHA-256 AND SHA-512 ledger | - | BL-AWAM-CRMV4-3 | planned |
| CRM4-4 | Contacts | Company details filled from the company's own website | Nahi | Nahi | Haan | Haan | proposal, his decision | CRM | forced RLS, SHA-256 AND SHA-512 ledger | LinkedIn ya data bechne wali company nahi: vendor ka qanoon | BL-AWAM-CRMV4-4 | planned |
| CRM4-5 | Contacts | Duplicate finding and a data tidiness score | Haan | Haan | Haan | Haan | his 05:36 list | CRM | forced RLS, SHA-256 AND SHA-512 ledger | Duplicates aaj code mein | BL-AWAM-CRMV4-5 | planned |
| CRM4-6 | Pipeline | Visual board, drag and drop, deal values, chance per stage | Haan, 1 pipeline, 5 stages | Haan, 3 pipelines | Haan, unlimited | Haan, unlimited | his 05:22 table | CRM | idempotent moves, chained ledger | Today in code: Business 5 pipelines: CRM banate waqt Aap ki list ke mutabiq hoga | BL-AWAM-CRMV4-6 | planned |
| CRM4-7 | Pipeline | Round-robin: new leads go to the team in turn | Nahi | Nahi | Haan | Haan | his 05:22 table | CRM | idempotent moves, chained ledger | - | BL-AWAM-CRMV4-7 | planned |
| CRM4-8 | Pipeline | Response timers and escalation: a deal idle 5 or 7 days turns red, the manager is told | Nahi | Nahi | Haan | Haan | his 05:22 table | CRM | idempotent moves, chained ledger | - | BL-AWAM-CRMV4-8 | planned |
| CRM4-9 | Pipeline | Lead scoring by your own rules, by hand, no AI | Nahi | Nahi | Haan | Haan | his 05:22 table | CRM | idempotent moves, chained ledger | - | BL-AWAM-CRMV4-9 | planned |
| CRM4-10 | Automation | If this, then that: rule builder | Nahi | Haan, 50 rules | Haan, unlimited | Haan, unlimited | his 05:22 table | CRM | append-only run log, rate brake, dry run | - | BL-AWAM-CRMV4-10 | planned |
| CRM4-11 | Automation | Email sequences: Day 1, Day 3, stops on a reply | Nahi | Haan | Haan | Haan | his 05:22 table | CRM | append-only run log, rate brake, dry run | - | BL-AWAM-CRMV4-11 | planned |
| CRM4-12 | Automation | A page visit on your own site starts a sequence, only with the visitor's consent | Nahi | Nahi | Haan | Haan | proposal, his decision | CRM | append-only run log, rate brake, dry run | Consent ke baghair tracking nahi | BL-AWAM-CRMV4-12 | planned |
| CRM4-13 | Capture | Email becomes a lead | Haan | Haan | Haan | Haan | his 05:22 table | CRM | RFC 9421 signed answers, ClamAV on files | Today in code: | BL-AWAM-CRMV4-13 | planned |
| CRM4-14 | Capture | Web forms, drag and drop, on any site | Haan, 3 forms | Haan, unlimited | Haan, unlimited | Haan, unlimited | his 05:22 table | CRM | RFC 9421 signed answers, ClamAV on files | Today in code: Business 10 forms: CRM banate waqt Aap ki list ke mutabiq hoga | BL-AWAM-CRMV4-14 | planned |
| CRM4-15 | Together | Shared inbox: sales@ mail assigned to one person | Nahi | Haan | Haan | Haan | his 05:22 table | CRM | RESTRICTIVE deny per company, chained ledger | Pro card ka shared inbox (collision guard) alag cheez hai, woh waisa hi rahega | BL-AWAM-CRMV4-15 | planned |
| CRM4-16 | Together | Comments, mentions and inside notes the customer never sees | Nahi | Haan | Haan | Haan | his 05:36 list | CRM | RESTRICTIVE deny per company, chained ledger | Today in code: | BL-AWAM-CRMV4-16 | planned |
| CRM4-17 | Together | Two people write one proposal at the same time | Nahi | Nahi | Haan | Haan | proposal, his decision | CRM | RESTRICTIVE deny per company, chained ledger | - | BL-AWAM-CRMV4-17 | planned |
| CRM4-18 | Together | Call notes and call log by hand, one tap to call | Haan | Haan | Haan | Haan | his 05:36 list | CRM | RESTRICTIVE deny per company, chained ledger | - | BL-AWAM-CRMV4-18 | planned |
| CRM4-19 | ANEXOChat | Company chat messages on the same customer timeline | Nahi | Haan | Haan | Haan | proposal, his decision | with ANEXOChat (P11) | Media over QUIC (P11) | P11 ke baad | BL-AWAM-CRMV4-19 | planned |
| CRM4-20 | ANEXOChat | Video call recording and meeting notes on the same timeline | Nahi | Haan | Haan | Haan | proposal, his decision | with ANEXOChat (P11) | Media over QUIC (P11) | P11 ke baad | BL-AWAM-CRMV4-20 | planned |
| CRM4-21 | ANEXOChat | Quote and video call in one link | Nahi | Nahi | Haan | Haan | proposal, his decision | with ANEXOChat (P11) | Media over QUIC (P11) | P11 ke baad | BL-AWAM-CRMV4-21 | planned |
| CRM4-22 | Money | Quote and proposal builder linked to the deal | Nahi | Haan | Haan | Haan | his 05:22 table | CRM | dual-signed documents, RFC 9162 receipts | - | BL-AWAM-CRMV4-22 | planned |
| CRM4-23 | Money | The customer signs with a click, the deal moves by itself | Nahi | Haan | Haan | Haan | his 05:22 table | CRM | dual-signed documents, RFC 9162 receipts | - | BL-AWAM-CRMV4-23 | planned |
| CRM4-24 | Money | Invoices and payments, the payment lands on the customer record | Nahi | Nahi | Haan | Haan | his 05:22 table | CRM | dual-signed documents, RFC 9162 receipts | the money goes straight to the company's own bank account; matched by reference; states due, invoiced, paid, void | BL-AWAM-CRMV4-24 | planned |
| CRM4-25 | Money | Contract templates and renewal reminders | Nahi | Nahi | Haan | Haan | proposal, his decision | CRM | dual-signed documents, RFC 9162 receipts | - | BL-AWAM-CRMV4-25 | planned |
| CRM4-26 | Money | Customer portal: quotes, invoices, cases, documents | Nahi | Nahi | Haan | Haan | his 05:22 table | CRM | dual-signed documents, RFC 9162 receipts | - | BL-AWAM-CRMV4-26 | planned |
| CRM4-27 | Money | Your own logo on the portal and quotes | Nahi | Nahi | Haan | Haan | his 05:22 table | CRM | dual-signed documents, RFC 9162 receipts | - | BL-AWAM-CRMV4-27 | planned |
| CRM4-28 | Campaigns | Email campaigns: templates, lists, planned sending | Nahi | Haan | Haan | Haan | his 05:36 list | CRM | RFC 8058 one-click unsubscribe, DMARC RFC 9989 | Unsubscribe aur consent lazmi | BL-AWAM-CRMV4-28 | planned |
| CRM4-29 | Campaigns | WhatsApp and SMS follow-ups | Nahi | Nahi | Nahi | Nahi | never, his final word 29 Dec 06:23 | CRM | RFC 8058 one-click unsubscribe, DMARC RFC 9989 | competitors, vendor law | BL-AWAM-CRMV4-29 | planned |
| CRM4-30 | Reports | Live money screen: monthly income, open value, win rate, conversion by stage | Haan, basic | Haan, basic | Haan | Haan | his 05:36 list | CRM | signed heads over the numbers | - | BL-AWAM-CRMV4-30 | planned |
| CRM4-31 | Reports | Build your own reports | Nahi | Nahi | Haan | Haan | his 05:22 table | CRM | signed heads over the numbers | - | BL-AWAM-CRMV4-31 | planned |
| CRM4-32 | Reports | A report mailed to management every Monday | Nahi | Nahi | Haan | Haan | his 05:22 table | CRM | signed heads over the numbers | - | BL-AWAM-CRMV4-32 | planned |
| CRM4-33 | Reports | Team activity: who wrote, called and answered how much | Nahi | Haan | Haan | Haan | his 05:36 list | CRM | signed heads over the numbers | - | BL-AWAM-CRMV4-33 | planned |
| CRM4-34 | Reports | Forecast against target, per person, what moved, how right before | Nahi | Nahi | Haan | Haan | his 05:36 list | CRM | signed heads over the numbers | - | BL-AWAM-CRMV4-34 | planned |
| CRM4-35 | Large teams | Who decides, steps that must be done, competitor, shared deals | Nahi | Nahi | Haan | Haan | his 05:11 word | CRM | field rights in RLS | - | BL-AWAM-CRMV4-35 | planned |
| CRM4-36 | Large teams | Products, currencies, own records, partners, try-out copy | Nahi | Nahi | Haan | Haan | his 05:36 list | CRM | field rights in RLS | - | BL-AWAM-CRMV4-36 | planned |
| CRM4-37 | Service | Support cases on the same customer record | Nahi | Nahi | Haan | Haan | his 05:36 list | CRM | one ledger per customer | - | BL-AWAM-CRMV4-37 | planned |
| CRM4-38 | Phone | Whole CRM on the phone, notes written offline and sent later | Haan | Haan | Haan | Haan | proposal, his decision | CRM | offline queue with idempotency keys | - | BL-AWAM-CRMV4-38 | planned |
| CRM4-39 | Safety | Rights by role, and a record of who saw and changed what | Haan | Haan | Haan | Haan | his 05:36 list | CRM | AES-256-GCM per field, passkeys (WebAuthn) | Today in code: | BL-AWAM-CRMV4-39 | planned |
| CRM4-40 | Safety | Sensitive fields locked on their own (field encryption) | Nahi | Nahi | Haan | Haan | proposal, his decision | CRM | AES-256-GCM per field, passkeys (WebAuthn) | - | BL-AWAM-CRMV4-40 | planned |
| CRM4-41 | Safety | Only allowed network addresses may enter | Nahi | Nahi | Nahi | Haan | his 05:36 list | CRM | AES-256-GCM per field, passkeys (WebAuthn) | - | BL-AWAM-CRMV4-41 | planned |
| CRM4-42 | Safety | Passkey sign-in, in place of 2FA | Haan | Haan | Haan | Haan | proposal, his decision | CRM | AES-256-GCM per field, passkeys (WebAuthn) | Awam mein 2FA nahi: Aap ka 10 Nov ka qanoon | BL-AWAM-CRMV4-42 | planned |
| CRM4-43 | Enterprise | API and events to the company's own systems | Nahi | Nahi | Haan | Haan | his 05:22 table | CRM | RFC 9421 for API calls, RFC 9162 export proof | - | BL-AWAM-CRMV4-43 | planned |
| CRM4-44 | Enterprise | Single sign-on for the company (SAML) | Nahi | Nahi | Nahi | Haan | his 05:22 table | CRM | RFC 9421 for API calls, RFC 9162 export proof | - | BL-AWAM-CRMV4-44 | planned |
| CRM4-45 | Enterprise | Record export for auditors | Nahi | Nahi | Nahi | Haan | his 05:22 table | CRM | RFC 9421 for API calls, RFC 9162 export proof | - | BL-AWAM-CRMV4-45 | planned |
| CRM4-46 | Enterprise | One account, many companies and domains | Nahi | Nahi | Nahi | Haan | his 05:22 table | CRM | RFC 9421 for API calls, RFC 9162 export proof | - | BL-AWAM-CRMV4-46 | planned |
| CRM4-47 | Enterprise | Own server resources and priority support | Nahi | Nahi | Nahi | Haan | his 05:22 table | CRM | RFC 9421 for API calls, RFC 9162 export proof | - | BL-AWAM-CRMV4-47 | planned |
| CRM4-48 | Enterprise | On your own server or a private cloud | Nahi | Nahi | Nahi | Haan | his 05:22 table | CRM | RFC 9421 for API calls, RFC 9162 export proof | - | BL-AWAM-CRMV4-48 | planned |
| CRM4-49 | Enterprise | Uptime guarantee of 99.99% | Nahi | Nahi | Nahi | Haan | his 05:22 table | CRM | RFC 9421 for API calls, RFC 9162 export proof | Do server aur napa hua record pehle | BL-AWAM-CRMV4-49 | planned |
| CRM4-50 | AI product | Call transcript, summary, coaching, talk scoring | Nahi | Nahi | Nahi | Nahi | never, his final word 29 Dec 06:23 | AI product, never in awam | none | AI alag product hai: Aap ka qanoon | BL-AWAM-CRMV4-50 | planned |

## His four package lists, 29 Dec 2026 05:36 PKT (exact words: docs/claude/CRM-HIS-PLAN-CARDS-29DEC-0536.md)
His words: "YEH LIST KO STRICTLY FOLLOW KERO ... YEH PLAN CARDS MAIN ADD KERO ABHI EK ABHI AUR USE KE AAGAY COMING SOON LIKH DO ... LEKIN SIRF DUPLICATE KO FILTER KER DO". Upgrade offers when a limit is reached (5 stages, 1 pipeline, 3 forms) are in demo V4.

| Line | Package | His words | In demo V4 | On the card | State |
|---|---|---|---|---|---|
| CB-1 | Business | Full CRM with unlimited contacts and companies | People | Coming soon | planned |
| CB-2 | Business | 360° contact timeline — every email, note and call in one place | Timeline | Coming soon | planned |
| CB-3 | Business | Visual kanban sales pipeline — drag deals between stages | Deals | Coming soon | planned |
| CB-4 | Business | Up to 5 custom deal stages, one pipeline | Deals, Setup Stages | Coming soon | planned |
| CB-5 | Business | Email-to-lead conversion — every inbound email becomes a trackable lead | People, Leads | Coming soon | planned |
| CB-6 | Business | Lead capture web forms — drag-and-drop builder, embed anywhere | Setup, Lead forms | Coming soon | planned |
| CB-7 | Business | Up to 3 live web forms at a time | Setup, Lead forms | Coming soon | planned |
| CB-8 | Business | Contact tags and custom fields | Timeline, Tags | Coming soon | planned |
| CB-9 | Business | Smart segments — auto-updating contact lists by tag or field | Campaigns, Smart lists; Business: People | Coming soon | planned |
| CB-10 | Business | Deal values and weighted pipeline total | Deals | Coming soon | planned |
| CB-11 | Business | Follow-up reminders per contact and per deal | Follow-ups, Timeline | Coming soon | planned |
| CB-12 | Business | Notes and attachments on any contact or deal | Timeline, Add a note | Coming soon | planned |
| CB-13 | Business | Call logging with outcome tracking | Timeline, Call note | Coming soon | planned |
| CB-14 | Business | Team activity feed — who did what, when | Work, Activity | Coming soon | planned |
| CB-15 | Business | Basic dashboard — open deals, won deals, pipeline value | Today | Coming soon | planned |
| CB-16 | Business | User roles — admin, manager, team member | Org, Keys | Coming soon | planned |
| CB-17 | Business | Two-factor authentication for every team member | Har package: passkey | Removed | never, his final word 29 Dec 06:23 |
| CB-18 | Business | Audit log of all account activity | Org, Proof | already on the card | planned |
| CB-19 | Business | Search across contacts, deals, emails and notes | Upar ki search | Coming soon | planned |
| CB-20 | Business | Bulk contact import — CSV upload in seconds | Setup, Bring in and take out | Coming soon | planned |
| CB-21 | Business | Duplicate detection on import | Setup, Duplicates | Coming soon | planned |
| CB-22 | Business | Email open tracking on CRM-sent messages | Timeline, Mail | Left the card | never, his word 30 Dec 11:33 and 12:11 |
| CB-23 | Business | Click tracking on links in your emails | Timeline, Mail | Left the card | never, his word 30 Dec 11:33 and 12:11 |
| CB-24 | Business | Calendar view of follow-ups and reminders | Calendar | Coming soon | planned |
| CB-25 | Business | Mobile-friendly — full CRM in the browser on any phone | Phone par demo | Coming soon | planned |
| CB-26 | Business | Daily email digest of your pipeline and tasks | Setup, Daily email | Coming soon | planned |
| CB-27 | Business | File attachments up to 45MB, virus-checked before storage | Mail | already on the card | planned |
| CB-28 | Business | 1.5TB shared storage for the whole company | Mail | already on the card | planned |
| CB-29 | Business | 3TB monthly transfer for the whole company | Mail | already on the card | planned |
| CB-30 | Business | Sign in with name@yourcompany.com or name@anexomail.com — same account, once your domain is verified | Domains | already on the card | planned |
| CP-1 | Business Pro | Unlimited deal stages and up to 3 pipelines | Setup, Pipelines | Coming soon | planned |
| CP-2 | Business Pro | Email sequences — automated drip campaigns on a schedule | Follow-ups | Coming soon | planned |
| CP-3 | Business Pro | IF/THEN automation builder — "if deal idle 7 days → alert manager" | Automation | Coming soon | planned |
| CP-4 | Business Pro | Up to 50 automation rules | Automation | Coming soon | planned |
| CP-5 | Business Pro | Shared team inbox — assign incoming emails like tickets | Work, Shared work | Coming soon | planned |
| CP-6 | Business Pro | Round-robin email assignment to team members | Follow-ups, Who gets a new lead | Coming soon | planned |
| CP-7 | Business Pro | Quote and proposal builder — branded, linked to the deal | Quotes | Coming soon | planned |
| CP-8 | Business Pro | Built-in e-signature — clients sign quotes with one click | Quotes, Sign | Coming soon | planned |
| CP-9 | Business Pro | Quote status tracking — sent, viewed, signed, expired | Quotes, Other quotes | Coming soon | planned |
| CP-10 | Business Pro | Quote templates library | Quotes, Quote templates | Coming soon | planned |
| CP-11 | Business Pro | Internal notes and @mentions on any deal | Deal kholein, Mail | Coming soon | planned |
| CP-12 | Business Pro | Comments thread per deal — team discussion without leaving the CRM | Work, Shared work | Coming soon | planned |
| CP-13 | Business Pro | Sales leaderboard — calls, emails, deals won per rep | Reports, Team activity | Coming soon | planned |
| CP-14 | Business Pro | Advanced filters and saved views on the pipeline | Deals, Saved views | Coming soon | planned |
| CP-15 | Business Pro | Deal activity timeline with full history | Deal kholein, Record | Coming soon | planned |
| CP-16 | Business Pro | Email templates with merge fields — {{name}}, {{company}} | Campaigns, Templates | Coming soon | planned |
| CP-17 | Business Pro | Template library shared across the team | Campaigns, Templates | Coming soon | planned |
| CP-18 | Business Pro | Bulk email send to segments | Campaigns | Coming soon | planned |
| CP-19 | Business Pro | Web form analytics — views, submissions, conversion rate | Campaigns, Form numbers | Coming soon | planned |
| CP-20 | Business Pro | Form auto-responder emails | Campaigns, Form numbers | Coming soon | planned |
| CP-21 | Business Pro | Meeting scheduler link — clients book straight into your calendar | Calendar, Booking | Coming soon | planned |
| CP-22 | Business Pro | Post-call note form with structured fields | Timeline, Call note | Coming soon | planned |
| CP-23 | Business Pro | Pipeline conversion report — where deals stall | Reports | Coming soon | planned |
| CP-24 | Business Pro | Export contacts, deals and reports to CSV | Setup, Bring in and take out | Coming soon | planned |
| CP-25 | Business Pro | Custom pipeline fields per pipeline | Setup, Your own fields | Coming soon | planned |
| CP-26 | Business Pro | Deal assignment rules by territory or source | Follow-ups, Who gets a new lead | Coming soon | planned |
| CP-27 | Business Pro | Notifications inbox — alerts, mentions, rule triggers in one place | Today aur ghanti | Coming soon | planned |
| CP-28 | Business Pro | Everything in Business, for up to 570 users — no per-user fees | Org, Seats | already on the card | planned |
| CP-29 | Business Pro | 10TB shared storage and 28.5TB monthly transfer | Mail | already on the card | planned |
| CP-30 | Business Pro | Email attachments up to 60MB, virus-checked before storage | Mail | already on the card | planned |
| CR-1 | Business Premium | Unlimited pipelines, stages and automation rules | Setup, Pipelines | Coming soon | planned |
| CR-2 | Business Premium | Invoicing — create and send invoices straight from a deal | Quotes, Invoices | Coming soon | planned |
| CR-3 | Business Premium | Payment collection — clients pay online, payment auto-syncs to the deal | Quotes, Invoices | Left the card | never, his word 30 Dec 11:33 and 12:11 |
| CR-4 | Business Premium | Payment status tracking — paid, pending, overdue | Quotes, Invoices | Coming soon | planned |
| CR-5 | Business Premium | Recurring invoices for retainers and subscriptions | Quotes, Invoices | Coming soon | planned |
| CR-6 | Business Premium | Client portal — clients sign in to see their quotes, invoices and tickets | Quotes, Their room | Coming soon | planned |
| CR-7 | Business Premium | Portal branding with your company logo and colours | Setup, Your logo | Coming soon | planned |
| CR-8 | Business Premium | Support ticketing built into the same contact record | Timeline, Case | Coming soon | planned |
| CR-9 | Business Premium | Manual lead scoring — assign points by industry, size, behaviour | Automation, Lead points | Coming soon | planned |
| CR-10 | Business Premium | Rotating lead assignment across sales teams | Follow-ups, Who gets a new lead | Coming soon | planned |
| CR-11 | Business Premium | SLA timers on deals and tickets — breach alerts before it's too late | Automation, Timers | Coming soon | planned |
| CR-12 | Business Premium | Escalation rules — auto-escalate idle deals to management | Automation, Timers | Coming soon | planned |
| CR-13 | Business Premium | Custom report builder — drag the fields you want, save the report | Reports, Your own reports | Coming soon | planned |
| CR-14 | Business Premium | Scheduled reports — management gets numbers by email every Monday | Reports, Your own reports | Coming soon | planned |
| CR-15 | Business Premium | Revenue dashboard — MRR, win rate, average deal size | Reports, Money | Coming soon | planned |
| CR-16 | Business Premium | Forecast view — expected revenue by month, per team | Forecast | Coming soon | planned |
| CR-17 | Business Premium | API access — connect anexomail to any tool you use | Setup, Connect your systems | Coming soon | planned |
| CR-18 | Business Premium | Events — fire events to your systems on deal stage changes | Setup, Connect your systems | Coming soon | planned |
| CR-19 | Business Premium | Multi-team management with separate pipelines per team | Setup, Pipelines per team | Coming soon | planned |
| CR-20 | Business Premium | Field-level permissions — hide sensitive fields by role | Setup, Who sees what | Coming soon | planned |
| CR-21 | Business Premium | Custom objects — track anything beyond contacts and deals | Setup, Your own records | Coming soon | planned |
| CR-22 | Business Premium | Full contact, deal and activity export API | Setup, Connect your systems | Coming soon | planned |
| CR-23 | Business Premium | Data residency statement — your data stays on your own server | Setup, Where your data is | Removed | never, his final word 29 Dec 06:23 |
| CR-24 | Business Premium | Post-quantum mail keys for your mailboxes, with a key record you can check on your own device | Mail | already on the card | planned |
| CR-25 | Business Premium | Mailboxes on your company's own domain | Domains | already on the card | planned |
| CR-26 | Business Premium | Everything in lower tiers, for up to 7,000 users — no per-user fees | Org, Seats | already on the card | planned |
| CR-27 | Business Premium | 70TB shared storage for the whole company | Mail | already on the card | planned |
| CR-28 | Business Premium | 350TB monthly transfer for the whole company | Mail | already on the card | planned |
| CR-29 | Business Premium | Email attachments up to 100MB, virus-checked before storage | Mail | already on the card | planned |
| CM-1 | Business Max | Unlimited users, unlimited everything | Org, Seats | Removed | never, his final word 29 Dec 06:23 |
| CM-2 | Business Max | Single Sign-On — SAML / OIDC with your identity provider | Setup, Single sign-on | Left the card | never, his word 30 Dec 11:33 and 12:11 |
| CM-3 | Business Max | Multi-domain management — one account, many companies and domains | Setup, Many companies | Coming soon | planned |
| CM-4 | Business Max | Dedicated account manager for your company | Setup, Your account manager | Left the card | never, his word 30 Dec 11:33 and 12:11 |
| CM-5 | Business Max | Dedicated server resources — isolated performance for your account | Setup, Your own machines | Left the card | never, his word 30 Dec 11:33 and 12:11 |
| CM-6 | Business Max | 99.99% uptime SLA with service credits | Setup, Uptime guarantee | Left the card | never, his word 30 Dec 11:33 and 12:11 |
| CM-7 | Business Max | On-premise or private cloud deployment option | Setup, Your own place | Left the card | never, his word 30 Dec 11:33 and 12:11 |
| CM-8 | Business Max | Full audit log export to your SIEM | Setup, Record export | Coming soon | planned |
| CM-9 | Business Max | IP allowlisting — access only from your office networks | Setup, Allowed networks | Coming soon | planned |
| CM-10 | Business Max | Custom data retention policies per folder and per mailbox | Setup, How long to keep | Coming soon | planned |
| CM-11 | Business Max | Legal hold — lock records from deletion during disputes | Setup, Legal hold | Coming soon | planned |
| CM-12 | Business Max | Custom security review and compliance documentation pack | Setup, Security papers | Left the card | never, his word 30 Dec 11:33 and 12:11 |
| CM-13 | Business Max | White-glove migration — we import your existing CRM and mail history for you | Setup, We move you in | Left the card | never, his word 30 Dec 11:33 and 12:11 |
| CM-14 | Business Max | Custom training sessions for your team | Setup, Training | Left the card | never, his word 30 Dec 11:33 and 12:11 |
| CM-15 | Business Max | Early access to every new feature before public release | Setup, New things first | Coming soon | planned |
| CM-16 | Business Max | Feature request priority — your roadmap votes count first | Setup, New things first | Coming soon | planned |
| CM-17 | Business Max | Quarterly business review with our team | Setup, Meeting every three months | Left the card | never, his word 30 Dec 11:33 and 12:11 |
| CM-18 | Business Max | Everything in Business Premium, for unlimited users | Org, Seats | already on the card | planned |
| CM-19 | Business Max | Unlimited storage and transfer fair-use policy | Mail | Removed | never, his final word 29 Dec 06:23 |
| CM-20 | Business Max | Direct engineering support line | Setup, Direct line to engineers | Left the card | never, his word 30 Dec 11:33 and 12:11 |

## His final decisions, 29 Dec 2026 06:23 PKT
1. Second factor (CB-17): banned. His words: "YEH BAANED HAI CROSS X". Passkey stands in its place.
2. Data on your own server (CR-23): removed. His words: "YEH MISTAKE HAI IS KO SUPABASE KA HAI. YEH LINE GHALTI SE AYE HAIN IS KO REMOVE KERO DO GATES KO UPDATE KERO."
3. Unlimited everything and unlimited storage on Max (CM-1, CM-19): removed, the original Max numbers are the truth (250TB storage, 500TB transfer, unlimited users). His words: "MAX KE BARAY MAIN JO ORIGINAL LIKHAHAI WOHI SACH HAI YEH LINE REMOVE IGNORE KERO GATES KO BATAO."
4. A company's own invoices (CR-3, CRM4-24): his words: "IS KA PLAN JO DATABASE MAIN LIKHA HAI WOHI HAQEEQAT HAI TUM DEKH LENA FASILA TUM KER LENA JO ANEXOMAIL KE HAQ MAN BEST HAI." Decided by Claude on that word, from the plan already in the database (movein_payments: due, invoiced, paid, void, matched by an id; SQL E251, AD87): the customer pays straight into the company's own bank account, the invoice carries a reference, the company brings its bank file and the invoice is matched and written on the customer record. Anexomail never holds a customer's money and no outside payment company is used; Polar stays only for Anexomail's own payments.
5. WhatsApp and SMS (CRM4-29): never. His words: "BILKUL YEH MERE COMPETIOTRS HAI MAIN KYUN LUN." Stripe and LinkedIn data: never ("YEH BHI FASILA SAHI KIYA HAI").
6. AI (CRM4-50): not in this product at all. His words: "YEH HAI HI NAHI AI MERE WALAY MAIN."
7. Support access on the three cards: the words of the Support access page and of the Hub. His words: "YAR JO TUMNE SUPPORT ACCES MAIN WORDS LIKHE HAIN JO HUB MAIN LIKHA HAI WOHI SACH HAI MERA WOHI FAISLA HAI".
8. Every new feature gets its own working screen. His words: "NEW FEATURES KE LIYE SECREEN YA JO BHI HAI WOH BANAYE ADD HOGA."

## Notes for the build
- 99.99% uptime with service credits (CM-6) stays Coming soon; it needs a second server and a measured record before anybody may buy it (he gave no new word on it).
- Open and click numbers (CB-22, CB-23): only from a link, only where the reader is told; our mail carries no tracking pixel.
- The code gives Business 5 pipelines and 10 forms and Business Pro no pipeline limit today; his list (1, 3 and 3) is applied when the CRM is built.

## CRM features read on the web, 29 Dec 2026
ZoomInfo articles on Salesforce Sales Cloud and HubSpot Sales Hub, Zapier Pipedrive against Zoho, Nutshell on CRM problems, the HubSpot Sales Enterprise page. AI features were left out.

## Line by line match of his 05:22 list with the demo screens (29 Dec 05:55 word: "EK EK WORD MATCH KERO KE DEMO HAI KYA?")
Before: 36 Setup names in Business Max had an Open button with no screen behind it, and these had no screen: the shared sales@ box with one owner per mail, the customer's own page with cases, documents and payment, chance per stage on the board, the tidiness score, the drag and drop form builder, a note written without internet, an inside note with a mention.
After: every Setup name opens its own screen in every package, and all the above are screens that work in demo V4.
Not in the demo by his own laws: 2FA (10 Nov, passkey in its place), WhatsApp and SMS, Stripe, bought company profiles (vendor law), transcript, summary and coaching (separate AI product).
Coming soon with ANEXOChat (P11): chat messages, video recording, meeting notes, quote and call in one link.

## His 29 Dec 2026 06:05 fix list ("TUNE SAB KO HEARTBEAT DAI DIYA HAI AKAL KERO", "EK EK LINE READ KERO GATES KO DO")
The same rules hold for the real CRM and every Max page when they are built. Real code today: mail that leaves Anexomail carries no tracking pixel (server/rust/mail_inline_core.rs), and none may be added.
| # | Line | Gate id | State |
|---|---|---|---|
| HB-1 | Live graph and live line only on CRM Today; every other tab stays still and says Updated 2 min ago with a refresh button | BL-AWAM-CRMV4-51 | in demo V4, real code planned |
| HB-2 | At risk and Slowing always carry the reason and the last mail date, on Today and on the board | BL-AWAM-CRMV4-52 | in demo V4, real code planned |
| HB-3 | Full amounts in headers, the short k only in small cards | BL-AWAM-CRMV4-53 | in demo V4, real code planned |
| HB-4 | Month names: This month, Next month, then the month with its year | BL-AWAM-CRMV4-54 | in demo V4, real code planned |
| HB-5 | Proposal opened is counted only from the link to the buyer's own page, never from the mail; the page tells the buyer | BL-AWAM-CRMV4-55 | in demo V4, real code planned |
| HB-6 | Every number in the side menu says what it counts | BL-AWAM-CRMV4-56 | in demo V4, real code planned |
| HB-7 | 4 deals need you opens the list: which, why, and one button each | BL-AWAM-CRMV4-57 | in demo V4, real code planned |
| HB-8 | Search says companies and deals, not promises | BL-AWAM-CRMV4-58 | in demo V4, real code planned |
| HB-9 | Heavier letters and lighter grey on dark blue | BL-AWAM-CRMV4-59 | in demo V4, real code planned |
| HB-10 | Live graph can stay off, kept on the device | BL-AWAM-CRMV4-60 | in demo V4, real code planned |
| HB-11 | Money by month no longer takes the calendar's boxes | BL-AWAM-CRMV4-61 | in demo V4, real code planned |

## HIS DECISIONS ON THIS LIST, 30 Dec 2026 11:33 PKT (word for word: docs/claude/CHAIRMAN-FAISLE-30DEC-1133.md)
The rows above keep his older text as the record; the card, the price table, this list and the database change together with SQL E293.
- Never: CM-2 and CRM4-44 (single sign-on), CM-4 (account manager), CM-5 (dedicated server), CM-6 and CRM4-49 (99.99% uptime), the private cloud line, the engineer line, and the two tracking lines of Business.
- Off the card, kept inside: the security review papers (Hub blueprint), CM-13 (move-in by our team, repo only).
- Off the Premium card with nothing in its place: "Payment collection — clients pay online, payment auto-syncs to the deal". The older plan of reading bank statements is dropped too.
- Yes: CRM4-17 quote co-editing, Business Premium and Business Max only, written on both cards. Early access and the roadmap vote.
- Not answered: CM-14 (training sessions) and the quarterly review.
