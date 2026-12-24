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
- K6 GREEN 25 Dec 2026 03:53 PKT (his WEB paste, engine 9fb46d9aeb5b): team.members.update wrote org_members directly, so a role change from Settings, Workspace never reached the audit ledger, had no brake, no kill switch and no recorded actor.
- K7 CLOSED IN CODE (gate id BL-AWAM-ROLE-K7): team.members.remove goes through E224 org_member_revoke224 (ledger line, brake, owner protection, sessions ended); team_core.rs revoke_door maps every answer to plain words.
- K8 CLOSED IN CODE (gate ids BL-AWAM-ROLE-K8, K8b): kind role_changes in src/lib/org-ledger-pure.ts and in SQL docs/cursor-work/sql/E278_org_k_series_close.sql (org_export_kind231, org_export_filter231); the ledger line shows the member email (personLabel).
- K9 CLOSED IN CODE (gate ids BL-AWAM-ROLE-K9, K9b): MFA words gone from the Members page; E278 removes the admin_no_mfa signal of org_risk_scan224, clears old open alerts, a DDL guard refuses it coming back.
- K9 RAISED TO THE TOP TIER (25 Dec 04:3x, his word "kya duniya ka advance sql hai e278 agar nahi edit kero"; gate ids BL-AWAM-ROLE-K9c, K9d, K9e): every cleared alert is first archived in the append-only evidence vault org_k9_cleared278 (SHA-256 AND SHA-512 chained per company, checked by the database, address only as SHA-256, forced RLS, RESTRICTIVE deny, ENABLE ALWAYS walls, the guard watches ALTER TABLE too); parity proof against the old E231 kind function over every action on every company chain; CHECK_E278 16 rows.
- K7..K10 GREEN (25 Dec 04:3x: his SQL paste CHECK_E278 16 of 16, his WEB paste engine fb1accc7027c, my live Chrome on the Max test account; a live removal and a live Viewer refusal were not exercised). One leftover K9 sentence on the Security page Risk scan fixed in code the same hour.
- K10 CLOSED IN CODE (gate id BL-AWAM-ROLE-K10): team_glue.rs viewer_block refuses mail.send and mail.schedule for a Viewer, wired by the installer guard before every module hook (mail_glue.rs untouched).

## Web search (25 Dec 2026): 55 pages opened, 48 useful, 7 without the needed text
The claim "not found elsewhere" holds only for these pages.
- Useful: Slack (change role; transfer ownership; system roles), Dropbox, Proton (user roles; business), Tuta, Infomaniak (roles; rights), DingTalk, Alibaba Cloud PDS, Huawei WeLink, China Telecom mail, Cybozu Garoon (administrators; roles), kintone (administrators; audit log; administrator types; governance guide), LINE WORKS (help zh-TW; help ja; blog), Openfind (management PDF; hybrid cloud; Mail2000 SP3), MailCloud OEK guide, Microsoft (PIM; approval workflow; Entra best practices; MCSB privileged access), Google (assign roles; multi-party approval; June 2025 update), Okta (protected actions; admin sessions), AWS TEAM, Atlassian, Zendesk, Bitwarden, 1Password, Figma, HubSpot, Zoho, GitHub (owners; sudo mode), NIST SP 800-63B-4, OWASP ASVS 5 (review), W3C Secure Payment Confirmation.
- Opened, no usable text: Feishu (two pages), GitHub audit events, BSI ORP.4, ANSSI, GitLab handbook, WebAuthn Level 3 (part read).
- Applied: fresh confirmation (GitHub, Okta, ASVS), reason and end time (Microsoft, AWS), second person and no self-approval (Google, Microsoft, AWS, Okta), email to the person (Infomaniak), important changes mailed to admins (kintone), few admins (Microsoft), review of unused power (Microsoft), signature over what was shown (W3C SPC).
- GAPS the others have and we do not: a second owner or handing the company over (Slack, GitHub, Dropbox); own custom roles (LINE WORKS, Bitwarden, Zoho). Not in P7.3; proposed for P9 people.

## Rule 52 advance technology
- WebTransport primary, HTTP/3 fallback; Ed25519 AND ML-DSA-65 (FIPS 204); SHA-256 AND SHA-512; RFC 9162 Merkle path; WebAuthn passkey bound to the shown sentence; answers checked by the Rust WASM kernel.

## His 03:32 word (25 Dec 2026): demo preserved, feature lists, footer technology
- Demo v1 preserved word for word: docs/claude/anexomail-command-center/admin-desk/demo/AWAM-ORG-S3-ROLE-BUTTON-DEMO-V1-PRESERVE-25DEC.html (sha256 starts b3add2e06dd69c41), never edited.
- K6..K10 are NOT part of the demo: they are faults found in the OLD code while reading it for P7.3 (K = khami); K6 is fixed in code, K7..K10 close inside the P7.3 real code.
- Only Anexomail (within the 48 pages read): exact sentence bound to a fresh passkey with a forge test; rights ring before the change; power map with move preview; time slider and Play the history; record with SHA-256 AND SHA-512 plus Ed25519 AND ML-DSA-65 signature checked on the device; RFC 9162 receipt per role change; temporary Admin that ends itself with its own record line; safety checks of how many can manage.
- Others have and Anexomail has in the demo: role list with rights, change and remove, audit log, filter, second person approval (PIM style), time limited admin (PIM style), insider brake, unused admin warning, undo.
- Others have and Anexomail does NOT have yet: second owner or ownership transfer; custom roles; periodic access review; sign out on demotion; group based roles. HIS WORD NEEDED for which of these join P7.3.
- Footer technology in P7.3: Rust WASM kernel verifies answers (Ed25519 AND ML-DSA-65), passkeys, WebTransport primary with HTTP/3 fallback, TLS 1.3 AES-256-GCM X25519MLKEM768, PostgreSQL forced RLS, Merkle logs RFC 9162, SHA-256 + SHA-512, DBSC (session already device bound). Not in P7.3: MoQ (ANEXOChat), OpenPGP PQC, MTA-STS, DMARC (mail), WebCodecs.

## Demo v2 (his 03:38 word: the five the others had go into demo v2; security comes from the backend, the screen shows it organized)
- ROLE-17 (gate id BL-AWAM-ROLE-17) Owners tab: add a second owner or hand the company over; fresh passkey, 24 hour wait, any owner can stop it, the company always keeps one owner, handing over makes you Admin; every step a record line (owner.add.ask, owner.add, owner.transfer.ask, owner.transfer, owner.stop, owner.remove). Packages: Business Pro, Premium, Max. Like Google, Microsoft, Zoho.
- ROLE-18 (gate id BL-AWAM-ROLE-18) Your own roles (Roles tab): name and rights, Billing, domain proof and export of all data never given, only an owner makes or deletes, a role in use cannot be deleted, at most 20. Packages: Premium, Max. Like Microsoft, Zoho, DingTalk.
- ROLE-19 (gate id BL-AWAM-ROLE-19) Access review tab: every 90 days keep or lower for each role, reminder 7 days before, nothing lowered without a person deciding, the review is a record line. Packages: Business Pro, Premium, Max. Like Microsoft Entra.
- ROLE-20 (gate id BL-AWAM-ROLE-20) Sign out on demotion: when rights are taken away the person is signed out on other devices (always when Admin is taken away), its own record line session.end. Packages: Business Pro, Premium, Max. Like Google.
- ROLE-21 (gate id BL-AWAM-ROLE-21) Groups tab: one role for a whole team, Admin never through a group, each person who moves gets a line plus one group line, brake still counts. Packages: Premium, Max. Like Microsoft, Google.
- Demo v1 stays preserved (AWAM-ORG-S3-ROLE-BUTTON-DEMO-V1-PRESERVE-25DEC.html); v2 is the working file.
