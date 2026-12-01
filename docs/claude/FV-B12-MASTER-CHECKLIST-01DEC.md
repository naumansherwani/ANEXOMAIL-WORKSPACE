# B12 founder Security folder: his whole list, line by line (his 1 Dec 03:11 order)
Status words: BUILT = in repo code and tested on scratch; GREEN = proven on his server; OPEN = not built. Nothing here is GREEN until his install paste + my live Chrome look (WIRED: YES / REAL: YES / TECH-LAW CHECKED).

| # | His line | State | Proof / gate id |
|---|----------|-------|-----------------|
| 1 | New locked Security folder in the founder command center (vault card, key log, seal/open) behind founder sign-in | BUILT, NOT installed | FounderVault.tsx + FounderKeyLog.tsx in App.tsx security view; FV-13 |
| 2 | Open = fresh passkey touch; 5 min auto-lock; lock on hide and close | BUILT (browser), NOT installed | FounderVault.tsx visibilitychange + pagehide + 5 min timer |
| 3 | Lock enforced on the SERVER | GREEN (SQL E203 on his server, 5 min server lock) | FV-12 |
| 4 | Sealed key stays, only ciphertext moves | BUILT (put/open doors + E203 ciphertext + hash chain) | FV-1..FV-4 |
| 5 | Passkeys re-registered on the founder domain | OPEN: needs his hands after install (FV4b/FV6); rpId = founder host | FV-6 |
| 6 | User verification required (fingerprint-only is a phone setting) | BUILT (client userVerification required + server rejects missing UV flag) | vault_wa.rs pk_no_verification |
| 7 | Recovery: 2-of-3 passkeys, email only starts 72 h time-lock, hourly alerts, one-click cancel, never opens vault | OPEN: NOT BUILT, no code anywhere (FV7) | FV-14 |
| 8 | Hybrid: ML-DSA-65 + Ed25519 key log | BUILT (kernel keylog@1 0.23.0, server keylog.rs), NOT installed | FV-13 |
| 9 | ML-KEM-768 + X25519 in key, AES-256-GCM + HKDF-SHA-256 seal | BUILT as byte-identical carbon copy of the Desk core (vault-match 11 Rust + 7 TS); real-data run owed after install | FV-10 |
| 10 | RFC 9421 HMAC-SHA-512 signed doors | OPEN, HONEST GAP: founder doors sign HMAC-SHA256 over method/path/ts/body-hash (api.ts writeHeaders, sign.rs). SHA-512 and literal RFC 9421 headers are not there. | FV-15 |
| 11 | WebTransport / HTTP/3 | api.ts routes founder calls through the kernel; vault and keys doors not yet shown live | FV-16 (check at live look) |
| 12 | OS not connected to the vault via Bridge; only the public certificate goes to the OS key log by his hand | BUILT: no Bridge code; publish door writes the founder key log only | FV-13 |
| 13 | One server line only | DONE: founder-install.sh | rule 75 |
| 14 | Research + plan in blueprint before the move | DONE (D6-B12 research lists, plan docs) | FV-1 |
| 15 | Desk vault removal | SUPERSEDED by his later order: Desk code is NOT deleted, carbon copy keeps it matched | FV-5 |
| 16 | Founder Mail/QUIC heartbeat (FH) | OPEN, not built | FH-1 |
| 17 | WKD public key route | OPEN: needs his read-only Caddy paste first | FV-17 |

## STATUS OF HIS GOAL (his 1 Dec 03:26 table, 14 lines)
| Goal line | State |
|---|---|
| Security folder in founder command center, vault card, key log, seal/open, behind founder sign-in | BUILT + INSTALLED, seen live in my Chrome (vault card + Company keys); frame fix pushed, install pending |
| Remove vault from Desk | NOT DONE by his later order: Desk code stays, carbon copy keeps it matched |
| Locked folder: fresh touch, 5 min, lock on leaving | CODE BUILT, not tried live (needs his passkey) |
| Lock on the server | GREEN on his server (E203) |
| Sealed key stays, only ciphertext moves | NOT DONE: Desk ciphertext not in founder; founder makes its own key once passkeys exist (passkeys are domain-bound, so the Desk seal cannot be opened on the founder domain: his decision at step 5) |
| Passkeys re-registered on founder domain | NOT DONE: his hands |
| User verification required | BUILT |
| Recovery 2-of-3, 72 h time-lock, hourly alert, one-click cancel, never opens vault | BUILT + WIRED-TESTED, not installed (FV-14): E207 + doors + phone alerts + card. Honest limit: the old key itself cannot be recovered (any ONE passkey opens it); recovery retires old passkeys so a NEW key can be made |
| Hybrid ML-DSA-65 + Ed25519 | LIVE on key log |
| ML-KEM-768 + X25519, AES-256-GCM + HKDF seal | Desk copy installed, not tried with a real key |
| RFC 9421 HMAC-SHA-512 doors | BUILT + WIRED-TESTED, not installed (FV-15): server http_sig.rs + guard, kernel 0.24.0 httpsig@1, browser signs vault paths |
| WebTransport / HTTP3 | HALF: keys/state seen on h3, vault doors not yet (FV-16) |
| No Bridge to the OS, only the public certificate | DONE |
| Research + plan in blueprint, one server line | DONE |
Count: 6 done, 4 built but not tried live, 4 not done.

## STRICT ORDER OF WHAT IS LEFT (his word: the order is strict; no step starts before the one above is proven live)
1. His founder-install (frame fix), then my live Chrome look at the frame (computed border and glass, not text).
2. His two passkeys on the founder domain, make the key, publish the certificate. Then my live look: touch, 5 min lock, lock on hide, vault doors over h3 (closes FV-16 and the 'not tried' lines).
3. FV-15 (WRITTEN, waits for his install): RFC 9421 HMAC-SHA-512 signed doors (before recovery, because recovery doors must use them).
4. FV-14 (WRITTEN, waits for his sql-run + install): recovery. SQL first (schema-first on E203), then Rust doors, kernel, screen: 2-of-3 passkeys, email starts only a 72 h time-lock, hourly alerts, one-click cancel, never opens the vault.
5. His decision: move of the Desk ciphertext into the founder (needs the Desk passkeys on the Desk domain once).
6. FV-17: WKD route, after his read-only Caddy paste.
7. FH-1: founder heartbeat (gate open until 6 Dec).

## AUDIT (his 1 Dec 03:50 order: "jitna kaam hua hai repo mein update kero, kitna hua hai audit kero")
Counted from git and from the test logs, nothing from memory.
| Step of the strict order | In the repo | Tested | On his server | Seen live in Chrome |
|---|---|---|---|---|
| 1 frame fix | pushed (81aa3fbe) | build + CSS file | his install ran, frame look owed | owed |
| 2 his passkeys + make key + publish | code ready | wired tests | NOT done (his hands) | owed |
| 3 FV-15 RFC 9421 sha512 doors | pushed (2a6d456b) | cargo 603 pass, wasm vectors equal server | NOT installed | owed |
| 4 FV-14 recovery E207 | pushed (8a1bbabf) | scratch PG16 twice, CHECK 9 of 9 | his sql-run FAILED (his 03:50 word): reason owed, his paste needed | owed |
| 5 ciphertext move | his decision | none | none | none |
| 6 FV-17 WKD | not built | none | needs his Caddy paste | none |
| 7 FH-1 heartbeat | E208 SQL + CHECK_E208 (scratch PG16 twice, 7 of 7 true), server probes.rs + signed door /founder/v1/heartbeat + worker + h3 flag (cargo probes 2 of 2 pass); NOT committed at this line | SQL + Rust only | NOT installed | none |
FH-1 still open: browser card + top-bar dot, kernel-verified frame, HEARTBEAT MATCH gate, install. Nothing of FH-1 is GREEN.
E207 on his server: my scratch ran as a superuser; his database is Supabase. The real error text from his paste decides the fix; no guess (founder law 3: 0.1% doubt = one read-only command, his paste, then the fact).

AUDIT FILE (his 1 Dec 04:07 order): docs/claude/B12-FOUNDER-VS-DESK-AUDIT-01DEC.md = every B12 Desk file against its founder file with line counts and the live look. Real gaps: Security health of the Desk (3 files), WKD, heartbeat rest, E207 error text, his passkeys.

FINAL PLAN (his 1 Dec 10:59 order): docs/claude/B12-FINAL-PLAN-01DEC.md supersedes the order list above; done items there are DO NOT TOUCH.

FV-17 WKD CLOSED (his Caddy paste 1 Dec 11:13): /.well-known/openpgpkey/* on anexomail.com already goes to the Desk's wkd process on 127.0.0.1:4400; no founder WKD is built. Source: B12-FINAL-PLAN-01DEC.md step 6.

- HIS PASTES 1 Dec 2026 11:5x: (1) founder-install OK: service alive, 4/4 saboot SPA=200, exchange no token=401, public key=200, healthz=200, me=401, bridge=401, host https://founderworkspace.anexomail.com/; (2) server origin/main f454b6935 and grep -c E208 sql-applied.tsv = 1 (E208 run). FH-1 heartbeat UI INSTALLED, E208 RUN; my live Chrome look 390/820/1200, probes tls/mail/clamav/ledger and HEARTBEAT MATCH gate still OPEN. His sql-run: koi nayi SQL nahi.

- SECURITY PAGE LIVE LOOK 1 Dec 2026 11:5x (his 'security UI empty hai'): the page is NOT empty (3 cards show) but the vault card says 'Session expired' and recovery 'not available': the vault doors answer 401 with a signature closed word (FV-15) and api.ts hid it as 'Session expired' (heartbeat signed door works with the same session = session fine). FIX written: api.ts shows the real closed word for /founder/v1/vault/ 401, no copy-layer file touched. Heartbeat card + dot LIVE (my Chrome: 7 rows, db 233 ms, signer, h3 edge Working; mail/clamav/ledger No signal). Next: his web install, my look reads the real word, then fix that cause. Still open.

- DO NOT TOUCH AGAIN (his 1 Dec 2026 12:2x order, my live Chrome look 12:26 after his web install, build SAME): FH-1 heartbeat card + top-bar dot (7 rows live), FV-15 RFC 9421 hmac-sha512 vault signed doors (vault state read over the kernel RPC now loads: 'Register the first key / second key / Make the security key' steps shown, no more 'Request signature refused'), FV-14 recovery status door ('No recovery is running', Start a 72-hour recovery button). WIRED: YES / REAL: YES / TECH-LAW CHECKED for the READ paths of those three. Honest limit: 390 and 820 px look, his passkey registration, make key, publish and a real recovery start are NOT seen yet (step 2, his hands). Root cause was wtrpc.rs ALLOW missing the 4 signature headers (fixed 2b87dd2d). Slow Rust compile: install rebuilds only when Rust inputs change (hash), a header-only change forced one rebuild.

- SECURITY VAULT FOLDER 1 Dec 2026 12:3x (his 12:34 order): the sidebar now ends with group System and the folder Security Vault (same page: Company keys, vault with two passkeys + locked key, recovery); page title Security Vault. WRITTEN + built, NOT installed; my live look after his web install. Still open.

- HIS ORDER 1 Dec 2026 12:37: the Desk's 'Security health' on the dashboard does NOT go on the founder dashboard; everything security lives in ONE locked folder Security Vault inside group System (end of sidebar), only he can open it (founder sign-in + fresh passkey touch, server 5 minute lock). My live look 12:37: founder dashboard has NO security health card (Everything is running, 2/2 checks, working features); sidebar still shows the old Security folder until his web install of 0189202b. Written, not installed.

- B12 REMAINING STEPS, ONE BY ONE (his order 1 Dec 2026 12:49, written before compaction, strict, in this order): R1 heartbeat probes ledger + mail_in + mail_out + clamav measured by the server (code, mine); R2 sidebar Security Vault naming install (his web install) + my live look; R3 390/820 look of Security Vault + heartbeat (mine); R4 Security health card inside the founder Security Vault folder, founder data only (default until he answers 'Desk se read'; no Desk mixing); R5 his hands: two passkeys, make key, publish; R6 my live proofs after R5 (touch, 5 min lock, lock on hide, recovery start, FV-16); R7 his decision: ciphertext move, default no move. Heartbeat amber dot cause to find in R3. not finished until R5 and R6 are seen live.

- R1 DONE (written + tested, NOT installed) 1 Dec 2026 12:5x: heartbeat probes ledger (audit chain verify every 300 s), mail_in (LMTP greeting), mail_out (SMTP relay greeting, only when FMAIL_SEND=on), clamav (zPING PONG) in server/founder/src/probes.rs; loopback or unix socket only, an unset address stays No signal; cargo test probes 4 of 4. Next R2: his web install (Rust rebuild), my live look. Not finished.

- ANEXO VAULT (his 12:56 order): the founder sidebar folder (group System) and the page title are now named Anexo Vault (was Security Vault). Written + built, NOT installed; my live look after his install. Still open.

- B12 STEP 2 = GREEN BY HIS ORDER 1 Dec 2026 13:02 (his 'step 2 green likho', his paste: web install OK, my Chrome look): WIRED: YES / REAL: YES / TECH-LAW CHECKED. Seen live on founderworkspace.anexomail.com/#/security: page heading Anexo Vault; Company keys 'Key log verified 1 of 1 in this browser', signed twice (classical + post-quantum), security@anexomail.com Key 0143f65a52d3... published; vault card 'Locked. Touch your passkey (fingerprint, face or device PIN) to open this folder. It closes by itself after 5 minutes.' + Unlock with my passkey; recovery 'No recovery is running'; heartbeat dot green; his phone photo shows sidebar Anexo Vault. DONE, DO NOT REPEAT: E203-E208 run, heartbeat card+dot+7 probes, FV-15 signed vault doors (wtrpc header fix), FV-14 recovery status, key made and published, sidebar group Security with folder Anexo Vault. Honest open: touch-unlock + lock on hide + real recovery start (his touch), 390/820 look, Security health card decision (founder only vs Desk read), ciphertext move default no.

- R1 + R2 = GREEN, seen live in my Chrome 1 Dec 2026 13:08 after his web install (his paste, SAME build): WIRED: YES / REAL: YES / TECH-LAW CHECKED. Sidebar: group Security, folder Anexo Vault. Systems page Heartbeat card: HTTP/3 edge Working, signer Working, Audit hash chain Working 740 ms, Inbound mail Working, ClamAV Working; Outbound mail No signal (relay not set, never invented); Founder database Slow 376 ms (limit 300 ms in E208) so the top-bar dot is amber = honest, a real slow database, not a bug. DONE, DO NOT REPEAT: R1 probes, R2 rename, step 2 key published. NEXT STEPS in order: (a) his ONE touch: Anexo Vault > Unlock with my passkey, then my look (5 minute lock, lock on hide, FV-16); (b) mine: 390 and 820 look of Anexo Vault + heartbeat; (c) mine, tiny new SQL E209: raise the db limit in fhb_service (remote database answers 230-380 ms) so the dot is not amber for a normal day; (d) his word: Security health card inside Anexo Vault, founder data only or Desk one-way read; (e) his word: ciphertext move, default no. Not finished until (a)+(b) are seen live.

- HIS DECISIONS 1 Dec 2026 13:13 (write-before-compaction, STRICT): (1) STEP 2 IS DONE: he already touched his passkey, key made + published, seen live; never ask him to repeat it. (2) ADMIN DESK SECURITY HEALTH FOLDER: in the ADMIN DESK (not the founder side) a folder named Security Vault at the END of the Desk rail; the Desk's Security health card and everything in it stay EXACTLY as built (wired, working, same code, backup intact, nothing deleted); the folder is LOCKED and only HE can open it (Desk's own passkey, fingerprint or QR; no founder code, no founder key, Desk Isolation law stays). Employees never get it: server door refuses everyone but him and the folder is not in their rail. Status: NOT BUILT yet; plan first in the blueprint, then code, then his Desk install, then my live look. (3) Founder side is finished for this phase except: his touch on Unlock with my passkey is NOT needed to repeat, my 390/820 look, the small SQL E209 for the database limit (amber dot), outbound mail relay (No signal, cause not proven: the probe only runs when FMAIL_SEND=on and FMAIL_SMTP_RELAY are set in the founder service; I must not guess his server, read-only paste first). (4) Ciphertext move: default no. Founder sidebar = group Security, folder Anexo Vault (live).

- HIS WORD 1 Dec 2026 13:15 (verbatim meaning, WRITTEN BEFORE COMPACTION, READ THE REPO BEFORE ANY STEP): the ADMIN DESK'S Security health becomes ONE FOLDER at the END of the Desk sidebar named SECURITY VAULT. Everything inside stays AS BUILT: wired, working, intact, the same (no rebuild, no deleted code, the Desk Security phase is NEVER touched, it stays the backup and keeps working). The folder is LOCKED and ONLY HE can open it (his fingerprint or QR passkey on the Desk's OWN passkey domain, never a founder key: DESK ISOLATION LAW). Employees must not be able to open it. It is a Desk change by mount and lock only. Founder side is separate and already done: sidebar group Security, folder Anexo Vault. His touch on Unlock with my passkey is already done by him (his word, already done); I cannot see his touch, only the page state. Outbound mail No signal = the founder mail-out worker is not switched on (FMAIL_SEND / FMAIL_SMTP_RELAY not set on his server), so there is nothing to measure; never invented; switching it on is his decision.

- HIS WORD 1 Dec 2026 14:14: FOUNDER-SIDE SECURITY (sidebar group Security, folder Anexo Vault, Company keys, heartbeat) IS COMPLETE 100% by his word. GREEN: WIRED: YES / REAL: YES / TECH-LAW CHECKED, seen live in Chrome 13:08. CORRECTION: founder mail sender has been ON since 16 Nov 05:47 (direct MX, no relay), so outbound heartbeat No signal is a probe gap (no loopback address to ping), not a switched-off worker. ORDER NOW: (1) outbound mail signal from the real outbox data (worker alive, stuck queue, last successful send) with schema-first read, (2) THEN his haan: Desk Security Vault locked folder (gate DESK-SV).

- HIS WORD 1 Dec 2026 14:14: FOUNDER-SIDE SECURITY (sidebar group Security, folder Anexo Vault, Company keys, heartbeat) IS COMPLETE 100% by his word. GREEN: WIRED: YES / REAL: YES / TECH-LAW CHECKED, seen live in Chrome 13:08. CORRECTION: founder mail sender has been ON since 16 Nov 05:47 (direct MX, no relay), so outbound heartbeat No signal is a probe gap (no loopback address to ping), not a switched-off worker. ORDER NOW: (1) outbound mail signal from the real outbox data (worker alive, stuck queue, last successful send) with schema-first read, (2) THEN his haan: Desk Security Vault locked folder (gate DESK-SV).

- HIS WORD 1 Dec 2026 14:14: FOUNDER-SIDE SECURITY (sidebar group Security, folder Anexo Vault, Company keys, heartbeat) IS COMPLETE 100% by his word. GREEN: WIRED: YES / REAL: YES / TECH-LAW CHECKED, seen live in Chrome 13:08. CORRECTION: founder mail sender has been ON since 16 Nov 05:47 (direct MX, no relay), so outbound heartbeat No signal is a probe gap (no loopback address to ping), not a switched-off worker. ORDER NOW: (1) outbound mail signal from the real outbox data (worker alive, stuck queue, last successful send) with schema-first read, (2) THEN his haan: Desk Security Vault locked folder (gate DESK-SV).

- FH-2 WRITTEN + TESTED, NOT INSTALLED (his 14:14/14:18 order, outbound signal first): SQL E209 (public.fhb_outbox_sample append-only trend table with forced RLS, fhb_mail_out_eval_209 pure rule with closed words idle/flowing/late/stuck/failing, fhb_mail_out_probe reading the real outbox: oldest due age, stuck in sending, sent/failed in the last hour, advisory lock + statement timeout, selftest, CHECK_E209; db limit 300 -> 600 ms) tested on scratch PG16 (E208+E209 run twice, CHECK 8 of 8 true, probe cases empty/late/stuck/flowing right) + Rust probes.rs worker calls fhb_mail_out_probe when FMAIL_SEND=on (probes tests 4/4). WHY: the sender runs direct MX since 16 Nov so there was no relay address to ping. Next: his sql-run, then his founder-install, then my live Chrome look (Outbound mail must leave No signal). RULE 52 COMBO: S=yes M=N/A L=yes. Not done until his installs and my live look.

- 1 Dec 2026 14:36 PKT: E209 SQL (FH-2) IS GREEN ON HIS SERVER: his sql-run paste shows CHECK_E209 8 of 8 OK (outbox sample table with forced RLS, append-only triggers, probe function, anon/authenticated closed, db limit 600 ms, mail_out limit 60000 ms, selftest) and CHECK_E208 7 of 7 OK, DONE: sab theek. WIRED: YES / REAL: YES / TECH-LAW CHECKED for the SQL part. The phase FH-2 as a whole (Outbound mail leaves No signal) waits for his ONE founder-install (Rust probes.rs calls fhb_mail_out_probe) and my live Chrome look. NEXT: founder-install line, my Chrome look of Systems heartbeat, then his haan for the Desk Security Vault folder (gate DESK-SV).

- 1 Dec 2026 14:45 PKT: HIS founder-install paste: 4/4 saboot OK (SPA 200, exchange without token 401, Ed25519 signing ON, public key 200, healthz 200, me/bridge without token 401), founder service alive; Rust with the E209 outbox probe is INSTALLED on his server. My live Chrome look of Outbound mail is next (not written done until seen). HIS CLEAR WORD 14:43 on the Desk Security Vault: the ADMIN DESK Security health dashboard cards stay AS THEY ARE, every code intact; the ONLY work = create a folder at the BOTTOM of the Desk sidebar named SECURITY VAULT and MOVE the Security health into it (nothing rebuilt, nothing deleted, no new logic); only after the move he gives the next step. Desk files only, no founder mixing.

- 1 Dec 2026 14:50 PKT: FH-2 IS GREEN (WIRED: YES / REAL: YES / TECH-LAW CHECKED): E209 SQL (his sql-run CHECK_E209 8 of 8) + Rust probes.rs (his founder-install 4/4 saboot) + MY LIVE CHROME LOOK at 1536 px after a hard reload: Systems > Founder heartbeat says "every measured service is working", HTTP/3 QUIC edge 0 ms, Founder database 313 ms, signer 0 ms, Audit hash chain 476 ms, Inbound mail 0 ms, OUTBOUND MAIL Working 0 ms (was No signal), ClamAV 0 ms; the top-bar dot is green (was amber). 390 / 820 look of the heartbeat card still owed. NEXT: his word 14:43 = Desk Security Vault folder: MOVE the Admin Desk Security health into a folder at the BOTTOM of the Desk sidebar named SECURITY VAULT, nothing rebuilt, Desk files only; I start it now (contract line in CURRENT.md first).

- 1 Dec 2026 15:0x PKT: SV-1 WRITTEN + TESTED, NOT INSTALLED (his 14:43 word): the Admin Desk Security health is MOVED into a folder SECURITY VAULT at the END of the Desk rail (DeskShell.tsx one NAV item, desk_cards.ts VAULT_KEY/VAULT_GROUP, DeskCards.tsx grid no longer lists it); same page, same route /dashboard/security, same code (DeskSecurity.tsx, security.rs, AD12 untouched); desk tests 208 + 1 new pass, build ok. The LOCK (only he opens it) waits for his next word. Next: his ONE web install (desk-install.sh), my live Chrome look at admindesk, then he gives the next step. RULE 52 COMBO: S=yes M=N/A L=yes.
