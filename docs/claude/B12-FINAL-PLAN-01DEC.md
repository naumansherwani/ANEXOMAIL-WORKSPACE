# B12 FINAL PLAN (his 1 Dec 2026 order). AFTER ANY COMPACTION: READ THIS FILE ONLY, THEN DO THE FIRST OPEN PHASE. NO NEW PLAN, NO RE-AUDIT, NO TOUCHING WHAT IS DONE.
His word: "carbon copy" = the Desk's B12 code MOLDED to the founder (founder names, founder tables, founder doors, founder sign-in), NOT a link and NOT a mix. Desk and founder stay two separate systems (DESK ISOLATION LAW). The Desk's own Security phase is NEVER touched again.
B12 GOAL (his words): the company key of security@anexomail.com is made, nobody but him holds it, and every browser can check that the key shown is the real one. Needed UI = key log card, vault card, recovery card (all built). Nothing more is copied.
TARGET LOOK = his two Desk photos: card COMPANY KEYS ("Key log verified 1 of 1 in this browser", security@anexomail.com published, signed twice classic + post-quantum) and card SECURITY KEY VAULT ("Sealed. Version 1, N keys can open it", Open with key buttons). The founder page must show the same cards with the founder's own keys, on the founder domain.

## DONE: DO NOT TOUCH AGAIN (proof in brackets)
D1 SQL E203 vault + passkey gate, E204 key log + Merkle + signed head + PQ half, E205 key log guard, E206 publish behind a touch (his sql-run pastes: each "OK - ledger mein likh diya", CHECK_E203..E206 OK, E65 sweep OK). GREEN: WIRED: YES / REAL: YES / TECH-LAW CHECKED.
D2 Rust doors: vault (challenge, passkey-register, touch, state, put, open, publish, lock), key log (keys/state, inclusion, consistency), WebAuthn passkey.rs, http_sig.rs RFC 9421 sha512 (cargo 603 pass), installed by his web installs.
D3 Kernel 0.24.0 (vault@1, keylog@1, httpsig@1, ML-DSA-65 + Ed25519, ML-KEM-768 + X25519, AES-256-GCM + HKDF): live on his server, my Chrome fetched it, sha equal to the repo, application/wasm.
D4 Browser: Security folder in the sidebar, FounderKeyLog + FounderVault + FounderRecovery cards, founder_security.css (CSP style-src self): live frame computed 0.8 px solid border, 14 px radius, 14 px padding on both boxes (my Chrome).
D5 Copy system (15 layers) + gates VAULT MATCH, TECH FLOW, SQL WORLD-CLASS, DESK ISOLATION: gate 0 fail.
D6 Audit: docs/claude/B12-FOUNDER-VS-DESK-AUDIT-01DEC.md (every Desk B12 file against its founder twin; SQL objects compared; no mixing: 0 Desk words in executable founder SQL, 0 founder words in the Desk).
D7 Code written, tested, pushed, NOT yet proven live with real passkeys: FV-14 recovery card + E207, FV-15 signed vault doors, FH-1 E208 + probes.rs + /founder/v1/heartbeat.
Honest limit kept on record: the vault with real passkeys, the recovery card with real data and the live signed vault door call have not been seen working live (my Chrome session expired; he has not registered passkeys). Those are phases P2 and P3 below, not "done".

## FINAL ORDER = HIS 03:26 ORDER (same as gate FV-ORDER), nothing else. One step at a time, nothing starts before the one above is proven.
1 His install of the frame fix + my live computed-style look. STATE: DONE (his web install ran, live frame 0.8 px border, 14 px radius, 14 px padding).
2 His two passkeys on the founder domain, make key, publish certificate; then my live look (touch, 5 minute lock, lock on hide, vault doors over h3, FV-16). STATE: OPEN, his hands. (His word 1 Dec 11:48: ALL SQL IS RUN, nothing pending, never give the sql-run line again and no read-only SQL check; the earlier read-only command is CANCELLED.)
3 FV-15 RFC 9421 HMAC-SHA-512 signed doors. STATE: BUILT + INSTALLED, live signed-call proof comes with step 2.
4 FV-14 recovery (E207). STATE: BUILT + INSTALLED, live proof comes with step 2.
5 His decision: move of the Desk ciphertext. STATE: OPEN, his word. Default: no move.
6 FV-17 WKD. STATE: CLOSED, nothing to build. His Caddy paste (11:13): anexomail.com already routes /.well-known/openpgpkey/* to 127.0.0.1:4400 = the Desk's own wkd process (repo-managed by admin-desk/scripts/wkd-caddy.sh), live. The founder does NOT get a second WKD (one path, one backend; the Desk's stays intact by his word). Only if he ever wants the directory to serve the FOUNDER key log is there new work, and that is his decision.
7 FH-1 founder heartbeat. STATE: E208 RUN + UI card + dot INSTALLED (his pastes 11:5x); live Chrome look, remaining probes, HEARTBEAT MATCH gate OPEN.
8 DROPPED by his word (11:10: only what the B12 goal needs): the Security health card is the Desk's staff card (B3), not B12, and the founder is one owner. No E209, no card.
RULES FOR EVERY STEP: 390 / 820 / 1200 look, RULE 52 COMBO, research line in blueprint first, gate 0 fail, ONE install command per reply, never write GREEN without WIRED: YES / REAL: YES / TECH-LAW CHECKED, Desk code never edited.


FH-1 UI WRITTEN (not installed): founder-web/src/heartbeat/ (heartbeat_pure.ts + test 5/5, heartbeat_api.ts, FounderHeartbeat.tsx card on Systems page, HeartbeatDot in top bar, founder_heartbeat.css file). Open: E208 sql-run check, web install, live look 390/820/1200, probes tls/mail/clamav/ledger.

HIS WORD 1 DEC 2026 11:48 (in anger): NO SQL IS PENDING, EVERY SQL IS RUN (his sql-run pastes: 'koi nayi SQL nahi'). Claude never gives the sql-run line or a ledger check again; only the WEB install (founder-install) is next. If E208 ever shows as missing live, Claude finds it from the app, not by asking him.

- HIS PASTES 1 Dec 2026 11:5x: (1) founder-install OK: service alive, 4/4 saboot SPA=200, exchange no token=401, public key=200, healthz=200, me=401, bridge=401, host https://founderworkspace.anexomail.com/; (2) server origin/main f454b6935 and grep -c E208 sql-applied.tsv = 1 (E208 run). FH-1 heartbeat UI INSTALLED, E208 RUN; my live Chrome look 390/820/1200, probes tls/mail/clamav/ledger and HEARTBEAT MATCH gate still OPEN. His sql-run: koi nayi SQL nahi.

- SECURITY PAGE LIVE LOOK 1 Dec 2026 11:5x (his 'security UI empty hai'): the page is NOT empty (3 cards show) but the vault card says 'Session expired' and recovery 'not available': the vault doors answer 401 with a signature closed word (FV-15) and api.ts hid it as 'Session expired' (heartbeat signed door works with the same session = session fine). FIX written: api.ts shows the real closed word for /founder/v1/vault/ 401, no copy-layer file touched. Heartbeat card + dot LIVE (my Chrome: 7 rows, db 233 ms, signer, h3 edge Working; mail/clamav/ledger No signal). Next: his web install, my look reads the real word, then fix that cause. Still open.

- E208 EDITOR ERROR FIXED 1 Dec 2026 12:1x (his Supabase editor paste: P0001 E208 selftest: no probe = unknown): the selftest assumed 'db' had no probe, but the live worker already probes db every 4 s. Selftest now uses two private rolled-back test services (zz_selftest_a/b), independent of live data. Scratch PG16 tested twice: empty DB and with a fresh live db probe, both 'ALL RULES PASSED', CHECK_E208 7 rows t, 0 test rows left. File: docs/cursor-work/sql/E208_founder_heartbeat.sql.

- FV-15 ROOT CAUSE FOUND live 1 Dec 2026 12:1x: after the web install the vault card said 'Request signature refused: required' (sig_required). The kernel WebTransport RPC (wtrpc.rs ALLOW list) dropped the four RFC 9421 headers signature-input, signature, x-fo-nonce, content-digest, so the server never saw them. FIX written: those four added to ALLOW + test the_fv15_vault_signature_headers_pass_the_kernel_rpc (wtrpc tests 10 of 10, cargo check compiles). Needs his web install (Rust rebuild), then my live look at #/security. Still open.
