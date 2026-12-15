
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
