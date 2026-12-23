# AW-PQC FEATURE CHECKLIST (awam, 22 Dec 2026; his word 09:21: "RFC 9980 ... YEH ABHI KE ABHI CODES LIKHO AUR YEH BUINESS PREMIUM AUR BUSINESS MAX KE LIYE")

New SQL file: docs/cursor-work/sql/E260_pqc_key_directory.sql (+ CHECK_E260.sql, 16 rows). Rust doors inside the installed module server/rust/dnsauth_glue.rs.
The post-quantum OpenPGP (RFC 9980) public key directory of a company mailbox. ONLY Business Premium and Business Max. Basic, Pro, Business and Business Pro are outside.

1. plan rule: Business Premium and Business Max only [docs/cursor-work/sql/E260_pqc_key_directory.sql] (gate BL-AWAM-AUTH-195)
2. the database reads the v6 key packet by packet and refuses a SECRET key packet [docs/cursor-work/sql/E260_pqc_key_directory.sql] (gate BL-AWAM-AUTH-196)
3. RFC 9980 algorithms 30, 31 (ML-DSA+EdDSA) and 35, 36 (ML-KEM+ECDH) with their exact key material lengths [docs/cursor-work/sql/E260_pqc_key_directory.sql] (gate BL-AWAM-AUTH-197)
4. v6 fingerprint recomputed by the database (SHA-256 of 0x9B, length, body) [docs/cursor-work/sql/E260_pqc_key_directory.sql] (gate BL-AWAM-AUTH-198)
5. the key must name the mailbox address in a user id [docs/cursor-work/sql/E260_pqc_key_directory.sql] (gate BL-AWAM-AUTH-199)
6. publish door: owner of the mailbox or a manager, brake, off switch, dry run, rotation with history, ONE E225 line with SHA-256 AND SHA-512 of the key [docs/cursor-work/sql/E260_pqc_key_directory.sql] (gate BL-AWAM-AUTH-200)
7. sender road pqc_key_lookup260: only an active key of an active mailbox of a company that still holds Premium or Max [docs/cursor-work/sql/E260_pqc_key_directory.sql] (gate BL-AWAM-AUTH-201)
8. walls: forced RLS, door-only writes, never removed, wall census, DDL guard [docs/cursor-work/sql/E260_pqc_key_directory.sql] (gate BL-AWAM-AUTH-202)
9. Rust doors mail.pqc.list, publish, revoke, lookup by exact name [server/rust/dnsauth_glue.rs] (gate BL-AWAM-AUTH-203)
10. the publisher is always the signed-in person; key size and base64 checked before the database [server/rust/dnsauth_glue.rs] (gate BL-AWAM-AUTH-204)

HONEST LIMITS: no screen yet (UI law: his demo first); making the key in the browser is the next step; the self signatures of the key are checked for place and version, their
cryptographic check (ML-DSA-65+Ed25519) comes with the key maker; mail is not yet encrypted with these keys (the directory is the first part); a public WKD web address is the Max extra, later.

## 22 Dec 2026 10:2x PKT, his word: "SAB LIKHO REPO MAIN", the RFC 9980 road in order (plan, no gate id until code)
Installed on his server today: SQL E260 = GREEN (CHECK_E260 16 of 16, his paste). The Rust doors (mail.pqc.*) were NOT installed: the Rust step failed on his server (cause below, fixed in the installer), so they come with the next WEB line.
Screen demo shown (UI law): docs/claude/anexomail-command-center/admin-desk/demo/AWAM-PQC-MAIL-KEY-DEMO-22DEC.html (Settings > Mail security > Post-quantum mail key; states no key, checking, active, refused, revoked; Business sees the database's own refusal words). Code only after his word.
PQC-N1 Screen (after his word on the demo): the Settings page over mail.pqc.list / publish / revoke, Premium and Max only, plain words from pqc_reason_words260.
PQC-N2 Make the key in the browser: a SEPARATE lazy Rust WASM file loaded only on this page (the slim kernel stays small), ML-DSA-65 + Ed25519 primary, ML-KEM-768 + X25519 subkey, the private key kept on the device only.
PQC-N3 Check the key's own signatures cryptographically on the server (today place and version only).
PQC-N4 Lock outgoing mail with the recipient's key (RFC 9980 PKESK v6 with ML-KEM + X25519, SEIPD v2) and open incoming mail on the device.
PQC-N5 Business Max: publish keys at the standard web address for other mail systems (WKD).

## 22 Dec 2026 19:xx PKT: demo v2, his word on the demo, and the two practical checks (decision: Claude, final by his word)

His words: no need to write on the screen that the other Business packages do not get it; keep the v1 demo code intact and preserved; web search the top security products (Australia, Europe, China, Japan, South Korea, Taiwan), take inspiration, then a v2 demo on top of v1 that only Anexomail has.
V1 preserved, never edited: docs/claude/anexomail-command-center/admin-desk/demo/AWAM-PQC-MAIL-KEY-DEMO-V1-PRESERVE-22DEC.html. V2: AWAM-PQC-MAIL-KEY-DEMO-V2-22DEC.html (the Business switch, the locked card and the plan sentence are removed from the screen; the server refusal stays in E260).
HONEST COUNT: 4 searches, 5 pages read (Proton key transparency whitepaper, Tuta post-quantum page, Apple iMessage Contact Key Verification, IETF key transparency architecture draft 13, GSMA country list). Not 100 websites.
PQC-N6 (BUILT 22 Dec 2026 by his 19:40 word, see the BUILT section below; this line is the demo v2 proposal as it was written) Proof on this device: the device checks the ledger line of its key: SHA-256 AND SHA-512 chain, RFC 9162 inclusion proof, Ed25519, ML-DSA-65, witnesses 2 of 2; a failed check shows no tick. Inspiration: Proton self audit, Apple inclusion proofs. Anexomail-only part: both signatures, one post-quantum.
PQC-N7 (BUILT 22 Dec 2026 by his 19:40 word, see the BUILT section below; this line is the demo v2 proposal as it was written) Key watch: the device remembers its own fingerprint and at every sign-in compares it with what mail.pqc.lookup hands the world; a difference is a red alert with Revoke. Inspiration: Proton self audit, Apple account alerts, IETF owner monitoring.
PQC-N8 (BUILT 22 Dec 2026 by his 19:40 word, see the BUILT section below; this line is the demo v2 proposal as it was written) Fresh answers: mail.pqc.lookup adds as_of and max_age 600 seconds inside the signed answer; sender code (N4) must ask again before every send and never store a key; WKD (N5) files get the same short life.
In code already, shown in v2: two strengths (30+35 and 31+36, exact sizes checked by E260) and the key history (replaced and revoked keys are kept).

CHECK 1, WIMSE observe to enforce: NOT A LOOPHOLE today. The checkout call is still guarded by the unchanged HMAC; WIMSE is a second lock in observe mode (logged, never refused). Clock: both programs run on the same server, the code allows 60 seconds, the token is renewed after 50 of its 60 minutes. RULE WRITTEN: enforce only after at least 20 proven calls and 0 failed in the log, and only on his word. Tool: docs/cursor-work/server/wimse-look.sh (read only).
CHECK 2, revoke and plan end reaching senders: NOT A LOOPHOLE today. pqc_key_lookup260 reads the table live on every ask and the signed answers go out no-store, so the first ask after a revoke or a plan end says not_found. No code of ours keeps a key (sending with these keys, N4, is not built). It becomes a rule for N4 and N5: PQC-N8 above.

## 22 Dec 2026 19:40 PKT: DEMO V2 APPROVED, N1 + N6 + N7 + N8 BUILT (written and tested, NOT installed, NOT GREEN)

His words: "DEMO V2 APPROVED HAI"; the device check: "YEH PROPOSED KI JAGA HAAN HAI AUR MUJHE HAAN CHAIYE HAIN"; a revoked key: "YEH FORAN BANDH HOGI 2MIN MAX RAKHO"; "BUSINESS PREMIUM AUR BUSINESS MAX KE CODES KO MIX NAHI KERNA HAI"; SQL 800+ lines with the five sources as code.
Approved demo preserved word for word: docs/claude/anexomail-command-center/admin-desk/demo/AWAM-PQC-MAIL-KEY-DEMO-V2-APPROVED-PRESERVE-22DEC.html.

PQC-N1 (built) Screen: Settings > Mail security (/app/settings/mailkey), six cards of the approved demo; src/routes/app.settings.mailkey.tsx, src/components/app/mailkey/MailKeyCards.tsx; Premium = PremiumMailKey.tsx, Max = MaxMailKey.tsx, two separate files, never mixed. Gate BL-AWAM-AUTH-208, 209, 210.
PQC-N6 (built, E261) Proof on this device: every key change is one line of the append-only log pqc_log261 (SHA-256 AND SHA-512 chain, RFC 9162 tree), the head is signed by the engine with Ed25519 AND ML-DSA-65 and written on the E225 ledger; the device recomputes the line text, both hashes, the inclusion proof, both signatures and compares with the head it kept (RFC 9162 consistency); one failed check = no tick. src/lib/mail-key-watch.ts checkMailKey, keyProof. Gate BL-AWAM-AUTH-211, 212, 213.
PQC-N7 (built, E261) Key watch: the device keeps the fingerprint it knows; pqc_watch261 compares it with what the world is handed; a difference is an alert row kept until the owner answers It was me or Not me (Not me leads to Revoke). Gate BL-AWAM-AUTH-214.
PQC-N8 (built, E261) Fresh answers: pqc_key_fresh261 answers with as_of and max_age; Premium 120 seconds, Max 30 seconds, never above pqc_life_cap261 = 120 (his word: 2 minutes at most; the 600 seconds of the proposal is retired); a revoked key is refused by the very next ask; pqc_key_still261 is the last check before a mail leaves; a key that is not the newest line of its address in the log is never handed out. Gate BL-AWAM-AUTH-215, 216.
PACKAGES APART: SQL pqc_policy_premium261 and pqc_policy_max261 are two functions and the DDL guard refuses a mixed one; the screens are two files; a test reads both. Gate BL-AWAM-AUTH-217.
THE FIVE SOURCES AS CODE (E261 header ADVANCE-RESEARCH): Proton key transparency (self audit by the device = N6 and N7), Tuta (hybrid post-quantum keys = the two strengths of E260 stay), Apple Contact Key Verification (inclusion and consistency proofs, account alerts, a code two people compare = pqc_contact_code261 and contactCode), IETF keytrans architecture draft 13 (append-only log, versions per address, owner monitoring, consistency between heads = pqc_log261.ver, pqc_log_consistency261), GSMA country list (pqc_country_dates261 and pqc_agility261: how many keys sit on which strength).
TECH STACK LAW (Rule A and Rule B): docs/claude/TECH-STACK-REGISTRY.json, docs/cursor-work/server/tech-stack-sync.py, gate check TECH STACK REGISTRY. Gate BL-AWAM-AUTH-218, 219, 220, 221, 222.
HONEST LIMITS: nothing installed or seen live; the fifth proof step of the demo said "Witnesses 2 of 2": the key log has no witness programs, so the real fifth step is the device itself as witness (it keeps the head it saw and checks nothing was removed); N2 (make the key in the browser), N3 (check the key's own signatures cryptographically), N4 (lock mail), N5 (WKD for Max) are not built; the proof math (one file) is shared, the policies and screens are apart.
NEW FILES OF THIS STEP (told to the gate before the commit): docs/cursor-work/sql/E261_key_transparency_watch_fresh.sql, docs/cursor-work/sql/CHECK_E261.sql (15 rows), src/lib/mail-key-watch.ts, src/lib/mail-key-watch.test.ts, src/components/app/mailkey/MailKeyCards.tsx, PremiumMailKey.tsx, MaxMailKey.tsx, src/routes/app.settings.mailkey.tsx, web-wasm/src/mail_key_log_vector.txt, docs/claude/TECH-STACK-REGISTRY.json, docs/cursor-work/server/tech-stack-sync.py. WEB SEARCH features: the five sources above. RULE 52 advance technology: SHA-256 AND SHA-512 chain, RFC 9162, Ed25519 AND ML-DSA-65 heads, the Rust WASM kernel checks on the device, signed doors over WebTransport first.
PRICING PAGE (his 22 Dec 2026 20:05 word): the table heading is now "Feature Matrix by Plan" and it has the group Security technology: post-quantum connection, passkeys and hybrid signatures (all six), signed answers RFC 9421 (Business and above), IETF WIMSE (Business and above), the mail key with its key record (Premium 2 minutes, Max 30 seconds), and three Coming soon rows (mail locked with these keys; Time Machine and dual-signed export receipts; public key directory, copies on two sites, dedicated machines for Max). Gate BL-AWAM-AUTH-224.

REVIEW BEFORE HIS PULL (his 22 Dec 2026 20:08 word: "LOOPHOLE DEKHO KOI HAI PHIR MAIN PULL KERUN GA? AUR 94 LINES KE SAATH MATCH KERO EK BHI CODE MISS NAHI HO"):
L1 key watch at EVERY sign-in (demo v2 line 27; it ran only when the page opened): src/components/app/mailkey/MailKeyWatcher.tsx mounted in src/routes/app.tsx, red alert, Premium and Max only. Gate BL-AWAM-AUTH-225, 226.
L2 a revoked key was forgotten, so a key published afterwards by someone else was trusted silently: the device now remembers "none" and calls it a change. Gate 227.
L3 with no key in the world a stale active line could pass check 1, and the server's log_agrees word was never used: both now refuse a tick. Gate 228, 229.
L4 the first publish of a mailbox was not remembered on the owner's device (addr256 came from the old answer): now from the device's own hash. Gate 230.
L6 two requests at once: the second did not ask again after another request signed the head: the engine now asks again either way. Gate 231.
L7 a revoke that became a gap, then a new key: a later catch-up would have written the old end line after the new key's line (new key refused, customer blocked): the feed now fills the gap first; the selftest proves it and fails without the fix. Gate 232.

## 22 Dec 2026 21:xx PKT: N3 BUILT (his word; written and tested, NOT installed, NOT GREEN)
PQC-N3 (built) The key's own signatures are checked in the engine before the key is accepted: server/rust/pqcsig_core.rs, wired in server/rust/dnsauth_glue.rs (mail.pqc.publish). ML-DSA-65+Ed25519 and ML-DSA-87+Ed448, both halves, every signature. Tested with the official RFC 9980 sample keys; one changed byte in any packet is refused.
HONEST LIMITS: the database itself still checks place, version and fingerprint only (only the engine can ask it to store a key); not seen live; a key with a signing subkey is refused.
STANDING RULE (his 22 Dec 2026 21:04 word): "MATRIX FEATURE AUR PLAN CARD AUR FOOTER TECHNOLOGY HER CODE KE BAAD AUTO TUM UPDATE KERO GAY ... JO CODE MAIN AA GAYA HAI WOH SEEDHA JAYE GA WEBSITE KE PAGE PE TAKAY AWAM UPDATED RAHAY". The lock-mail sentence on the Premium and Max screens STAYS; locking mail (N4) is to be coded.

## 22 Dec 2026 22:xx PKT: N4 BUILT IN THE ENGINE AND THE DATABASE (his word; written and tested, NOT installed, NOT GREEN)
N4-1 server/rust/pqclock_core.rs: one mail locked for up to 100 people, RFC 9980 PKESK v6 (ML-KEM-768+X25519 or ML-KEM-1024+X448, SHA3-256 combiner, AES-256 key wrap) and SEIPD v2 (AES-256-OCB, 256 KiB chunks); opening half for the device. Gate BL-AWAM-AUTH-242, 243.
N4-2 server/rust/dnsauth_glue.rs door mail.pqc.lock (and mail.pqc.lock.mode, .mode.set, .receipt): plan, never lock for only some, the engine checks each key itself (bytes SHA-512, both signatures, a part that locks), lock in memory, record. Gate BL-AWAM-AUTH-244, 245.
N4-3 SQL docs/cursor-work/sql/E262_pqc_mail_lock.sql + docs/cursor-work/sql/CHECK_E262.sql (17 rows): plan from the key log, every key asked again the same second, one SHA-256 AND SHA-512 chained line per lock (addresses only as SHA-256), three modes changed only by owner or admin, Premium (120 s) and Max (30 s) policies apart, walls, census, DDL guard, selftest with refusals. Gate BL-AWAM-AUTH-246..249, 252.
N4-4 installer: dnsauth brings pqclock_core.rs; cargo kind pqclock (idempotent). Gate BL-AWAM-AUTH-250, 251.
NOT YET (told to him): the lock button on the compose screen (UI law: his demo and word first) and refusing an unlocked send in mode always inside mail.send (server/rust/mail_glue.rs is CORE FREEZE: his own unfreeze words needed). Until the button exists the pricing row stays Coming soon (website promises law).

## 22 Dec 2026 23:xx PKT: N4 SEND GATE (ALWAYS LOCK) + COMPOSE LOCK DEMO (his 22:36 words; written and tested, NOT installed, NOT GREEN)
N4-G1 SQL docs/cursor-work/sql/E262_pqc_mail_lock.sql (edited, no new file) + docs/cursor-work/sql/CHECK_E262.sql (21 rows): pqc_lock_send_gate262 and pqc_lock_send_check262 (always mode: the body is exactly one locked block, its SHA-256 equals a recorded lock of the same company and person, every recipient is covered, no file, no web part, at most 15 minutes old), ONE refused line per person and reason in ten minutes. Gate BL-AWAM-AUTH-261, 263.
N4-G2 THE WALL pqc_lock_send_wall262 on mail_messages and mail_scheduled (ENABLE ALWAYS, SQLSTATE P0L62): the old road and any direct insert are refused too; other companies and incoming mail untouched. Gate 262.
N4-G3 server/rust/dnsauth_glue.rs pqc_send_gate and pqc_send_gate_body; server/rust/mail_glue.rs four ADDED lines by his unfreeze (send and schedule). Gate 259, 260.
N4-G4 installer: dnsauth extras bring mail_core.rs and mail_glue.rs with the one WEB line. Gate 264.
N4-G5 server/rust/mailx_core.rs two sentences in English (his HAAN, O-76 closed). Gate 265.
N4-G6 Mail security screen spacing (his 22:39 word): src/components/app/mailkey/MailKeyCards.tsx. Gate 266.
N4-D1 DEMO (UI law, not built): docs/claude/anexomail-command-center/admin-desk/demo/AWAM-PQC-COMPOSE-LOCK-DEMO-22DEC.html: lock button next to Send, key state per recipient, someone without a key named, always lock, sending in five steps, sent with receipt, a key changed, company setting, Premium and Max colours. Gate 267.
N4-G7 the send wall fails CLOSED (his 22:57 word): when the mode function is broken the wall reads pqc_lock_settings262 directly and refuses a company set to always (P0L62, mode_check_failed); other companies keep sending. Gate 268.
N4-G8 SUBJECT AND FILES LOCKED INSIDE THE MAIL (his 23:04 word): server/rust/pqclock_core.rs protected_entity (RFC 9788 hp="cipher": real Subject as a protected header, text, every file with its name, all in one entity that is locked; outer subject is [...]); refusals lock_subject (line break = header injection, over 400 characters), lock_file_name (path, control character), lock_file_empty, lock_files_many (20), lock_too_large. server/rust/dnsauth_glue.rs mail.pqc.lock takes subject and files [{name, type, data_b64}] and answers protected and outer_subject; the mail then leaves with NO separate file, so the always-lock gate passes with no change to mail_glue.rs. E262 words of always_files updated. Gates 269, 270, 271.
HONEST LIMITS: the engine locks subject and files, but no screen sends them to the lock door yet (the compose lock button waits for his demo approval); a locked mail with files is at most 24 MiB in all and 20 files; opening a locked mail inside Anexomail (N2) is not built; the gate is not tried on the live server yet.
N4-D2 DEMO V2, WHOLE MAILBOX FOR BUSINESS MAX (his 22 Dec 23:41 word, UI law, not built): docs/claude/anexomail-command-center/admin-desk/demo/AWAM-MAX-MAILBOX-DEMO-V2-22DEC.html: three panes on the founder mailbox layout (drawn again, no founder code used), Max colours and tiles unchanged, the awam folders, New email with ONE lock switch (words, subject and files locked together), undo send 30 seconds, files up to 250MB, 250TB shared storage, phone bar and round New email button; no technology word on the screen; every name and number a placeholder. HIS RULE: no complicated system for the awam in the name of new technology. The compose lock demo N4-D1 stays intact. Gate 272.
N4-D3 DEMO V3 (his 22 Dec 23:57 word, UI law, not built): docs/claude/anexomail-command-center/admin-desk/demo/AWAM-MAX-MAILBOX-DEMO-V3-23DEC.html = demo v2 (its file untouched, sha 3f5cff819f0f6d4f) plus the parts of his Gmail picture: Starred, Purchases, More and Less, Important, Scheduled, All Mail, Manage subscriptions, Manage labels, Create new label, select menu (All, None, Read, Unread, Starred, Unstarred), refresh, more menu (Mark all as read), Primary, Promotions and Updates with new counts, a checkbox and star on every row, file chips under a row, a storage card; and N2 in the demo: a locked mail shows one button "Open this mail" and opens on this device. The page says plainly what is NOT in code (the real Max mailbox and lock switch, N2, the new Gmail parts). Gate 273.

## N5 BUILT IN CODE 23 Dec 2026 (his 08:35, 08:40, 08:51 words), NOT INSTALLED, NOT GREEN
Web search read 23 Dec 2026: https://datatracker.ietf.org/doc/draft-koch-openpgp-webkey-service/ (revision 22) and https://github.com/C2SP/C2SP/blob/main/tlog-witness.md
N5-1 wkd_lookup266: Business Max only, domain anexomail.com or verified with five ticks, key = the E260 key now (parity), same not_found for every refusal. BL-AWAM-AUTH-425
N5-2 hu = z-base-32 SHA-1 of the lowered local part, same in SQL and Rust (vector Joe.Doe). BL-AWAM-AUTH-426
N5-3 policy file only where a directory exists. BL-AWAM-AUTH-427
N5-4 signed directory heads (Ed25519 AND ML-DSA-65), size and root recomputed by the database. BL-AWAM-AUTH-428
N5-5 receipt with RFC 9162 inclusion proof. BL-AWAM-AUTH-429
N5-6 key-log witness programs (C2SP rules), split-view evidence. BL-AWAM-AUTH-430
N5-7 due list for the signer. BL-AWAM-AUTH-431
N5-8 DDL guard (review fix: an enable-trigger and a grant had passed). BL-AWAM-AUTH-432
N5-9 company publish switch, hide per mailbox, ledger SHA-256 AND SHA-512. BL-AWAM-AUTH-433
N5-10..15 Rust wkd module: strict paths, 30 s cache, binary key with key512 check, brake, head signer, cosignature check, tls-ask. BL-AWAM-AUTH-434..439
N5-16 installer dependency (orghead, ansign). BL-AWAM-AUTH-440
N5-17 Caddy handle for /.well-known/openpgpkey/* (plan by default): written, kept OUT of this commit by the SERVER FIRST law until his fresh read-only paste.
FILES OF N5: docs/cursor-work/sql/E266_wkd_public_key_directory.sql, CHECK_E266.sql, server/rust/wkd_core.rs, server/rust/wkd_glue.rs.
WEB SEARCH features: N5-1, N5-2, N5-3 (WKD draft-22), N5-6 (C2SP tlog-witness).
RULE 52 advance technology: Ed25519 AND ML-DSA-65 heads and cosignatures, SHA-256 AND SHA-512 ledger, RFC 9162 proofs, Rust engine (FIFTY-SEVENTH ENTRY).
NOT IN CODE: openpgpkey.<company domain> (advanced host) needs on-demand certificates in Caddy (global options and the 443 front): its own step after a fresh ss paste and his word; the door /wkd/tls-ask is ready. No screen for the publish switch and hide (UI law: his demo first); the doors exist.
