# P7.3 ORG-S3 role button: plan, feature checklist and world research (25 Dec 2026)

Side: AWAM. Button: Business Pro, Business Premium, Business Max. Business keeps its role change in Settings, Workspace. Basic and Pro never.
Road: WebTransport primary, HTTP/3 fallback; Rust + Tokio + Axum only the engine.
Demo: docs/claude/anexomail-command-center/admin-desk/demo/AWAM-ORG-S3-ROLE-BUTTON-DEMO-25DEC.html (STATE: shown, waits for his haan; the screen is NOT real code yet).
Base of the demo = the real code: app.org.members.tsx, app.org.roles.tsx, orgx_core.rs CAPS and ROLE_CARDS, SQL E232 org_member_role_set232, WhoWasWho.tsx.

## Features (gate id = the line is in the demo file today; when the real code is written the same ids are pointed at the code)
- ROLE-1 (gate id BL-AWAM-ROLE-1) Who may change whom, every refusal of E232 in plain words (self, forbidden, owner protected, admin needs owner). Engine: exists.
- ROLE-2 (gate id BL-AWAM-ROLE-2) Rights ring: which of the 10 rights open and which close, before anything happens. Data: exists (CAPS). Screen: new.
- ROLE-3 (gate id BL-AWAM-ROLE-3) Power map: everyone by role, the person moves to the new orbit in the preview. Screen: new.
- ROLE-4 (gate id BL-AWAM-ROLE-4) A fresh passkey over the exact sentence (person, from, to, time); a changed sentence is refused. SQL and engine: NEW.
- ROLE-5 (gate id BL-AWAM-ROLE-5) Reason, required for Admin. SQL: NEW.
- ROLE-6 (gate id BL-AWAM-ROLE-6) Admin for 1, 7 or 30 days that ends by itself, with its own record line (proposal: Premium, Max). SQL: NEW.
- ROLE-7 (gate id BL-AWAM-ROLE-7) A second person approves, never your own request, 24 hours (proposal: Max). SQL: NEW.
- ROLE-8 (gate id BL-AWAM-ROLE-8) Insider brake: 10 changes in 10 minutes, then a Refused line. Engine: exists (E232).
- ROLE-9 (gate id BL-AWAM-ROLE-9) Record line locked to the line before it, SHA-256 AND SHA-512, with who did it.
- ROLE-10 (gate id BL-AWAM-ROLE-10) Receipt: line, chain, RFC 9162 path, Ed25519, ML-DSA-65, outside witness (Premium, Max). Door: exists (org.chainProof). Screen: new, joins ORG-139.
- ROLE-11 (gate id BL-AWAM-ROLE-11) Who was who as a time slider that moves the map, and Play the history. Data: exists (org.membersAsOf). Screen: new.
- ROLE-12 (gate id BL-AWAM-ROLE-12) Undo is a new change with its own line; nothing is erased.
- ROLE-13 (gate id BL-AWAM-ROLE-13) Safety checks: how many can manage, temporary roles, record intact. Screen: new.
- ROLE-14 (gate id BL-AWAM-ROLE-14) Unused admin access (existing section) gets Lower the role.
- ROLE-15 (gate id BL-AWAM-ROLE-15) The person and every owner get an email. NEW.
- ROLE-16 (gate id BL-AWAM-ROLE-16) K6 closed in real code: the Team screen changes a role only through the E232 door (server/rust/team_glue.rs, team_core.rs role_door).

## Plan after his haan
1. SQL, next free E number: request table (passkey-bound sentence, reason, end time, second person), expiry job, refusals; joined to E224, E231, E232, E269; world-advanced level, selftest, CHECK file, run twice, reverse test.
2. Engine: org.members.setRole, askRole, decideRole in orgx; the caller from the token only; answers signed on the org. road.
3. Screen: the demo as real React code, 390, 820, 1200+; words from one pure file with tests.
4. K7, K8, K9, K10 closed in the same phase.
5. His one install, my live look, then GREEN.

## Findings while reading the code (K6 to K10)
- K6 CLOSED IN CODE (not installed): team.members.update wrote org_members directly, so a role change from Settings, Workspace never reached the audit ledger, had no brake, no kill switch and no recorded actor.
- K7 team.members.remove deletes the member without a line on the audit ledger.
- K8 the audit ledger has no filter for role changes (they fall under "other") and the line shows an id instead of the person.
- K9 the Members page shows "MFA on / no MFA" although Anexomail has no two-step sign-in (his 10 Nov law).
- K10 the Roles table says a Viewer cannot send mail; no such check was found in the engine's mail.send. Needs a check in the engine.

## Web search (25 Dec 2026): 55 pages opened, 48 useful, 7 without the needed text
The claim "not found elsewhere" holds only for these pages.
- Useful: Slack (change role; transfer ownership; system roles), Dropbox, Proton (user roles; business), Tuta, Infomaniak (roles; rights), DingTalk, Alibaba Cloud PDS, Huawei WeLink, China Telecom mail, Cybozu Garoon (administrators; roles), kintone (administrators; audit log; administrator types; governance guide), LINE WORKS (help zh-TW; help ja; blog), Openfind (management PDF; hybrid cloud; Mail2000 SP3), MailCloud OEK guide, Microsoft (PIM; approval workflow; Entra best practices; MCSB privileged access), Google (assign roles; multi-party approval; June 2025 update), Okta (protected actions; admin sessions), AWS TEAM, Atlassian, Zendesk, Bitwarden, 1Password, Figma, HubSpot, Zoho, GitHub (owners; sudo mode), NIST SP 800-63B-4, OWASP ASVS 5 (review), W3C Secure Payment Confirmation.
- Opened, no usable text: Feishu (two pages), GitHub audit events, BSI ORP.4, ANSSI, GitLab handbook, WebAuthn Level 3 (part read).
- Applied: fresh confirmation (GitHub, Okta, ASVS), reason and end time (Microsoft, AWS), second person and no self-approval (Google, Microsoft, AWS, Okta), email to the person (Infomaniak), important changes mailed to admins (kintone), few admins (Microsoft), review of unused power (Microsoft), signature over what was shown (W3C SPC).
- GAPS the others have and we do not: a second owner or handing the company over (Slack, GitHub, Dropbox); own custom roles (LINE WORKS, Bitwarden, Zoho). Not in P7.3; proposed for P9 people.

## Rule 52 advance technology
- WebTransport primary, HTTP/3 fallback; Ed25519 AND ML-DSA-65 (FIPS 204); SHA-256 AND SHA-512; RFC 9162 Merkle path; WebAuthn passkey bound to the shown sentence; answers checked by the Rust WASM kernel.
