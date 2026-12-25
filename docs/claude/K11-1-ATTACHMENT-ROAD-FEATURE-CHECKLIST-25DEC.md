# K11.1 ATTACHMENT ROAD: THE ONE CHECKLIST (25 Dec 2026 05:5x PKT, STANDING, SURVIVES EVERY COMPACTION)

SIDE: AWAM, every package (the road is the same for all; the download ledger is Business and above). PHASE: K11.1 (S2) of the AWAM BLUEPRINT
IMPLEMENTATION ORDER (row 3b.1). ROAD: WebTransport primary, HTTP/3 fallback; engine Rust + Tokio + Axum. Built as a shared module so ANEXOChat
files (P11) use the same road later (his word).

## HIS WORDS (25 Dec 2026 05:50 PKT, copied as written, the source of this checklist)
- A1 to A9: "HAAN HAI MERI" on every line.
- Verified streaming: "HAAN HAI IS KO BHI CODES MAIN DALO BAAD MAIN ANEXOCHAT MAIN KAAM AYE GA. ISI KO WAHA PE PHIR USE KRAY GAY."
- A6 with K11.1: "DONO KAAM EK SAATH KER ONE GO MAIN".
- Old files: "PEECHAY SE BANDH KERO SQL LIKHO 1000+ LINES".
- A8: "A8 ka poora download ledger sirf Business aur upar (Business, Business Pro, Premium, Max) ke liye rakhein; Basic aur Pro mein sirf ginti (count) rakhein."
- Freeze: "UNFREEZE KERO CHAIRMAN KI HAAN HAI" (mail-attachments.ts and attach_glue.rs).
- Order: "SAB SE PEHLE YEH EK EK LINE KO ADD KERO REPO MAIN AUR EXACTLY HUMNE IS KE UPER KAAM KERNA HAI ... GATES KO SUPER STRICT KER DO ... EK EK WORD KA COMMIT SE PEHLE POOCHA JAYE GA. MAIL ATTACHMENT KI SQL KO IS NEW SQL SE JODO OLD CODES READ KERO. PLAN BANAO PHIR GATES KO CHECK LIST DO ... COMPACT HO JAYE PHIR BHI YEH TOOTAY NAHI."

## HIS WORDS (25 Dec 2026 06:08 PKT, copied as written: the three open decisions are closed)
- "Kya Aap teeno par haan dete hain: mail_glue.rs ki ek tabdeeli ke liye unfreeze, purana Bun sender har package ke liye band, aur chabi ki doosri
  copy Aap ke computer aur USB par HAAN MERE COMPUTER WOHI JO HUB AUR FOUNDER KA HAI AWAM KO BHI YEHI MILE GA HAAN HAI? REPO MAIN YEH EK EK LINE
  LIKHO GATES KO DO YEH MERI UNFREEZE PE HAAN HAIN AUR SAB PE HAAN HAI. TENNO HAAN HAI. YEH EK EK LINE GATES KO DO. AB ADVANCE CODES LIKHNA SHURU KERO."
- D1 (R1): mail_glue.rs unfrozen for ONE change: the stored file is read through the shared opener (attroad), so a sealed file goes out readable.
- D2 (R1): the old Bun sender (server/mail/attachments.ts, mail-worker.ts, routes/mail.ts) is closed for every package; mail is sent only by the engine.
- D3 (R5): the second copy of the vault key lives on HIS OWN computer, the same one that holds the Hub and founder keys, and on a USB; the awam
  key goes the same way (his word: "AWAM KO BHI YEHI MILE GA"); never on the server copy alone, never on the Storage Box.


## HIS WORDS (25 Dec 2026 06:47, 06:59, 07:00 PKT, copied as written)
- 06:47: "JO CODES LIKHEY UN KO PERSERVE KERO LEKIN LOOPHOLE HO AUTOFIX KERO BAKI KI 20LINES LIKHE KE LEKE AAO PHIR MATCH KERO TUNE GATES KO DHOKKHA NAHI DANA HAI GATES SE SARI LINES LINES KI VERIFICATION KERWAO"
- 06:59: "YEH ONE GO MAIN SAB GREEN KERNA HAI ... GATES SE VERIFICATION KERNA LAZMI HAI GATES KO HARD KERO. FOOTER KI TECHNOLOGY RULE 52 SE MATCH KERO CODES MAIN ... cryptographic YEH KYUN ADD NAHI HAI FOOTER MAIN IS KO ADD KERO"
- 07:00: "Cryptographic KE SAATH WORD ADD KERO KAUN SA AYE GA JO FOOTER KE SAATH MATCH AUR USER KO SAMJH AYE GA YEH HAI KYA KAAM KERTA HAI"
- DONE (25 Dec 07:xx): the 20 lines ATT-4..10, 18, 20..23, 27, 30, 33, 36, 37, 39, 42, 43 are in code and ok in the gate with REAL code needles (the gate now refuses a bare marker, a needle found only in a comment, an old road still present, and ATT-30 / ATT-37 unless the code census counts 0). Footer Files line: "Cryptographic proof on every file (SHA-256 + SHA-512, signed)" (SiteFooter.tsx and SQL E279 through the E275 door). OPEN, HIS HANDS: ATT-38 (install paste and the live look) and ATT-40 (the vault key copy; the script attroad-key.sh is written).

## WEB SEARCH AND RULE 52 (UNIVERSAL LAW 1000%)
- Web search features: Bao verified streaming (every chunk checked against one Merkle root before it is accepted, ranges proven alone, a bitmap for
  resume), draft-ietf-httpbis-resumable-upload-16 (downloads resume by ranges), W3C WebTransport Candidate Recommendation 30 Jul 2026 (streams).
- Rule 52 advance technology: SIXTIETH ENTRY (WHERE IT BECAME CODE: ATT-11, 12, 13, 16, 25); RFC 9162 Merkle proofs, SHA-256 AND SHA-512,
  Ed25519 AND ML-DSA-65, AES-256-GCM sealing (A6), all with the footer lines "Signatures", "Data" and "Backend Engine" (FOOTER TRUTH gate).
- Code files of this phase: server/rust/attroad_core.rs, server/rust/attroad_glue.rs, docs/cursor-work/sql/E279_attach_road_all_seal.sql,
  docs/cursor-work/sql/CHECK_E279.sql, src/lib/attach-download.ts.

## OLD CODE READ BEFORE THIS PLAN (the new code joins it, never replaces it)
- SQL E48 (org_attachment_blobs per company and SHA-256, mail_outbound_attachments, mail_attach_register, mail_attach_resolve, mail_attach_gc),
  E49 and E93 (size ceilings), E50 (inbound register), E201 package facts (25, 35, 45, 60, 100 MB), E245 (monthly transfer meter),
  E265 (attach_uploads265, attach_upload_parts265, attach_ledger265 SHA-256 AND SHA-512 chain, attach_heads265 signed heads, RFC 9162 root and
  inclusion proof, Business and above, upload only, files larger than one 8 MiB part), E99 file context, E272 photo vault (sealing pattern).
- Rust: attach_core.rs and attach_glue.rs (type policy, ClamAV INSTREAM, rel_path per company, download), attachup_core.rs and attachup_glue.rs
  (/wt/upload parts, both hashes, head signed Ed25519 AND ML-DSA-65), filex_core.rs and filex_glue.rs (P7.1: verified chunk download, safe opening),
  evidence_glue.rs (appeal evidence under ATTACH_DIR/appeals), inbound_attach.rs (writes inbound files), mail_glue.rs and mail_core.rs (read the
  stored files to build outgoing mail).
- Browser: mail-attachments.ts (single XHR upload, plain fetch download), chunked-upload.ts and chunked-upload-pure.ts (parts road),
  attach-manifest.ts (kernel recomputes the root, checks both head signatures), appeal-evidence.ts (XHR).

## FOUND WHILE READING (written before code, so nothing is a surprise later)
- R1: mail_glue.rs (CORE FREEZE, NOT unfrozen yet) and the old Bun sender (server/mail/attachments.ts, mail-worker.ts, routes/mail.ts) read the
  stored file bytes straight from the disk to build an outgoing mail. If files are sealed (A6) before these readers can open a sealed file, a sent
  mail would carry unreadable bytes. RULE: the sealer is switched on only when the gate counts ZERO plain readers (ATT-30). mail_glue.rs needs
  his unfreeze line for one change (read through the shared opener); the Bun sender leaves with K11.3 or is closed for sealed files.
- R2: inbound_attach.rs (CORE FREEZE) writes inbound files plain; it is NOT changed: the background sealer (ATT-27) seals them after they land.
- R3: E265 accepts only Business and above and only files above one part; E279 opens the same road for every package and one-part files
  without changing a single E265 row (parity proof ATT-23).

- R4 (found 25 Dec 06:0x, full sweep of every program that writes or reads the stored files): export_glue.rs (account export ZIP, NOT frozen)
  also reads the stored files and puts them in the ZIP; it must open sealed files too, or an export would carry unreadable attachments.
- R5: if the vault key is ever lost, every sealed file is lost for ever; the key needs a safe second copy before the sealer is switched on.
- R6: the transfer meter (E245) must count the plain size, not the sealed size (a sealed part is a few bytes larger).
- THE FULL SWEEP (every program that touches the stored files, searched by ATTACH_DIR, the Box path, org_attachment_blobs and rel_path):
  WRITERS: attach_glue.rs upload (unfrozen), attachup_glue.rs parts, inbound_attach.rs inbound mail (frozen, sealed after it lands by ATT-27),
  evidence_glue.rs appeal evidence. READERS: attach_glue.rs download (mail files and calendar files, calfile uses it), mail_glue.rs outgoing
  mail (frozen, R1), the old Bun sender server/mail/attachments.ts with mail-worker.ts and routes/mail.ts (old road, R1), export_glue.rs
  account export (R4). PATH ONLY (not affected by sealing): attach-gc.py cleaner, attach-check.sh. NOT THIS STORE: emoji (emoji/ folder),
  ANEXOChat attachments (own ticket store, P11). Backups and Box snapshots copy sealed bytes, which is safer.

- R7 (found in review 25 Dec 06:3x, fixed in code): a reader must never decide sealed or plain from a person's own bytes: a plain text file may begin
  with the four letters of the magic and would have been refused for ever. Now the database seal registry decides (attroad_core classify_known,
  E279 doors answer `sealed`); test: a plain file that begins with the magic is served.
- R8 (found in review, fixed in code): the E245 meter runs once per download plan, so one plan could have fetched the parts again and again. Now a
  grant serves at most three times its parts (retries and resume), then a new plan and a new meter line are needed (E279 served count, a wall
  keeps it growing; selftest refusal).
- R9 (found by the type check, fixed): the kernel answers 0 for a genuine signature; the first draft compared with true and would have refused
  every manifest. Test added for both answers.
- R10 (found in review, fixed): the installer tests every core alone with rustc and no crates; attroad_core now carries its own SHA-256 (FIPS
  vectors in its test) and a glue test proves it equals the sha2 crate.

## THE LINES (gate id BL-AWAM-ATT-n in docs/claude/TECH-LAW-GATE.json; the gate check ATTACHMENT ROAD reads every line before every commit)

### Shared road (Rust, used by mail now and ANEXOChat in P11)
ATT-1 One shared pure module for the attachment road: part plan, part hashes, RFC 9162 leaves and inclusion proofs, seal and open format, served type, plain words | server/rust/attroad_core.rs | BL-AWAM-ATT-1
ATT-2 Part size 8 MiB, one part for a small file, at most 4 to 8 streams at once, the same numbers as E265 and chunked-upload-pure.ts (a test holds them equal) | attroad_core.rs | BL-AWAM-ATT-2
ATT-3 RFC 9162 inclusion proof per part against the upload root (the same leaf and node rule as E265 attach_incl_ok265; a test vector shared by Rust, SQL and the browser) | attroad_core.rs | BL-AWAM-ATT-3

### A1 every upload, every package (WebTransport primary, HTTP/3 fallback)
ATT-4 Every package and every size uploads by parts over /wt/upload (Basic and Pro included, one-part files included) | src/lib/mail-attachments.ts | BL-AWAM-ATT-4
ATT-5 The single XHR upload is gone from mail attachments; HTTP/3 parts road only when WebTransport does not open | src/lib/mail-attachments.ts | BL-AWAM-ATT-5
ATT-6 Appeal evidence uploads by the same parts road (no XHR) | src/lib/appeal-evidence.ts | BL-AWAM-ATT-6
ATT-7 Resume: after a break the browser asks which parts are stored and sends only the missing ones | src/lib/chunked-upload.ts | BL-AWAM-ATT-7
ATT-8 The engine accepts every package and one-part files on /wt/upload, within the E201 size of the package (25, 35, 45, 60, 100 MB) | server/rust/attachup_core.rs | BL-AWAM-ATT-8

### A2 proof of every part
ATT-9 Each part SHA-256 AND SHA-512, the RFC 9162 root, the head signed Ed25519 AND ML-DSA-65, for every package (E265 rules, now for all) | server/rust/attachup_glue.rs | BL-AWAM-ATT-9
ATT-10 The browser kernel recomputes the root and checks both head signatures for every upload (attach-manifest.ts, now for every package) | src/lib/attach-manifest.ts | BL-AWAM-ATT-10

### A3 and A4 download by verified streaming (shared, ANEXOChat reuses it)
ATT-11 New WebTransport door /wt/attachdown: each part on its own stream with its SHA-256, SHA-512 and RFC 9162 inclusion proof against the SIGNED root of the upload | server/rust/attroad_glue.rs | BL-AWAM-ATT-11
ATT-12 The browser checks every part BEFORE it keeps it; one changed part stops the download at once with a plain sentence | src/lib/attach-download.ts | BL-AWAM-ATT-12
ATT-13 Resume bitmap: the browser keeps which parts are verified and asks only the missing ones | src/lib/attach-download.ts | BL-AWAM-ATT-13
ATT-14 Files stored before the parts road (no manifest) get a manifest built by the engine and signed once, so every old file downloads with proof | server/rust/attroad_glue.rs | BL-AWAM-ATT-14
ATT-15 One shared browser module for verified download, written so ANEXOChat calls it in P11 without a copy | src/lib/attach-download.ts | BL-AWAM-ATT-15

### A5 fallback
ATT-16 HTTP/3 fallback GET with a part range carries the same proof in headers; the browser never keeps an unproven byte on either road | server/rust/attroad_glue.rs | BL-AWAM-ATT-16
ATT-17 Mail attachment download uses the verified module, never a plain fetch | src/lib/mail-attachments.ts | BL-AWAM-ATT-17

### A6 sealing at rest (with K11.1, one go)
ATT-18 Each stored part sealed AES-256-GCM with its own nonce; the file key is random per company file and wrapped by the vault key; the Storage Box holds only sealed bytes | attroad_core.rs, attroad_glue.rs | BL-AWAM-ATT-18
ATT-19 A sealed file starts with a fixed magic and version; every reader opens sealed and plain files during the move, never guesses | attroad_core.rs | BL-AWAM-ATT-19
ATT-20 ClamAV scans the plain bytes in the engine BEFORE sealing; a file is never sealed unscanned while clamd is up | server/rust/attach_glue.rs | BL-AWAM-ATT-20
ATT-21 The GCM tag of every part is checked on open; a failed tag is refused and logged, the bytes never reach the browser | attroad_core.rs | BL-AWAM-ATT-21

### SQL E279 (joins E48, E50, E201, E245, E265; at least 1000 lines, world-advanced level)
ATT-22 E279 opens the E265 road to every package and one-part files through NEW rules beside E265 (E265 is never edited) | docs/cursor-work/sql/E279_attach_road_all_seal.sql | BL-AWAM-ATT-22
ATT-23 Parity proof: every E265 row, door and rule answers as before | E279 | BL-AWAM-ATT-23
ATT-24 Seal registry per blob (org, SHA-256 of the plain file, seal version, wrapped key fingerprint, part count, root), append-only, forced RLS, ENABLE ALWAYS walls | E279 | BL-AWAM-ATT-24
ATT-25 Manifest for files stored before the parts road, built once, root recomputed in SQL and equal to the engine's | E279 | BL-AWAM-ATT-25
ATT-26 Back-fill job for old files (his word: seal from behind): a job row per blob, states only forward, dry run first, one company at a time, resumable, never deletes the plain file before the sealed copy is proven | E279 | BL-AWAM-ATT-26
ATT-27 The background sealer in the engine works the job list, seals inbound files after they land (inbound_attach.rs is not changed) | server/rust/attroad_glue.rs | BL-AWAM-ATT-27
ATT-28 A8 download ledger for Business, Business Pro, Premium and Max: every download a line on a SHA-256 AND SHA-512 chain per company (who, when, file hash, outcome, failures too), no file name, no address | E279 | BL-AWAM-ATT-28
ATT-29 A8 for Basic and Pro: a count only (per company per day), no per-person line | E279 | BL-AWAM-ATT-29
ATT-30 Plain-reader census: the gate and SQL count readers that cannot open a sealed file (today 4: attach_glue download, mail_glue send, the old Bun sender, export_glue); the sealer switch stays OFF until the count is 0 (R1, R4) | E279 + docs/cursor-work/server/footer-truth.py | BL-AWAM-ATT-30
ATT-31 Drift census, self-audit, DDL guard, selftest with refusals, run twice, reverse test, CHECK_E279 (every row OK) | E279 + CHECK_E279.sql | BL-AWAM-ATT-31

### A7 safe opening, A9 limits
ATT-32 html, svg, xml, js, wasm only as a download, CSP sandbox, nosniff, RFC 6266 name (the P7.1 rule, from the shared module) | attroad_core.rs | BL-AWAM-ATT-32
ATT-33 Package sizes come only from E201 package facts; the road is the same for all | attroad_glue.rs | BL-AWAM-ATT-33

### Wiring, words, freeze, proof
ATT-34 Installer joins attroad on the ONE web line, idempotent, with a probe | docs/cursor-work/server/rust-engine-install.sh | BL-AWAM-ATT-34
ATT-35 No technology word on any screen (only plain sentences: uploading, checking, done, could not be checked) | src/lib/attach-download.ts | BL-AWAM-ATT-35
ATT-36 mail-attachments.ts and attach_glue.rs unfrozen ONLY for this step by his 05:50 words, refrozen after | docs/claude/CORE-UNFREEZE-OK.txt | BL-AWAM-ATT-36
ATT-37 FOOTER TRUTH http_only_file_roads goes from 3 to 0 (mail single upload, appeal evidence upload, mail attachment download) | footer-truth.py | BL-AWAM-ATT-37
ATT-39 Account export opens sealed files through the shared opener (R4) | server/rust/export_glue.rs | BL-AWAM-ATT-39
ATT-40 Vault key safety: the key that wraps every file key has a second copy on his own computer (the one that holds the Hub and founder keys) and a USB (D3); the sealer stays OFF until that copy is confirmed (R5) | docs/cursor-work/server/attroad-key.sh | BL-AWAM-ATT-40
ATT-42 The old Bun sender is closed for every package before the sealer starts; mail goes out only through the engine (D2) | server/routes/mail.ts | BL-AWAM-ATT-42
ATT-43 mail_glue.rs reads every stored file through the shared opener (D1, his 06:08 unfreeze word) | server/rust/mail_glue.rs | BL-AWAM-ATT-43
ATT-44 Key copy shape as data (his 19:14 and 19:45 word): the vault key lives on the Hetzner server (root only, 0600), a SEALED copy on the Storage Box, only the lock key of that copy in Supabase Vault; the vault key itself never enters the database | docs/cursor-work/sql/E281_attach_vault_copy.sql | BL-AWAM-ATT-44
ATT-45 HMAC-SHA512 key commitment of the sealed copy: commitment key from HKDF-SHA512 (lock key, box salt), HMAC-SHA512 over the key id and the box SHA-512; the database refuses a lock key that does not commit to the box | docs/cursor-work/sql/E281_attach_vault_copy.sql | BL-AWAM-ATT-45
ATT-46 SHA-256 AND SHA-512 of the sealed copy recorded; the daily check compares the copy on the Storage Box with the record without opening it | docs/cursor-work/sql/E281_attach_vault_copy.sql | BL-AWAM-ATT-46
ATT-47 Device-bound read (the DBSC idea on the server): the engine machine has its own secret, kept only in Supabase Vault and on the server; every lock-key read needs a one-time challenge (stored only as SHA-256, short life, used once) and an HMAC-SHA512 proof of possession | docs/cursor-work/sql/E281_attach_vault_copy.sql | BL-AWAM-ATT-47
ATT-48 One door hands out the lock key, only after the proof; anon and authenticated can never run any vault door; at most N reads a day (policy) | docs/cursor-work/sql/E281_attach_vault_copy.sql | BL-AWAM-ATT-48
ATT-49 A new engine machine is accepted only when the old one has been silent for the policy hours (default 6) and after a hold (default 30 minutes); never while the old machine still proves itself; the Hub is told at once | docs/cursor-work/sql/E281_attach_vault_copy.sql | BL-AWAM-ATT-49
ATT-50 Every enrolment, read, check, test, copy and alert is one ledger line, SHA-256 AND SHA-512 chained, checked when written, append-only, walls ENABLE ALWAYS, forced RLS, RESTRICTIVE deny, DDL guard | docs/cursor-work/sql/E281_attach_vault_copy.sql | BL-AWAM-ATT-50
ATT-51 Hub connected directly through Supabase: cp.attach_vault() on the awam database, counts and states only, only role cp_lookup, open alerts listed; awam code never mixed | docs/claude/anexomail-command-center/admin-desk/sql/AD84.sql | BL-AWAM-ATT-51
ATT-52 Policy as data (silent hours, hold minutes, check hours, test days, rotation days, challenge seconds, reads a day), changed only through one door with dry run, reason and a ledger line; unsafe values refused | docs/cursor-work/sql/E281_attach_vault_copy.sql | BL-AWAM-ATT-52
ATT-53 Lock key rotation: a new version with a new sealed copy; the old copy and its Vault secret are retired only after the new copy is proven | docs/cursor-work/sql/E281_attach_vault_copy.sql | BL-AWAM-ATT-53
ATT-54 The E279 key-copy switch is confirmed by the database itself when a proven copy exists (no human hand); it goes back to not confirmed when no proven copy is left | docs/cursor-work/sql/E281_attach_vault_copy.sql | BL-AWAM-ATT-54
ATT-55 Engine core: HKDF-SHA512, the sealed copy format (AES-256-GCM with header as associated data), HMAC-SHA512 commitment and proof, with the same test vector as SQL | server/rust/attvault_core.rs | BL-AWAM-ATT-55
ATT-56 Engine loop: makes the key once, writes the sealed copy to the Storage Box over the witness key, puts the lock key through the door, daily hash check, monthly open test in memory, automatic recovery when the key file is gone | server/rust/attvault_glue.rs | BL-AWAM-ATT-56
ATT-41 Transfer meter counts the plain size of a sealed file (R6) | E279 | BL-AWAM-ATT-41
ATT-38 Live proof on his server: a Basic-size and a Max-size file up and down with proof, a changed part refused, an old file downloaded with a built manifest, a sealed file on the Box that is not readable as plain | his paste + my live Chrome | BL-AWAM-ATT-38

## WHAT NEEDS HIS WORD BEFORE ITS LINE (asked once, plainly)
- mail_glue.rs unfreeze for R1 (one change: read stored files through the shared opener). Without it ATT-30 stays above 0 and the sealer stays OFF.
- R5: where the second copy of the vault key is kept (his hands, off the server).
- R1: the old Bun sender: close it for every package (mail sending only on the engine) before the sealer starts.

## STATE
Every line: PLANNED (25 Dec 2026 05:5x). A line becomes IN CODE only when its gate id is ok and its text is found in the named file; K11.1 is GREEN
only when every line is ok and ATT-38 has his paste and my live look. The gate check ATTACHMENT ROAD refuses any other claim.

## LIVE PROOF (25 Dec 2026 09:2x PKT, his 09:10 paste and my own new tab, Max test account)
- LIVE PROOF ATT-40: his key copy look 26 Dec 2026 04:18 PKT (attach-vault-look.sh): outcome=watch copy=true machine=true ledger_ok=true, AD84 CHECK 18 of 18 true, ledger head 11 mark B959 7CCA 8B82 A8B6, chain verifies; the engine (b75eec89c3f7) made the key, enrolled its machine and proved the first sealed copy by itself, nothing in his hands (his 25 Dec 19:14 and 19:45 words); open_alerts=2 to be read in the Hub card.
- LIVE PROOF ATT-38: his SQL line CHECK_E279 27 of 27 OK, his WEB line engine dca3604d96ca to cb943b242c2a installed, src same=870; my tab: file.attach.upload.state 200 (resume door), a 54-byte test file went up by the parts road (200, manifest agree true, SHA-256 AND SHA-512), file.attach.plan 200 with the signed manifest, HTTP/3 part 200 with its SHA-256 equal and SHA-512 header, file.attach.done 200 recorded, WebTransport /wt/attachdown ready and its part 200 with the same 54 bytes, a bad grant 403 grant_refused, a part outside 400 part_outside, no token 401; the test file removed after (200). Footer on /about: Cryptographic proofs and ANEXOCHAT Coming soon live.
- FOUND LIVE: the old Bun brain at /opt/anexomail/src still answers /api/mail/send (400 to_required): the repo files were closed but the brain runs its own copy; brain-sender-close-install.sh (with brain_sender_close_patch.py) closes the live copy with backup, build pre-flight, proof 410 and restore on failure.
- SQL E280 (docs/cursor-work/sql/E280_footer_versions_law.sql, CHECK_E280.sql): the footer version chain of his words (his 09:10 lines 1 and 3), through the E275 door; it belongs to this checklist because the footer Files and Cryptographic proofs lines are measured by ATT-37.
- LIVE PROOF ATT-42: his brain close line 25 Dec 2026 09:3x: Brain health 200, PROOF old Bun sender /api/mail/send = 410, worker closed log lines 1, backup /root/anexomail-backups/brain-sender-close-20261225-043158; my own tab: POST /api/mail/send = 410.
- HIS QUESTION ON D3, 25 Dec 2026 10:24 (verbatim): "YEH EK BAAT BATAO YEH COMPUTER YA USB WALA KAAM JO KE FOUNDER AUR HUB SIDE PE HAI YEH AWAM SIDE KA MAIN KAISE KERUN GA YEH TOH WRONG HAI" DISCUSS KERO. ATT-40 stays planned and the sealer stays OFF until his answer.
- HIS DECISION ON D3, 25 Dec 2026 10:38 (verbatim): "Mera faisla final hai: mujhe lifetime koi chabi ya kaghaz ka card apne paas nahi rakhna. ATT-40 attachment sealing key ko 2-of-2 split kar ke: 1. Pehla hissa Hetzner Server par (chmod 600 + SHA-256 & SHA-512 hash verification ke saath) rakho. 2. Doosra hissa Hetzner Storage Box par encrypted + SHA-256 & SHA-512 hash ke saath rakho (taake server disk kharab ho to Storage Box par copy mehfooz rahe). Mere paas koi share ya passphrase mat bhejo, poora system 100% automatic aur self-verifying banao. YA JO TUM BETTER SAMJHTE HO SYSTEM BUS AUTOMATIC PE SMOOTH RUN KARAY DISCUSS KERO." Claude's answer: 2-of-2 loses the key when the server disk dies (both parts are needed); proposed 2-of-3, fully automatic, all three parts in his own places (server, Storage Box, his database), no part with him; waiting for his haan. D3 (key copy on his computer and USB) is REPLACED by this word.
- HIS DECISION ON ATT-40, 25 Dec 2026 19:14 (verbatim): "MERA FASILA HAI KE SUPABASE DATABASE MAIN VAULT MAIN LOCKED RAHY GA SIRF MAIN IS VAULT TAK POONCH SAKTA HOON , SUPABASE MAIN BHUT ZEDIA SECURITY HAI, SYSTEM AUTOMATIC CHALAY GA, CHABI HETZNER KE SERVER AUR STORAGE BOX MAIN RAHY GA AUR YEH SYSTEM AUTOMATIC CHALAY GA. MERE SE DISCUSS KERO MASHWARA KERO. NO CODE. DISCUSSION KERO."
- CLAUDE'S ANSWER (discussion, NO CODE): his design is taken in place of the 2-of-3 split (same protection, simpler, and it uses the Supabase Vault key that Supabase keeps outside the database and outside every dump). Shape proposed, the envelope way: (1) the vault key on the Hetzner server, root only, 0600, the engine uses it every day; (2) a SEALED copy of it on the Storage Box (AES-256-GCM, SHA-256 AND SHA-512 of the sealed file); (3) only the lock key of that sealed copy in Supabase Vault, never the vault key itself. One place stolen alone gives nothing (Box = a sealed box, Vault = a lock key without the box); the server alone holds the key as in every system where the engine must run. Server disk dies: the engine rebuilds the key from the Box copy and the Vault lock key by itself and checks the key ID. Automatic reading of the Vault: one database door only (SECURITY DEFINER, this one secret, never anon or authenticated), every read one ledger line and a Hub notice. Daily check by hashes without opening; a monthly full open test in memory, a Hub alert only on a fault. HONEST LIMIT: whoever holds his Supabase project AND his Storage Box together could rebuild the key. WAITING: his haan on (a) this shape, (b) the engine reading the Vault through the one door, (c) the monthly full test. Nothing is built before his haan; D3 (computer and USB) stays replaced.
- HIS HAAN ON ATT-40, 25 Dec 2026 19:45 (verbatim parts): "Aap ka raasta(YEH RAASTA PE MERI HAAN GATES KO BATAO)" ... "SECUIRY ADD KERO CRPTOGRAPHY +HAMC SHA512 AUR +DBSC (Device Bound Session Credentials) YEH SUPABASE MAIN SQL 1000+LINES KA BANAO IS MAIN JITNE BHI LOOPHOLE HAI USE KI LIST GATES KO TOH" ... "IS MAIN HUB KO SHAMIL KERO ... HUB KO SUPABASE SE DIRECTLY CONNECTED RAKHO AUR SERVER SE AUR MIX NAHI KERNA HAI AWAM KE SAATH" ... on the manual road: "IS PE MERI BIG NO HAI. MAIN FOUNDER HOON KOI MULAZIM NAHI YEH MERA KAAM NAHI. SYSTEM AUTOMATIC PE CHALAY GA" ... "(HUB MAIN IS KO DIRECTLY CONNECTED RAKHO THROUGH SUPABASE VAULT)". ATT-40 is closed by ATT-44..56 (all automatic, nothing with him).

## LOOPHOLE LIST ATT-40 (his 25 Dec 2026 19:45 word: "IS MAIN JITNE BHI LOOPHOLE HAI USE KI LIST GATES KO"); the gate refuses a commit that drops a line
- LV-1 CLOSED: service_role keeps Supabase Vault rights and a revoke has no effect (Supabase KB) -> the lock key leaves only through attach_vault_read281, which demands a fresh device-bound HMAC-SHA512 proof; client roles reach nothing.
- LV-2 CLOSED: a stolen service key alone could enrol a fake engine machine -> refused while the real machine still proves itself (silent-hours rule), then a hold, and the Hub is told at once.
- LV-3 CLOSED: a proof replayed or guessed -> one-time challenge, stored only as SHA-256, short life, spent even when the proof is wrong (one guess per challenge).
- LV-4 CLOSED: a lock key swapped for one that does not belong to the box -> HMAC-SHA512 key commitment from HKDF-SHA512, checked at put and on every read.
- LV-5 CLOSED: a key, secret, nonce or proof written into the ledger or the alerts -> a table constraint refuses those field names; the selftest and CHECK look again.
- LV-6 CLOSED: a flood of challenges -> at most 5 open challenges per machine.
- LV-7 CLOSED: many reads of the lock key -> reads_per_day from the policy, then refusal and a critical Hub alert.
- LV-8 CLOSED: the old Vault secret removed before the new copy is proven -> the old secret goes only inside attach_vault_proven281, after the new box was read back and opened.
- LV-9 CLOSED: the E279 switch says confirmed while no proven copy exists -> the drift census and CHECK_E281 report it.
- LV-10 CLOSED: a timing hint on how much of a proof was right -> comparison without an early exit.
- LV-11 CLOSED (my own selftest): a refusal test on an empty table proved nothing (a row trigger does not fire on zero rows) -> the wall is tested on the policy row that always exists.
- LV-12 OPEN, HONEST LIMIT, told to him: whoever holds his whole Supabase project AND his Storage Box together could rebuild the key; a direct database login with the postgres password also bypasses the door. PLAN (25 Dec 2026 20:4x, told to him, HIS WORD NEEDED before code): (a) the two E281 doors that can hand out the lock key (enroll281, read281) leave the HTTPS service_role and are granted only to a new database login role used by the engine over a direct Postgres connection; (b) Supabase Network Restrictions then allow direct database connections only from his Hetzner server address (read in the Supabase docs: they cover direct and pooler connections, not the HTTPS APIs, which is why the doors must move); (c) a Storage Box sub-account that sees only the attach-vault folder, SSH only, its password made by the server and kept nowhere (Hetzner docs: password login cannot be switched off, so the password must be long and unknown); (d) every enroll and every read already opens a Hub alert, a signed mail to the security address comes with the engine half. After (a) to (c) the limit equals a broken-into server, where the key is in memory anyway. HIS WORD 25 Dec 2026 21:12: "L12 main haan hai lekin storage box ka sub account ke liye nahi hai discuss kero no code"; so (a), (b) and (d) are approved and (c) is DROPPED: the engine keeps the existing witness key of the main Storage Box account (already on the server); the box file alone opens nothing without the Vault lock, and after (a) and (b) the lock comes out only from his server address with a machine proof. (a) is written with LV-14 (the engine needs its own direct database connection); (b) is one setting in his Supabase dashboard, which sits in his other Chrome, so it waits for that Chrome or his hands; before (b) the read-only attach-vault-look.sh lists every direct database address on the server so no program is locked out.
- LV-13 CLOSED, GREEN (26 Dec 2026 02:2x PKT, his Hub WEB paste: binary 0c52c95d6abc, page desk-Dg90HwQ0.js, kernel e13e24d4a27a SAME at repo commit 4b861ee69; Claude's live look of the whole card after his passkey unlock: Not ready, the three places, clocks, reads 12 of 12, ledger verifies, 17 signals, 19 benchmark rows (filters Live 11, After LV-14 4, In this card 4), ledger mark C6CA F13B C1CB 2E73, Both fingerprints match, a changed letter caught, look back 3 days drawn, no refusal line, no sideways scroll at 1536). Before the fix (26 Dec 01:4x) the card drew only "Data unavailable" (answered_at failed a 999,999,999 cap).
- LV-14 OPEN, STARTED BY HIS 26 Dec 2026 03:15 WORD ("GATES NEXT CHAIMRAN KA HUKAM SHURU KERO HUB KA KAAM"), lines V14-1..11 in docs/claude/V14-BL-HUB-ATTVAULT-ENGINE-FEATURE-CHECKLIST-26DEC.md (B-7, B-8, B-11, B-13, B-20): the engine half (ATT-55 core, ATT-56 loop) comes AFTER LV-13 by his 25 Dec 2026 20:32 word ("phir Yeh agla qadam hai uper walay ke baad"); until it runs, no copy exists and the sealer stays OFF.
