# P7 and P8 audit: every line of his 25 Dec 00:01 paste matched with the repo (read only, NO code)

His words (25 Dec 2026 00:01 PKT): "YEH EK EK LINE READ KERO EK EK LINE KA EK EK WORD KO REPO MAIN CODES SE MATCH KERO ... YEH AUDIT KE BAAB MALOOM HOGA KE P7 AUR P8 MAIN KITNA HAI KYUN KE YEH DONO KAAM INTERCONNECTED HAI. MERE SE DUSCISS KIYE BINA EK BHI CODE NAHI LIKHNA HAI SIRF AUDIT KERNA HAI ... MUJHE YAAD HAI KE HUMNE ORG OPEN KIYA HUWA THA". Also: "HAMESHA P SERIES BLUEPRINT KE NAAM SE MERE PASS SEND KIYA KERO".

Method: each block of his paste (old replies of 16 to 24 Dec) is read, every claim is looked up in the code, SQL, checklists and the gate file. State words: GREEN (proof exists), IN CODE (written, not proven live), PLANNED (no code), SUPERSEDED (an old numbering that the current P SERIES BLUEPRINT replaced).

## A. The old order tables in his paste are SUPERSEDED, not lost
His paste carries four older numberings of the same work: (1) P1..P10 of 10 Dec, (2) P1..P11 of 10 Dec after his "P3 hai P2 nahi", (3) R1..R16 of 20 Dec (deleted by his 20:04 word, replaced by the original blueprint numbers), (4) the original-number table. The ONE current numbering is the P SERIES BLUEPRINT (P1..P12) in docs/claude/AWAM-PHASE-STATUS-TABLE-22DEC.md. Mapping of every old line:

| Old line in his paste | Today | Proof in repo |
|---|---|---|
| Max ka look, shimmer, emoji | P1, look GREEN, his own 390/820 open | rec of 24 Dec, max-skin-pure.ts |
| Test kabhi real nahi E222 | P2 GREEN | CHECK_E222 |
| Screens aur census sirf real views E223 | P3 GREEN | CHECK_E223 13 of 13 |
| Rule 52-A kernel har jawab (HMAC + SHA-2 + Ed25519 + ML-DSA-65) | P4 GREEN | ansign_core.rs, answer-verify.ts, SHA-512 pin |
| Rule 52-B WebTransport + 30 s fallback | P5 GREEN (24 Dec 22:2x) | livesse_glue.rs, live-sse.ts |
| Rule 52-C HTTP/3 + AES-256 + X25519MLKEM768 | P6 GREEN | awam-edge h3front.rs |
| Migration api() count, Org, Safety, ANEXOChat | P7 open (see section C) | ENDPOINT-PACKAGE-MAP.csv |
| Billing E223 (old name) | P8 (E256 and E250 used, not E223) | E250, E256 |
| Sign-up Google/Zoho 4 baatein | P9 open (naam ka label, password 6 to 15 PLANNED; DNS green-tick DONE in Domains; "pehle yeh kaam" list = S1 step 3/4 IN CODE) | app.domains.tsx, CompanyAccountStep.tsx |
| Premium, Business Pro, Business | P10 GREEN by his word, items open | status table |
| MoQ aur ANEXOChat | P11 open | none |
| Layer table (Hub vs awam) | every row now delivered on awam except Mailbox AW4 look (P7 wave E) and Org write doors' browser head check (ORG-138) | answer-verify.ts, orgx_glue.rs |
| R1 his own try O-44 | GREEN 14 Dec (signin-try.sh 16 OK) | AUTH-45 |
| R2 DBSC T7 | GREEN observe 14 Dec; ENFORCE code + MODE=enforce, his own line ran 24 Dec 08:58 = enforced | dbsc-mode.sh, E273 4j |
| R3 two-step 5 + social callback | DONE: two-step routes removed, social callback Rust twin | auth.ts, acctx_glue.rs |
| R4 files 11 | PLANNED (P7 wave D) | files.ts rows BUN-ONLY |
| R5 AW-DX export/delete | PLANNED; ledger export (org.export.make/fetch, E231) is GREEN, the old one-click Org export /api/org/export still BUN-ONLY | org.ts csv row |
| R6 mail areas + mailbox look | Max mailbox demo v3 IN CODE and GREEN parts; mail areas twins exist; wave E list still open | MaxMailbox.tsx |
| R7 ANEXOChat MoQ | P11 | chat.ts 141 BUN-ONLY |
| R8/R9 ORG-S3 parked, ORG-S4 | OPEN (section B) | checklist ORG-138..147 |
| R10 Bun zero | Basic 0, Pro 0, Business Pro 0; Business 12; ANEXOChat 141; Trial 1 | package-table.py |
| R11 Polar | P8 GREEN parts (section D) | billx_core.rs, polar-payment |
| R12 people and domain | P9 open | AW-PEOPLE-A..D PLANNED |
| R13/R14 Premium/Max cinematic + limits | P10 items | status table |
| R15 pinned key, poll wording, DNS swap, Time Machine | pinned key GREEN, poll wording GREEN (P5); DNS swap O-48 and AW-TIMEMACHINE PLANNED | bug list |
| R16 Trial | last | trial.ts 1 BUN-ONLY |

## B. "MUJHE YAAD HAI KE HUMNE ORG OPEN KIYA HUWA THA": YES, Org is OPEN (inside P7)
| Org sub-phase | State | Proof |
|---|---|---|
| ORG-S1 browser verifies Org answers | GREEN | ansign_core.rs /rpc/org. |
| ORG-S2 head signer + witnesses a and b | GREEN for the proven parts (signed head live waits for a real admin action, his word: customer's matter) | orghead_glue.rs, org-witness |
| ORG-S3 B-lines (export, refused lines, End access, who was who, staff list, risk scan, details) | GREEN | E231, E232, LedgerExport.tsx |
| ORG-S3 role button | PARKED, NOT IN CODE: SQL door org_member_role_set232 exists, NO Rust procedure, NO button (grep: no caller in server/rust or src) | E232 |
| ORG-S3 P-lines ORG-138..146 (signed head on screen, receipt viewer, since last visit, late state, key fingerprints, evidence pack, password/repeat export, auditor view, public checker) | PLANNED, no code | AWAM-ORG-FEATURE-CHECKLIST-11DEC.md lines 179..187 |
| ORG-S4 one door with the Hub (ORG-147) | PLANNED, Hub lane, own install | checklist line 188 |

## C. P7 = how much is left
| Item | Endpoints | State |
|---|---|---|
| Files (P7 wave D) | 11 (state, begin, chunk, transfer, mark, commit, versions, truth, safety, download, download/ack) | BUN-ONLY |
| Org one-click export (AW-DX) | 1 (/api/org/export) | BUN-ONLY (the new signed ledger export is GREEN beside it) |
| Mail areas (wave E) | twins exist; wave E list (Translate, filter rules, delete one message, Mark unread on other packages, exact received bytes) | open items |
| Org role button + ORG-138..146 | 0 Bun, all new code | PLANNED |
| ORG-S4 | Hub lane | PLANNED |
| ANEXOChat | 141 | P11 |
Total P7 Bun left on Business = 12 (files 11 + export 1). Org S3/S4 lines are new code, not Bun.

## D. P8 = how much is left
| Item | State | Proof |
|---|---|---|
| Polar engine P1..P8, E250 | GREEN | polar-payment, CHECK_E250 |
| Bun billing routes B1..B5 | GREEN (Bun change-plan only fallback, not counted) | billx_glue.rs |
| G4 setting-up screen, G11 15 min line + Hub count | GREEN | plan-setup.ts, AD24 |
| Payment receipts every package | GREEN | E250 7c, PaymentReceipts.tsx |
| Max rhythm 3/6 months + billing policy (E256) | GREEN | billx_core.rs lines 218..219 |
| Premium and Max Polar products | IN CODE (product ids in billing-products.ts and billx_core.rs) | 10 + 9 matches |
| Move-In M1..M5 | GREEN; product parked (MMI-PRODUCT, Coming soon) | E251..E253, AD82 |
| Receipt and grace mails | NOT DONE ON PURPOSE (mailout.rs line 13: Polar sends its own receipt; grace needs his word; Hub mailbox phase) | mailout.rs |
| Welcome mail | IN CODE and ON on his server, sends from hello@ which has no Hub mailbox yet | mailout.rs |

## E. HOW P7 AND P8 ARE CONNECTED (the reason of his question)
1. The one-click Org export (P7, AW-DX) and the payment receipts (P8) are both "files the customer takes away"; AW-DX should reuse the E250/E253 signed receipt technology, so P8 is the base and P7 the user.
2. The P8 receipt and grace mails and the welcome mail's replies need the Hub mailbox (hello@, billing@); the mailbox look and mail areas are P7 wave E. So the mail part of P8 waits for P7 wave E plus the Hub mailbox phase.
3. Business Bun zero (row 10) needs P7 files 11 + export 1; billing-sync is already Bun-free (P8 done), so the only Bun left on paid packages is P7.
4. AW-LIMITS (P10) needs the P8 package facts (E201/E230) and P7 files (slow-down lives in attach_glue.rs, the download door).

## F. S1 / S2 / S3 lines of his paste
| Line | State | Proof |
|---|---|---|
| S1 steps 3 and 4 (AUTH-65..72, 77) | GREEN by his word 22 Dec 09:21 (E257, E258, E259, form, invitation live; one real account through the form not made) | E257..E259, CompanyAccountStep.tsx; checklist text still says "IN CODE, NOT INSTALLED" = RECORD DRIFT, to be corrected in the next code step |
| S1 SQL number | used E257 (as planned) | E257 |
| S2 AW-RENAME AUTH-78..88, 90 | PLANNED, no code; its SQL will take the next free number (E244 is used) | checklist |
| S3 Hub option (a) AUTH-73 | true today without code (Deliverability card counts) but not marked | deliverability.rs |
| S3 help AUTH-74 | help line resolved@ IN the form (HELP_LINE); the "Ask Anexomail to help" button through Customer data access NOT built | CompanyAccountStep.tsx line 107 |
| S3 short addresses AUTH-75 | PARTLY: 12 short paths exist but they REDIRECT to /app/... (the reverse of his plan: page at /x, /app redirecting); /domains, /org, /safety missing | src/routes/dashboard.tsx, mail.tsx, ... |
| AUTH-76 his own s5try try | PARKED; axonetis.com was deleted at Namecheap, a test domain is his decision | checklist |
| Hub demo (cinematic) | demo only, Hub option (a) chosen 16 Dec | demo folder |

## G. Findings (written, not fixed: his order "no code without discussion")
1. Record drift: AUTH-65..72, 77 checklist says IN CODE NOT INSTALLED, the status table says S1 GREEN by his word.
2. Record drift: AUTH-73 (Hub option a) is true without code but marked NOT YET.
3. AUTH-75 short addresses: existing 12 short paths go the opposite direction of his 16 Dec plan; 3 paths missing.
4. ORG-S3 role button: the SQL door exists with no Rust and no screen (one half built).
5. Welcome mail from hello@ is ON while the hello@ mailbox does not exist (replies have no home): his decision.
