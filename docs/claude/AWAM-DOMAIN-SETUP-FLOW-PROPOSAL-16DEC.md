
# Awam: one clean company setup flow on the Domains page (PROPOSAL, 16 Dec 2026, NOT BUILT)

His word (16 Dec 01:40 PKT): the company sign-in step sits in an awkward place (Account page) and confuses the user; "Create your company account" must live INSIDE Domains, one clean section that says plainly: first the domain is verified, then this step, then mailbox, company aliases, everything working. Discuss first, web research.

What the big products do (pages read 16 Dec 2026, own words):
- Zoho Mail: 1 verify the domain (TXT, CNAME or HTML), 2 add or import users (and group accounts), 3 MX, 4 SPF, 5 DKIM, 6 optional migration.
- Microsoft 365 guided setup: 1 add domain, 2 verify (TXT, or Domain Connect), 3 add users (licence given, credentials shared after), 4 connect the domain (DNS records, "add records for me").
- Google Workspace setup FAQ: verify the domain, then create users, then set up Gmail (MX); aliases are added per user afterwards.
Common pattern: ONE guided checklist, numbered, each step unlocks the next, users and their addresses are made in the same place as the domain, the person's sign-in is the company address from the start.

Proposed Anexomail flow (Domains page, one section "Set up your company email", 4 numbered steps, each shows Done / Next / Locked):
1. Add your domain (exists today).
2. Verify it: the five records with live ticks from the domain's own nameservers (exists today; Back button exists).
3. Create your company address (NEW place): "name@yourcompany.com" for yourself; one button does BOTH: makes the mailbox with you as owner AND turns it on as your company sign-in name (today two places: Domains mailbox + Account page "Add company address").
4. Add your team and aliases: mailboxes for people (invitation, no password handed over), shared and alias addresses; each person signs in with name@yourcompany.com.
The Account page keeps only a read-only line ("You sign in as name@yourcompany.com and name@anexomail.com, same account") with Remove; no Add button there.
Locked steps say why in one plain sentence (e.g. "Verify your domain first").

Open (his word needed before any code, UI law): the wording of the section title and the 4 step lines; whether step 3 turns the sign-in name on automatically (proposed: yes, with a one-line notice); demo first.

## UPDATE 16 Dec 2026 01:5x PKT: his answer on the 4 steps, the form, the Hub, the addresses (PROPOSAL, NOT BUILT)

HIS WORDS (01:54): step 1 Add your domain and step 2 Verify it AGREED, INTACT. Step 3: what already exists (Domains page mailbox + Account page sign-in name) is brought to ONE place inside Domains, as a FORM "Create your company account"; after submit it reaches the section that already exists in the Hub, discussed in detail with him first; user and Hub must match, no conflict. Every sidebar page gets an address like the Hub (commandcenteros.anexomail.com/dashboard): anexomail.com/dashboard, anexomail.com/domains and so on. Perfect means the user never sees a loophole: the mailbox is handed over WORKING, everything is made inside.

SIGN-IN LOOK (his paste 01:54, read only): name active, check ok, no off reason, engine knows the resolve door, no engine error line about it, last real sign-in of the account 16 Dec 01:23 PKT (before his try at about 01:40). So the server side is ready and his try never reached a successful sign-in; no failure is logged by design (a wrong password is not logged). The cause is still not proven: his exact screen text or a screenshot decides. NOT GREEN.

WORLD FORMS READ (16 Dec): Microsoft 365 Add a user (first name, last name, display name, username + domain picker, auto password and change at first sign-in, licence, optional role and profile, review, finish page); Zoho Mail Add user (first, last, username + domain, password or auto, role, send credentials by email, change at first login, aliases, groups); Google Workspace Add new user (first, last, primary email + domain, secondary email where details go, phone, optional unit, photo, password; Copy Password or Preview And Send; reset link valid 48 hours). All three hand a password to the admin. Anexomail does NOT (passkey and invitation law): that is the one place we are better.

PROPOSED FORM "Create your company account" (step 3, inside Domains, shown only when step 2 is all green):
1. Your company address: [ name ] @ [domain picker, verified domains only] with a live line "available" or the plain reason.
2. Display name (filled from the account name, editable).
3. Use this address to sign in (switch, ON by default for Business packages; Basic and Pro do not see the switch).
4. Button: Create my company account. One server call does everything in one transaction: mailbox (owner = you), sign-in name, a welcome mail INTO the new mailbox, and a test delivery from mail.anexomail.com to it.
5. Finish card: "name@company.com is ready" with four live ticks (mailbox made, mail delivered, sign-in name on, passkey offered); buttons Open mailbox and Add your team. If any tick fails, the card says it in one line and offers Retry; nothing half made stays behind.
Step 4 (team and aliases) uses the same form shape for each person, but the person gets an INVITATION link to set their own passkey, never a password.

HUB MATCH (read in admin-desk code, nothing changed): the Hub by its own law sees COUNTS ONLY of customers (customers.rs, deliverability.rs: never a company name, domain or email) and sees one company's details only with the customer's consent (Customer data access, consent_cp.rs) or a confirmed case (Company confirmation, case_company.rs). A "Managed Move-In" card exists in the Hub sidebar but is NOT wired yet. Proposal: (a) the form result reaches the Hub as numbers only in Customers and plans and Deliverability (domains added, verified, company accounts made, setups that failed and why, by code); (b) a FAILED setup can open a support case on the customer's button "Ask Anexomail to help", and only then the Hub sees that one company through the consent door; (c) Managed Move-In becomes the Hub place for those requests. The Hub never writes into a customer company directly (one awam door, ORG-S4 lane). His word decides (a), (b), (c).

ADDRESSES: today awam pages live under /app (anexomail.com/app/domains). His wish: anexomail.com/domains like the Hub. Proposal: the new short address for every sidebar page, the old /app address redirects for ever so no saved link breaks; the landing page / and /plans, /auth, /billing-policy keep their names; a clash check of every name first. A separate small step, his word decides when.

## FINAL PROPOSAL 16 Dec 2026 02:1x PKT (his 02:08 word: the form DONE, short addresses DONE, Hub = stay inside the Hub; every line written; checklist AUTH-65..76)

1. PARKED: his own company-address sign-in (AUTH-76). Server side ready. Return to it after this work, with his screenshot.
2. Step 1 Add your domain: as today, intact.
3. Step 2 Verify it: five records with live ticks, as today, intact.
4. Step 3 Create your company account: ONE place, inside Domains (AUTH-65). Account page: one read-only line plus Remove, no Add.
5. Field: company address = name @ verified-domain picker + live availability line (AUTH-66).
6. Field: display name, prefilled, editable (AUTH-67).
7. Switch: Use this address to sign in, ON on the four Business packages, hidden on Basic and Pro (AUTH-68).
8. Opens only after five green ticks; a closed step says why in one sentence (AUTH-69).
9. One button, one transaction: mailbox + owner + sign-in name + welcome mail + test delivery; nothing half made (AUTH-70).
10. Finish card with four live ticks and Retry (AUTH-71).
11. Step 4 team: same form per person, invitation and own passkey, never a password (AUTH-72).
12. HUB, decided by research and his rule "stay inside the Hub": ZERO Hub code. The Hub card Deliverability already counts domains, pending or verified, SPF DKIM DMARC MX, pending over 7 days, companies failing and signals, numbers only (read in admin-desk/server/src/deliverability.rs). That IS option (a), already built (AUTH-73).
13. HELP: Ask Anexomail to help on a failed setup; staff look only through the existing Customer data access door after the customer's passkey approval, the Microsoft Customer Lockbox pattern (AUTH-74). That is option (b) with nothing new in the Hub.
14. Option (c) Managed Move-In: NOT now, it would need new Hub code; only if truly needed later, on his word.
15. Short addresses anexomail.com/<page>, old /app redirects for ever, clash check first, own small step (AUTH-75).
16. Order of building: the demo of steps 3 and 4 first (UI law, real Domains look, no mock data), then SQL (world-advanced) + Rust door + screen, then the short addresses, then back to item 1.


## 16 Dec 2026 02:42 PKT: HIS APPROVAL, TWO PHASE NAMES, RULE 52 TECHNOLOGY, CLAUDE'S ADVICE (SIDE: AWAM)

### His words, one line each (16 Dec 2026 02:42 PKT)
1. ALL 16 lines of the final proposal are APPROVED.
2. (c) Managed Move-In belongs to its OWN phase Managed Move-In (Hub side), exactly in the context written; not now.
3. Leaving the Hub work half way and coming to the awam side was good: awam loopholes are being fixed and matched with the Hub.
4. PACKAGE ISOLATION (strict): every package has its OWN way for the mailbox and the company; never mixed; screen, database and technology show EXACTLY, word for word, what each package offers.
5. COMPANY RENAME: a company that changed its name may rename its company and its company email addresses itself, on the Settings / Account page.
6. After a rename the user signs out automatically and makes a FRESH passkey (phone, laptop or computer, as on the Hub); a fresh passkey is MANDATORY.
7. All old mail and everything of the old address stays INTACT.
8. The database updates by itself, and the Hub gets an automatic record that the user took these steps.
9. The user does the same domain verification steps for the new domain (Namecheap, GoDaddy or any registrar); the user has the right to delete the old domain.
10. Verification should finish at once (he said within 1 second); the aim: the user's work must never stop.
11. Keep every package plan in front.
12. Three security rules (pasted, accepted): only the verified company OWNER may rename; the old address stays RESERVED / TOMBSTONED for ever (no other company or user can take it and receive old mail); a RENAME BRAKE (at most 1 or 2 a year, or a cooldown) so the ledger is never flooded and the Hub audit stays clean.
13. The SQL for this is part of the rename work; the way comes from web search.
14. Three-step zero-friction flow (pasted, accepted): 1 Settings, type the new name, Save & update; 2 automatic sign-out and the passkey setup opens at once; 3 straight back into the inbox with everything intact, database and Hub updated with no admin approval to wait for.
15. The demo is in the ORIGINAL colours.

### Phase names (written into the blueprint, original number P9 AW-ONB, brought forward by his word; NO new number)
- AW-DOMAIN-SETUP = Domains steps 3 and 4, checklist AUTH-65..75, the 16 approved lines above.
- AW-RENAME = company and company email rename, checklist AUTH-77..90 (planned, gate ids join their code).
- Order: AW-DOMAIN-SETUP first, then AW-RENAME, then back to AUTH-76 (his own sign-in try).

### Rule 52 technology of both phases
- Rust, Tokio, Axum doors; WebTransport first with the signed HTTP/3 fallback; every answer carries the four proofs (Ed25519, ML-DSA-65, HMAC-SHA256, SHA-256 + SHA-512 seal) checked by the Rust WASM kernel before the screen shows it.
- PostgreSQL world-advanced SQL: ONE door per change, ONE transaction (nothing half made), forced RLS, RESTRICTIVE deny, ENABLE ALWAYS walls, DDL guard, selftest with refusals, run twice, reverse test; every rename and every setup a line on the company's own SHA-256 AND SHA-512 chain (E243 org_domain_events243 pattern) with signed heads (Ed25519 AND ML-DSA-65).
- Live DNS proof only from the server's own resolver and the domain's own nameservers (no outside DNS company, vendor law), with automatic re-checks every few seconds after the user adds the records.
- Passkeys (WebAuthn, user verification required; ES256 today, ML-DSA-65 accepted when a device offers it); a FRESH passkey touch authorizes the rename; WebAuthn Signal API: signalAllAcceptedCredentials removes the old passkeys from the device's passkey list, signalCurrentUserDetails shows the new address on the new passkey (Chrome, Edge, Safari; Firefox keeps the old label).
- Sessions end for real (E233 session_end, DBSC bindings revoked); invitations for the team, never a password.

### Claude's advice, read from the repo code (16 Dec 2026)
A1. The passkey RP ID is anexomail.com (server/rust/passkey_core.rs line 125), never the company domain. A rename therefore does not technically break a passkey; the fresh passkey is a SECURITY CHOICE of his, and it is kept. To avoid locking anyone out: the rename itself is confirmed with a fresh passkey touch; then every session ends and every old passkey is switched off; the person who renamed gets ONE single-use ticket (5 minutes, this device only, bound to that rename) that opens Create passkey at once (the Hub owner-enrolment pattern); every other member signs in with password or recovery code and must make a new passkey before anything else.
A2. Old addresses: keep them delivering into the same inbox as ALIASES by default (Google Workspace offers the old domain as a domain alias when the primary domain changes), and RESERVED for ever in a tombstone table so no other company or user can ever claim them (E242 one-owner-per-address pattern). Deleting the old domain stays the user's right; the tombstone stays even then.
A3. Within 1 second: our check reads the domain's own nameservers live, so once the registrar has published the records the tick is immediate and we re-check by ourselves every few seconds; the time the registrar takes to publish is outside our control (Google says up to 48 hours, usually faster). The screen never promises a time it cannot keep.
A4. Brake: at most 2 renames per company per year with a 30-day cooldown; a refused try writes ONE ledger line per ten minutes (the E242 and E243 brake pattern).
A5. Only the company OWNER renames. NO Chairman / founder break-glass inside an awam company (founder and awam are never mixed); Anexomail support helps only through the existing Customer data access door after the owner's passkey approval.
A6. In the same transaction every member address on the old domain becomes the same local part on the new domain, every sign-in name (E242) moves with it, every member is signed out; mail, folders, attachments and contacts are never moved, only the address label.
A7. HUB: the full detail lives on the company's own chain (the company sees it in Org > Audit ledger). The Hub, by his rule "stay inside the Hub", sees it only as a NUMBER; today no existing Hub card counts renames, so his word decides: (a) no Hub change, the count shows later in the Hub census phase, or (b) one number in an existing card, which touches a frozen Hub file and needs his own line (Hub freeze law).
A8. PACKAGE CONFLICT FOUND (his word needed): the package table in SQL E201 (package_fact.own_domain_mailboxes) says ONLY Business Premium and Business Max get mailboxes on the company's own domain, while the live Domains page opens for every Business workspace (src/lib/plan-surface.ts showDomains) and he approved the sign-in switch for all four Business packages. Proposal: own company domain for Business, Business Pro, Business Premium and Business Max; Basic and Pro never (name@anexomail.com only, as E242 already says); the E201 flag is then corrected by an extension SQL. Until his word nothing changes.
A9. SQL: the rename door is a NEW world-advanced E-file (planned E244, not written until his word code kero).

### Demo (16 Dec 2026)
docs/claude/anexomail-command-center/admin-desk/demo/AWAM-DOMAIN-SETUP-AND-RENAME-DEMO-16DEC.html (private artifact for him): original awam dark tokens and the original package edge colours (Business gold, Business Pro ruby and platinum, Business Max sapphire, Basic blue, Pro violet; Business Premium grey only because its colours are not decided); package switch; Domains steps 1 and 2 as today, step 3 form (address, verified-domain picker, live availability line, display name, sign-in switch, one button, finish card with four ticks and Retry, closed state with its reason), step 4 team (invitation, own passkey), help button; Settings rename in three steps (new name, Save & update with a passkey, signed out, Create passkey, back in the inbox with everything intact); member view refused; Basic and Pro see the plan screen; a Who gets what table. TESTED (demo only): sandbox 390, 820, 1280, no sideways scroll, no page error, every flow clicked.

## 16 Dec 2026 03:0x PKT: THE WORK IN THREE SUB-PHASES (his 02:51 word), HUB CINEMATIC DEMO
P9 AW-ONB, brought forward by his word, no new number. Order strict:
- S1 COMPANY ACCOUNT (setup) = AW-DOMAIN-SETUP: AUTH-65..72 and AUTH-77. Step 3 form inside Domains (address, verified-domain picker, live availability line, display name, sign-in switch on the four Business packages, hidden on Basic and Pro), ONE button ONE transaction (mailbox with you as owner, sign-in name, welcome mail, test delivery), finish card with four live ticks and Retry, closed state with one-sentence reason; step 4 team by invitation and own passkey, never a password; strict package isolation (his word on A8: which packages get their own company domain). SQL: one new world-advanced E-file (the setup door), Rust door, screen.
- S2 COMPANY RENAME = AW-RENAME: AUTH-78..88 and AUTH-90. Owner only, fresh passkey touch, Save & update, one transaction (company name, every member address, every sign-in name, chain line), old addresses reserved for ever and delivering as aliases, every session ends, every old passkey off, a single-use 5-minute ticket opens Create passkey, Signal API, back in the inbox with everything intact, brake twice a year with a 30-day cooldown. SQL: planned E244 or the next free number at that time.
- S3 HUB, HELP AND SHORT ADDRESSES: AUTH-73, 74, 75, 89. Hub counts only, his choice (a) no Hub change or (b) ONE new card Company setup & renames (needs his own Hub-freeze line for the frozen file); help through the existing Customer data access door after the owner's passkey; short addresses anexomail.com/<page> with the old /app redirecting for ever after a clash check.
- Then AUTH-76 (his own company-address sign-in try), then ORG-S3.
HUB DEMO: docs/claude/anexomail-command-center/admin-desk/demo/HUB-DOMAIN-SETUP-RENAME-CINEMATIC-DEMO-16DEC.html (private artifact): original Hub tokens from DeskShell.tsx and DeskDeliverability.tsx (navy gradient #060B19 to #0F3460, amber corner, glass cards, #8FB8FF accent); drifting aurora, scan line, staggered reveal, rolling counters, drawn sparkline, glowing hot signal, the four checks ticking on this device (Ed25519, ML-DSA-65, SHA-256 + SHA-512 seal, witnessed 2 of 2), an animated flow Customer -> company chain -> Hub where only "+1" crosses and no name ever does, the help request waiting for the owner's passkey then opening for 60 minutes, switches for option (a) and (b) and for example numbers or empty; every number labelled EXAMPLE; motion stops under reduced motion. TESTED (demo only): sandbox 390, 820, 1280, no sideways scroll, no page error, every switch clicked.

## 16 Dec 2026 03:2x PKT: the three open decisions explained, with advice read from the code (his 03:18 word: batao aur repo codes ke mutabiq mashwara do)

1. S1 "code kero" = his permission to start the CODE of step 3 (Create your company account form inside Domains: address with the verified-domain picker, display name, the sign-in switch, ONE button that makes mailbox + owner + sign-in name + welcome mail in one transaction, finish card with four live ticks and Retry) and step 4 (team by invitation and own passkey). Read in code: the pieces already exist (org_address_create with the E243 owner rule, sign_in_name_add242, team.invites.create and the join page, E243 domain proof); what is missing is the one-transaction door that joins them (SQL, next free number at that time) and the form. ADVICE: yes, code kero; low risk, mostly joining doors that are already GREEN.
2. Hub (a) or (b). Read in admin-desk deliverability code: the Deliverability card ALREADY counts domains, verified, pending, posture and failing companies, so (a) needs ZERO Hub code and leaves the Hub freeze untouched. (b) adds one card of counts (setups, renames, brake refusals, reserved addresses, help requests); those counts exist only after S1 and S2 are built, and a Hub change needs his own unfreeze line and a backup branch. ADVICE: (a) now; (b) only after S2 is GREEN, if he still wants it (his 16 Dec 02:08 rule: stay inside the Hub, touch it only if truly necessary).
3. A8, own company domain for which packages. Read in code: E201 package_fact.own_domain_mailboxes is true only for business_premium and business_max; the live Domains page opens for every business account (Business, Business Pro, Premium, Max: showDomains); his 15 Dec 04:07 card lines promise company-address sign-in on all four Business packages. ADVICE: all four Business packages get their own company domain (that is what is live and what the card already says); E201's column keeps its meaning "mailboxes on the own domain without a mailbox cap" for Premium and Max (their card line), and a separate fact for "company domain" is added by an extension SQL in S1; no live screen changes. FOUND (bug list O-66): the Basic and Pro cards promise 1 and 3 company domains while the Domains page is hidden for them; his word decides.

## 16 Dec 2026 03:4x PKT: his word ROAD 1 for Basic and Pro, and what my live look found

His 03:41 word: road 1 (Basic 1 company domain, Pro 3, for mailboxes and aliases; sign-in stays @anexomail.com; no company-address sign-in and no rename for them); fix Basic and Pro first; a Basic test account basic.test.1@anexomail.com; look at the Pro account live and address only what is missing; write every line in the repo.

Live look, my own Chrome tab, Pro account pro.buyer2@anexomail.com (read only, closed after): the sidebar has Domains; the Domains page says 1 of 3 domains, Pro; probuyer.example.com Needs DNS 0/5 with Continue setup and the five checks; Addresses 0 of 20 mailboxes, aliases are free; Your login pro.buyer2@anexomail.com, always yours, not counted; mailbox, shared and alias kinds; no Data unavailable, no sideways scroll. So ROAD 1 IS ALREADY BUILT for a Basic or Pro account of the business kind; my O-66 line was too wide and is corrected. A Basic or Pro account of the personal kind has no Domains page by design (src/lib/plan-surface.ts showDomains) and reaches it through the existing Convert to business (src/components/site/ConvertToBusiness.tsx, E21, on Billing and Plans). Basic is not yet seen live.

Basic test account: the passkey exemption of a test account needs a name that ends in test (server/rust/passkey_core.rs is_test_account: the part before @ must end with test, after a dot, dash or underscore) AND a row in the E76 registry. basic.test.1 ends in 1, so it would be asked for a passkey at sign-in like a real customer. Asked him: basic.test (no passkey asked, like the other test accounts) or basic.test.1 (passkey asked). Work on the account stopped until his answer.

## 16 Dec 2026 04:00 PKT: his answers (Basic and Pro first)

- Test account: basic.test@anexomail.com, made working (his word: "yeh login nahi hota hai basic.test@anexomail.com is ko working banao", "haan hai"). It was deleted by E126 on his 2 Nov order; max-account.sh now makes it again in the WEB line (E76 registry, E28 seed, plan basic, company basictest.example.com, password asked once for the new account only).
- Personal-kind Basic and Pro: they follow the SAME way as the Business packages (his word: "jo tareeka business packages ka is ko bhi same wohi tareeka follow karay verna more confusion"). Done after the Basic live look, with the code that already exists.
- S1 comes AFTER Basic and Pro are GREEN (his word).
- A8 is ALREADY his decision: every Business package gets its own company domain (his 15 Dec card lines and the live Domains page); my question was wrong and is closed.
- Hub: option (a) is his word of 16 Dec 02:08 ("(a) IS RIGHT IN HIS VIEW"); closed.
- Colours: the first Basic (blue) and Pro (violet) colours are rejected ("bullshit colours"); Basic and Pro wear the SAME colours; demo docs/claude/anexomail-command-center/admin-desk/demo/AWAM-BASIC-PRO-COLOURS-DEMO-16DEC.html with options A (Hub navy, same as Business), B (Hub navy, clean blue line), C (graphite and indigo), D (light, navy text); the code changes only after his pick. The wiring stays intact (seen live).
