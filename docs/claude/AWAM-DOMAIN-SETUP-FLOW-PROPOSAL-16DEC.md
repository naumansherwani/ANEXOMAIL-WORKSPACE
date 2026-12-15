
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
