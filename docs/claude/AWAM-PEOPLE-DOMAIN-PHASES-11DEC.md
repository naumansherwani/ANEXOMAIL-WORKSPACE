# AWAM PEOPLE, DOMAIN AND LIMITS PHASES (written 11 Dec 2026 PKT, his 18:23 and 18:41 orders; SIDE: AWAM main line; every phase below is a PROPOSAL until his "shuru kero", NOTHING here is built; his demo comes before any screen change)

READ THIS FIRST AFTER A COMPACT. These phases are PROMISED to him. They are written here so that they are never dropped, and so that a new Claude understands each problem without asking again. Where they sit in the order is fixed by his own word (18:41): FIRST the Lovable dirt is cleaned (every Bun endpoint gets its Rust twin on the footer technology, the gates on the endpoints are fixed, Bun goes to zero); THEN these phases; the small Max and Premium limit fixes come LAST because they touch the same gates the migration is already touching. He is walking this road patiently and does not want the work left half-way for something new. So nothing below jumps the queue and nothing below is forgotten.

Source of the findings: docs/claude/AWAM-USER-AND-DOMAIN-EASE-GAPS-11DEC.md (Google Workspace and Zoho compared; my own read-only live Chrome look on the Max test account; code read). Easy-word summary of the same for him is in that file.

## 1. THE ORDER (nothing moves ahead of the line before it)

| Step | What | Where in the strict file |
|---|---|---|
| 0 | Org: ORG-S1 (browser verifies Org answers), S2, S3, S4 | P7-ORG |
| 1 | The rest of the Lovable cleanup: settings, security, auth, mail, files, then ANEXOChat last; each Bun endpoint gets its Rust twin on the footer technology; gates on the endpoints; Bun to zero | P7, then P11 |
| 2 | AW-PEOPLE-A, AW-PEOPLE-B, AW-DOMAIN-A, AW-PEOPLE-C, AW-PEOPLE-D, AW-RECEIPT, AW-DOMAIN-B (this file, sections 2 to 8) | P9 AW-ONB |
| 3 | AW-LIMITS: the Max and Premium own numbers, one pass over every plan list that does not know them (section 9) | P10 with all package restrictions |
| parked | AW-DOMAIN-C keep your DNS (section 8), only on his word | not scheduled |

HOW IT IS NEVER FORGOTTEN: (1) this file; (2) one line each in docs/claude/AWAM-PHASE-ORDER-10DEC.md (P9 and P10); (3) loophole rows L10, L11, L12 and phases AWL-10, AWL-11, AWL-12 in docs/claude/AWAM-LOOPHOLE-PHASES-24NOV.md; (4) the newest records at the top of CLAUDE.md, RESUME-POINT.md, WORKING-NOW.md; (5) a rule for every Claude: when ANY area of the migration closes, read section 9's register and add every plan list of that area that does not know business_max and business_premium; when ANY P-phase closes, read this file and tell him which item is next. When a phase here STARTS, its checklist lines get gate ids (BL-AWAM-<name>-n) written WITH the code, as the Universal Law says; no gate id is written before that.

## 2. AW-PEOPLE-A "ADD A PERSON" (loophole L12; gaps G1 and G2)

PROBLEM, easy words: a company owner has no button to bring an employee in. Org > Members (seen live) lists people with only a Revoke button. The invitation machinery is in Rust (team.invites.create, list, revoke, resend; team.invite.lookup and accept; the page /join; src/lib/team.ts) but its only screen is /app/admin/members, the founder host's platform admin, which tells a customer "Platform admin is not on this package". And "Create address" (src/lib/domains.ts useCreateAddress: domain_id, local_part, kind, alias_target) makes alex@company.com without a person: no name, no personal email, no invitation, no first login. Alex is never told.
WHAT GOOGLE AND ZOHO DO: Google asks first name, last name, email, password, organisation unit. Zoho asks for the person and can invite.
WHAT WE BUILD (method): one "Add person" form (button on Org > Members for Business and above, and on Domains for the packages that use company addresses): first name, last name, work address (the part before the @ and a VERIFIED domain chosen from a list), the person's personal email (where the invitation goes; it must not be the work address), role (never owner), department (optional). A one-line preview: "Alex Khan will get alex@company.com. We email alex@gmail.example a link. Alex sets a passkey. You never see a password."
SERVER: ONE atomic SQL door in the E224 style (steel: chain lock, kill switch, the caller's role checked in the database, package seat cap with the 90 and 95 percent alerts and no block for Max, mailbox cap, create the address, create the invitation bound to that address and that personal email, add the member as invited, one line on the company chain, one line in the people history), exposed as a signed Rust procedure (org.people.add). The invitation mail uses the system sender path that team_glue.rs already has (replies go to the inviter). Invitation token: random, single use, stored only as a hash, short life (the number is his decision at phase start).
LOOPHOLES TO CLOSE IN THE SAME PHASE: domain not verified = refused; personal email already a member = refused; address already taken = refused with a plain line; an insider brake like the revoke one (too many invitations in ten minutes opens a high alert); one address cannot be given to two people; generic error text so the form cannot be used to find out who has an account (same rule as AWL-4).
PACKAGES: every package (it is the basic need of any company); only the numbers (users, mailboxes) differ and come from the package tables.
GREEN ONLY WHEN: scratch database run twice with selftest and a CHECK file; the real Rust code against a real database; his server paste; my live Chrome look at 390, 820 and 1200+ with a test person (a test personal address he names; no mail to strangers); then and only then GREEN with WIRED: YES / REAL: YES.

## 3. AW-PEOPLE-B "FIRST SIGN-IN BY PASSKEY LINK, NO PASSWORD EVER HANDED OVER" (loophole L10; gap G8)

PROBLEM, easy words: Google's bulk upload gives each person a password the admin must pass on by hand, and the upload sends no welcome message. If we copied that, the owner would see and send passwords. Anexomail already has passkeys, no 2FA by his word of 10 Nov 2026, and an email sign-in link on the sign-in page.
METHOD: the invitation link opens /join/<token> (page exists): it shows the company name, who invited, the role and the work address, then one button "Create your passkey" (WebAuthn registration), then the recovery codes are shown ONCE, then the person is in. A device without passkey support uses the existing "email me a sign-in link" road. A password is never created unless the person chooses to add one later in Settings. The accept step stays the atomic SQL door team_invite_accept; the role comes from the invitation row, never from the browser.
LOOPHOLES TO CLOSE: a reused or guessed token (long random, hashed, single use); an invitation opened by a different person (the verified email must match the invitation, team.invites.mine already reads the VERIFIED email); an expired link (a plain "ask for a new one" page that does not say whether the person exists); phishing (the page names the company and the inviter); account oracle and distinct errors (generic answers, as in AWL-4); a stolen link (the passkey is bound to the device; recovery codes shown once).
PACKAGES: every package. Works with DBSC after sign-in as everywhere else.
GREEN ONLY WHEN: the same proof as section 2, plus a real passkey made in a browser by him (his hands: his phone or key), because I cannot touch his passkeys.

## 4. AW-DOMAIN-A "AFTER THE DOMAIN: ADD YOUR FIRST PERSON" (his item 5; gap G6)

PROBLEM: when the five ticks turn green the page just ends. Google and Zoho both end the step with a next button.
METHOD: when all five DNS checks are green, show a hand-over card: "Your domain is ready. Add your first person" with a button that opens the Add person form (section 2) with this domain already chosen; the first-things-to-do list on the empty dashboard gets the same item; when a person already exists the card says "Add another". Front end only, small; it uses AW-PEOPLE-A, so it comes right after it. Demo first (UI law).
PACKAGES: every package.

## 5. AW-PEOPLE-C "IMPORT PEOPLE FROM A SHEET, WITH A PREVIEW" (gap G3)

PROBLEM: Google and Zoho both have CSV import. Anexomail has none.
METHOD: upload a CSV with the same columns Google uses (First Name, Last Name, Email Address, Org Unit Path) plus ONE new column, Personal Email (needed to send the invitation). A Password column is refused: the row says "we never take a password in a file". Step 1 is a PREVIEW table that writes nothing: each row says will create, or refused and why (duplicate, domain not verified, over the seat or mailbox cap). Step 2 confirm: each row goes through the Add person door (section 2) one by one, a downloadable result report, one line on the company chain for the batch and one per person. A company can export from Google and import here, which makes moving in easier (the Managed Move-In sells the mail move; this is the people half).
HOW BIG A FILE MAY BE is decided at phase start from the package caps and fair use; no number is invented here.
PACKAGES: every package; the caps differ.

## 6. AW-PEOPLE-D "LEAVING: HAND THE MAIL OVER, KEEP A COPY" (gap from the Google and Zoho look)

PROBLEM: Revoke already shows what would break before it closes anything (E224 door, blast radius, insider brake), which is better than the competitors. What is missing is what happens to the person's mail.
METHOD: in the Revoke step add two plain choices: hand this mailbox's new mail to a colleague, and keep a copy for a period (the period, for example 90 days, is his decision). Both are part of the same atomic door and the person's sessions are ended in the same step. The people history (E224) records who had which role on any past day.
NEEDS: reading server/rust/mail_glue.rs and the mail areas at phase start (they are part of the P7 mail migration, so this phase waits for them).
PACKAGES: every package; the retention period may differ.

## 7. AW-RECEIPT "SIGNED SETUP RECEIPT" and AW-DOMAIN-B "ONE-CLICK DNS (DOMAIN CONNECT)" (his item 6; gap G7)

AW-RECEIPT: when a domain is connected, an address is made, a person comes or goes, the line goes on the company's OWN hash-chained audit (E224 chain). The company gets a receipt it can check offline (RFC 9162 inclusion proof, head signed with Ed25519 AND ML-DSA-65 by the Rust head signer of ORG-S2). Google's audit pages say nothing about a proof the customer can check. This needs ORG-S2 first. Premium and Max only (layer L5 of his strict table). Viewer screen: his demo first.
AW-DOMAIN-B (the full method, so a new Claude can start from here):
1. At phase start READ the current Domain Connect draft (draft-ietf-dconn-domainconnect, revision 04 was listed in October 2026) and do the Rule 52 web search; it is a DRAFT, write it as a draft. Everything below that says "per the draft" is to be confirmed from its text then.
2. Discovery: when the customer types a domain, the Rust engine asks the domain's own DNS whether its DNS host supports Domain Connect (the draft describes a TXT record at a `_domainconnect` name for this; confirm), and reads that host's settings.
3. TEMPLATE: we publish our template (the five records: verify token, MX, SPF, DKIM, DMARC) as a file signed with our OWN key (Ed25519). A DNS host must accept our template first; that onboarding is slow and outside our control, so this phase starts with applying to the hosts and ends only where a host agreed.
4. FLOW: a button "Connect automatically" sends the customer to their own DNS host, they sign in there and approve once, the host sets the records, the customer comes back, and our EXISTING live check (the authoritative-nameserver check) turns the ticks green. We talk to the customer's own DNS host directly, as the standard describes; no third-party service sits in the middle (vendor ban).
5. The copy-and-paste way stays for everyone else, always.
6. HARD RULE: the existing warnings run BEFORE one-click: if the domain already has mail elsewhere, the page says so first (changing the MX would stop that mail) and the SPF merge is shown; one click must never silently overwrite a live mailbox.
PACKAGES: every package. Priority: last of the list because it depends on others.

## 8. AW-DOMAIN-C "KEEP YOUR DNS WITH ANEXOMAIL" (PARKED, only on his word)

The company points its nameservers at his own Rust DNS and there is no record to copy at all. His laws allow only his own Rust DNS or his Namecheap hands. A DNS server of his own already exists on the founder lane (a founder-dns UDP 53 rule is in the firewall list); an awam instance would be its OWN program, own keys, own list, never mixed (AWAM NO-MIX). It is a product decision (it makes Anexomail responsible for the company's whole DNS), so it is NOT scheduled. Premium and Max only if he ever says yes.

## 9. AW-LIMITS "MAX AND PREMIUM OWN NUMBERS" (loophole L11; gaps G4 and G5), AT THE END

HIS QUESTION (18:41): Max is taken from the Business Pro package, how does it get its own individuality? ANSWER, written so it is not asked twice: Max starts from the Business Pro SCREENS (same rail) and becomes itself through five things, all of them data or look, none of them a rebuild: (1) its OWN NUMBERS, one row per package in the tables where numbers live (storage_plans for mailboxes, storage, attachment size; package_seat_cap for the strict 125,000 in the backend; package_fact for the "Unlimited users" card; the price row 125,000 pounds); (2) its OWN PLAN NAME in every plan list (E219, E220, E221 did the closed lists and the activation; the lists below still do not know it); (3) its OWN LOOK (done: colours, tiles, light); (4) its OWN extra layers from the strict table (L6: Time Machine and the rest, later); (5) its own words on screens ("Unlimited users", no limit shown). Premium is the same with its own numbers, colours and layers.
WHAT IS WRONG TODAY (seen live in my own Chrome tab, 11 Dec 2026): the Max test account's Domains page says "0 of 3 mailboxes" while its card says Unlimited users; the Org overview says "Seats used 1/1". Likely cause, NOT yet proven on his live database: sql/phase48_storage_quota.sql has storage_plans rows for trial, basic, pro, business and business_pro only, none for business_premium or business_max, so a Basic-sized number is used.
WHY IT IS LAST (his word, 18:41): these are small, Max-individual things; the real work now is cleaning the Lovable dirt; when the dirt is clean every package gets its own order and these limits are fixed once for all packages. Fixing them now would mean touching the same gates twice.
THE REGISTER (every migration phase appends here; at P10 it is the to-do list). PLAN LISTS KNOWN SO FAR THAT DO NOT KNOW business_max OR business_premium:
- SQL storage_plans (mailbox limit, storage, attachment): no row for either.
- SQL chat_access (E2): Pro, Business and Business Pro only (seen live as HTTP 403 on chat.unread, 10 Dec).
- SQL get_billing_subscription (E202): answers Basic for Max and Premium (the numbers need his decided facts).
- Rust plan lists: analytics_core, cal_core, crmx_core, workx_core, mailx_core, people_core, mail_inline_core, main.rs (read-only finding of 10 Dec, to be touched area by area inside the migration, never as a separate rebuild).
- Screens: Org overview seat limit (1/1) and Domains mailbox limit (0 of 3).
- LIVE LOOK 11 Dec 2026 21:0x PKT (my own Chrome tab, Max test account, read only): these screens show a plan wall that does not know Max. Work: "Tasks and boards are a Pro+ feature" (button Try again), "Board didn't load: Chat is on Personal Pro, Business and Business Pro", Decision ledger "sits on Pro, Business and Business Pro". CRM: every panel (Relationship flow, Next, Risk radar, Timeline, Graph) says "CRM is on Pro and above" with Try again, on the top package. Safety: "Standing didn't load: Chat is on Personal Pro, Business and Business Pro" (review queue and device appeals the same). The cause is the same family as chat_access and the crmx_core / workx_core plan lists above; it is fixed AREA BY AREA inside the migration (CRM leftovers, Work, Safety), never as one plan table (his 10 Dec word). Until then these panels are an honest "not available for this plan list" wall, not mock data.
- 12 Dec 2026 01:2x PKT (E227 and E228, his word: GIVE MAX THE MAX LEVEL): DONE in SQL: resolve_plan (E227), storage_plans rows (E227), file_plan_limits and chat_phase_entitlements rows (E228), enqueue_founder_reply support rule (E228), chat_access (E226), the six closed lists (E219, E220). STILL OPEN: chat_video_allowed, chat_delete_message_48h, chat_delete_message_anytime (ANEXOChat, P11), get_billing_subscription (billing and Polar parked), plan_catalog rank and plan_interop cells (his word), personal_entitlement_sync and personal_workspace_label (personal workspace, not a business plan), the Org seat display and the Domains mailbox display (to be looked at live after E227 and E228). The plan numbers copied from Business Pro are PLACEHOLDERS until his own Max and Premium numbers.
- Lists with a fixed size seen in the ORG-S1 review: org.members returns at most 2,000 rows (server/rust/livex_glue.rs limit=2000), so a Max company above 2,000 people would see only the first 2,000 (needs paging at AW-LIMITS).
METHOD AT P10: his decided numbers first (nothing invented; the older proposal marks the Max storage figures as unverified), one read-only look on his server to prove the cause, then ONE SQL extension in the E219 to E221 style (never an edit of an applied file), then each Rust list through its own area's gate, then a live Chrome look for every package at 390, 820 and 1200+.

## 10. WHAT IS NOT DONE
No code, no SQL, no script was written for any phase in this file. The only things done are this blueprint, the loophole rows, the order line and the records. His "shuru kero" starts each phase one at a time; his demo comes first for every screen.
