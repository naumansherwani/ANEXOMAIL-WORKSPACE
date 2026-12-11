# AWAM: HOW A COMPANY GETS ITS DOMAIN AND ITS PEOPLE'S EMAIL ADDRESSES, GOOGLE AND ZOHO COMPARED, THE GAPS WE FOUND LIVE (his 11 Dec 2026 18:23 PKT order: look in live Chrome for five minutes, write the gaps in the repo, say how Anexomail becomes better than Google Workspace, make everything easy for a company's accounts and email addresses)

SIDE: AWAM main line. Nothing in this file is built. It is a note and a proposal; his word decides what is built and in which order, and a demo comes before any screen change (UI law). Written in easy words on purpose.

## 1. How Google Workspace does it (admin help pages read on 11 Dec 2026)

1. The company owner proves the domain is theirs: Google gives one long text value; the owner adds it as a TXT record at the place where the domain is kept (Namecheap, GoDaddy and so on), then presses Confirm. Google says this can take up to 72 hours and the record must stay until Google has seen it.
2. Only after that comes the mail part (MX records), on a separate help page.
3. People are added one by one, or in bulk from a CSV file (first name, last name, email address, password of at least 8 characters, organisation unit). The bulk upload does NOT send a welcome message: the admin must give each person the first password. New accounts can take up to 24 hours to show up.

## 2. How Zoho Mail does it (admin help pages read on 11 Dec 2026)

1. Four ways to prove the domain: one-click (Domain Connect, for some providers such as IONOS and GoDaddy: the owner signs in at the provider and approves), a TXT record, a CNAME record, or an HTML file (Zoho itself does not recommend the file way).
2. For a TXT or CNAME record Zoho suggests waiting about one to two hours; its own tool can check before pressing Verify.
3. Next step, mandatory: MX records (mail delivery). SPF and DKIM are on other pages. People are added one by one, by CSV or by invitation; the first user is the super administrator.

## 3. Domain Connect, the "one click" way (the standard behind Zoho's first method)

A service (an email host, say) publishes a template of the DNS records it needs. The customer signs in at their DNS host and approves once, and the records are set for them, no copying. Providers that support it sign the request and show the service's name and logo to the customer. The standard is a draft at the IETF (draft-ietf-dconn-domainconnect, revision 04 listed October 2026): it is a draft, so we write it as a draft, not as a finished standard.

## 4. What Anexomail does TODAY (read in code, seen in my own live Chrome tab on the Max test account, nothing clicked, nothing created)

GOOD, ALREADY AHEAD OF BOTH:
- The Domains page offers the company's own domain from its sign-up ("Connect maxcompany.example.com" or "Use a different domain") and a three-step guide: name the domain, add five DNS records (Name and Value to copy, with steps for the common DNS providers), watch the ticks turn green. A preview shows how the mail will look from the company's own address.
- The check is LIVE: Rust asks the domain's OWN nameservers straight away (no cache, about a third of a second), so the customer does not wait 1 to 72 hours blindly (src/routes/app.domains.tsx, server/rust/dnsauth_glue.rs, mail.domains.verify). This is better than Google's "wait up to 72 hours" and Zoho's "wait one to two hours".
- It warns when the domain already has mail elsewhere (an existing MX at Google or Microsoft would stop receiving) and merges SPF correctly (a domain can have only one SPF record). The competitor pages I read do not mention this at the moment of setup.
- Addresses come in three kinds: mailbox (one person), shared (sales@, support@), alias (free, no extra seat).
- Org has a Revoke that shows what would break before anything is closed (members revoke with blast radius), and a hash-chained audit with proofs (E224).

GAPS (G1 to G8), each seen live or in code; where it is only code, it says so:
- G1 NO WAY TO ADD A PERSON FROM THE COMPANY SCREENS. Org > Members (seen live) lists people with only a Revoke button: no Add, Invite or Import. The invitation machinery exists in Rust (team.invites.create, list, revoke, resend; the join page /join) but the only screen that uses it is /app/admin/members, which is the platform admin of the founder host: a customer who opens it sees "Platform admin is not on this package ... Organisation tools for Business sit under Org" (seen live). So a company owner has no visible button to bring an employee in.
- G2 CREATING AN ADDRESS IS NOT CREATING A PERSON. The "Create address" form takes only the domain, the part before the @, and the kind (src/lib/domains.ts useCreateAddress: domain_id, local_part, kind, alias_target). It asks for no person's name, no personal email to send an invitation to, no first login. Google asks name, email, password and unit; Zoho asks for the person and invites them. So today alex@company.com can exist without Alex knowing and without a login for Alex (how a mailbox owner first signs in is NOT proven here; it needs one read-only look).
- G3 NO BULK. No CSV import of people or addresses on any company screen (Google and Zoho both have it).
- G4 MAX SHOWS A BASIC LIMIT FOR MAILBOXES (seen live). The Max test account's Domains page says "0 of 3 mailboxes" while its dashboard says Unlimited users. In the repo SQL (sql/phase48_storage_quota.sql) the table storage_plans has rows for trial, basic, pro, business and business_pro only; I found no row for business_premium or business_max, so the plan falls back to a Basic-sized number. This is the most likely cause; it is NOT yet proven on his live database (a read-only look settles it). The numbers for Max and Premium (mailboxes, storage, attachment size) are his decision: the older proposal marks the Max storage figures as unverified, and nothing is invented here.
- G5 "SEATS USED 1/1" ON THE MAX ORG OVERVIEW (seen live). A Max company shows one seat as the limit while the card says unlimited. Same family of gap as G4 (a plan list that does not know business_max); cause not proven.
- G6 NOTHING TELLS THE COMPANY THE DOMAIN IS CONNECTED IN ONE LINE ON THE WAY OUT. Google and Zoho both end the step with a "next: activate mail" button; our page ends with ticks and the address list. A "your domain is ready, create your first person" hand-over line is missing (the Domains page has "Create your first address" in code; the person part is G1 and G2).
- G7 NO ONE-CLICK DNS (Domain Connect) YET. Zoho has it for some providers; we copy and paste five records. Since our live check is already faster than theirs, one-click would remove the last manual part. It needs the providers' approval of our template, so it is slow to win and depends on others.
- G8 THE PASSWORD IS THE ONLY START TODAY. Google's CSV flow gives each person a password that the admin passes on by hand. Anexomail has passkeys (no 2FA, by his word), so a person's first sign-in can be a link that sets a passkey, and no password is ever handed over. This is not built for employees.

## 5. How Anexomail becomes BETTER than Google Workspace and Zoho (proposals, none built)

What both of them cannot say, and we can:
1. LIVE PROOF, NOT WAITING. The ticks go green the moment the domain's own nameservers answer, so "up to 72 hours" becomes "usually minutes", seen on the screen (already built, to be kept and shown more clearly).
2. A SIGNED SETUP RECEIPT. When a domain is connected, an address is created, a person is invited or removed, the line goes on the company's own hash-chained audit (the Org chain, E224) and the company gets a receipt it can check offline (RFC 9162 inclusion proof). Google's audit pages say nothing about a proof the customer can check; this is Anexomail-only.
3. ADD A PERSON IN ONE FORM, NO PASSWORD HANDED OVER. Name, work address, the person's personal email; Anexomail makes the mailbox AND sends an invitation; the person sets a passkey on first visit. The owner never sees or sends a password. Department and role are chosen in the same form (Org departments already route mail).
4. IMPORT PEOPLE FROM A SHEET, AND FROM GOOGLE OR ZOHO. One CSV upload (same columns Google uses, so a company can export from Google and import here), with a preview that shows what will be created and what is refused before anything is made. The Managed Move-In (from 568 pounds, already sold) is the mail itself; the people list is the missing half.
5. FIRST-DAY AND LAST-DAY IN ONE CLICK. Add person: mailbox, invitation, role, department. Remove person: Revoke already shows what breaks; add "hand their mail to a colleague" and "keep a copy for 90 days" in the same step. The signed receipt (item 2) covers both.
6. ONE-CLICK DNS WHERE A PROVIDER SUPPORTS IT (Domain Connect, draft standard), with the copy-and-paste way kept for everyone else. Only after the providers accept our template; until then the live check is our edge.
7. (ONLY ON HIS WORD, IT TOUCHES DNS HOSTING) "Let Anexomail keep your DNS": the company points its nameservers at his own Rust DNS and there is no record to copy at all. His laws allow only his own Rust DNS or his Namecheap hands; this is a product decision for him, not a thing to build now.

## 6. Proposed order (his word decides; one phase at a time)

This work belongs to the sign-up and onboarding phase AW-ONB (P9 in the strict order) and to the Org area just closed, so the proposal is two numbered sub-phases there, started only when he says so and after his demo:
- ONB-1 PEOPLE (G1, G2, G3, G8 and items 3, 4, 5 above): Add person form, invitation with passkey first sign-in, CSV import with preview, remove person with hand-over. Demo first.
- ONB-2 DOMAIN (G6, G7 and items 1, 2, 6): clearer hand-over line, signed setup receipt, Domain Connect when a provider accepts.
- FIX NOW, SMALL, NOT A NEW FEATURE (G4, G5): teach the plan lists about business_premium and business_max so Max does not show Basic numbers. This needs his decided numbers for mailboxes and storage first (nothing invented) and one read-only look on his server to prove the cause. It is the same kind of fix as E219, E220 and E221 (an extension, never an edit of an applied file).
- Package decision (mine, he can change it): every package gets the Add person form and CSV import (they are the basic need of any company); the signed receipt and the "keep your DNS" idea are Premium and Max only (layer L5 of his strict table).

## 7. What I did NOT do, written honestly

I opened Domains, Org Members and the admin members page in my own new Chrome tab (read only) and closed it. I did not press Connect, Create address, Revoke or anything that writes. I did not see the five-record screen itself because it opens only after Connect (a write). The Google and Zoho pages were read through the web fetch tool (copies stored a few days ago, dates shown by the tool); I quote nothing from them.

Sources: [Google: verify your domain with a TXT record](https://knowledge.workspace.google.com/admin/domains/verify-your-domain-with-a-txt-record), [Google: add or update multiple users from a CSV file](https://knowledge.workspace.google.com/admin/users/add-or-update-multiple-users-from-a-csv-file), [Zoho Mail: domain verification](https://www.zoho.com/mail/help/adminconsole/domain-verification.html), [IETF draft Domain Connect (revision 04)](https://datatracker.ietf.org/doc/html/draft-ietf-dconn-domainconnect-04).
