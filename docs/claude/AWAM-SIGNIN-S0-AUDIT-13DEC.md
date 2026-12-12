
# AW-SIGNIN (P7-AUTH), STEP S0: THE SIGN-IN AUDIT AND THE TECHNOLOGY OF THIS PHASE (13 Dec 2026)

SIDE: AWAM main line. PHASE: P7-AUTH, name AW-SIGNIN, wave A of docs/claude/AWAM-LOVABLE-MIGRATION-PLAN-13DEC.md. PACKAGES: every package (Basic, Pro, Business, Business Pro, Business Premium, Business Max); signing in has no plan restriction. His 13 Dec 2026 01:32 PKT words: SHURU KERO, DUNIYA KA ADVANCE LEVEL LIKHO, FOOTER AUR RULE 52 KI ADVANCE TECHNOLOGY KAUN SI HAIN PEHLE YEH DEFINED KERO, REPO KE TOP PE LIKHO, WEBSEARCH SE, GATES KO LAW UNIVERSAL DO, SARA DATA GATES KO DO, BAAD MAIN GATES SE EK EK CODE DOT KE SAATH MATCH KERO.

## 1. THE TECHNOLOGY OF AW-SIGNIN (defined before any code; every line becomes a checklist line with a gate id WITH its code)

| No | Layer | What it means in this phase | Footer or sign-in promise it moves |
|---|---|---|---|
| T1 | Rust, Tokio, Axum | every sign-in door gets a Rust twin; Bun route off only when the twin is GREEN and he says so | Backend Engine |
| T2 | WebTransport first, signed HTTP/3 fallback | the doors that run AFTER sign-in (sessions list, end a session, sign out, profile, password change) join the verified list and travel the footer road | Advance Network Layer |
| T3 | The four proofs | their answers carry Ed25519, ML-DSA-65, HMAC-SHA256 and the SHA-256 and SHA-512 seal, checked by the Rust WASM kernel | Kernel verifies every answer |
| T4 | Doors BEFORE sign-in (login, sign-up, forgot password, sign-in link) | no session key exists yet, so no HMAC or seal is possible: they travel HTTP/3 with TLS 1.3 AES-256-GCM and X25519MLKEM768, and their answer carries the two signatures (Ed25519 AND ML-DSA-65) over a browser nonce | HTTP/3, TLS line, hybrid signatures |
| T5 | PostgreSQL steel SQL | one atomic door per change, forced row level security, no client write right, SHA-256 AND SHA-512 ledger line for every security event (sign-in, sign-out, session ended, password changed), DDL guard, selftest, reverse test | Hash chains, row-level security |
| T6 | Passkeys first | passkey sign-in stays the first road; password sign-in keeps working; AWL-4 (passkey door fully in Rust with generic errors and a sign-in hash chain) is inside this phase | Passkeys |
| T7 | Device bound session (DBSC) | proposal for the END of this phase, his word needed: bind the session to the device so a stolen token is useless on another machine; the founder side already runs it, awam gets its own copy of the pattern, never an import | DBSC line of the footer |
| T8 | No second step | his 10 Nov law: no 2FA in awam; the five two-step routes are not migrated | sign-in box |

Rule kept from NIST SP 800-63B-4 (session section, result list and section title only, nothing quoted): a session ends for real on sign-out, an ended session cannot come back, re-sign-in after a set time. Rule kept from the DBSC announcements (result list only): the idea is live in Chrome since April 2026; nothing is claimed for awam until it is built and seen.

## 2. WHAT THE LOVABLE FILE DOES TODAY (server/routes/auth.ts, 1,329 lines, 25 routes; read, nothing changed)

Screen callers (src, not tests): login 2, refresh 7, session 6, logout 1, sessions 2, profile 2, onboarding 2, identity claim 2, recovery 2, sign-up 1, appeal 1, forgot 1, reset 1, change password 1, sign-in link 2, oauth callback 1, two-step 7 (in a card that is mounted nowhere). All of them are direct api() calls, so on Business Max they still reach Bun today.

## 3. FINDINGS (loopholes of the Lovable code; each is fixed in the Rust twin, never copied)

| No | Finding | Why it matters | Fixed in |
|---|---|---|---|
| A1 | End this device (DELETE /sessions/:id) only stamps a row in account_sessions; it does NOT end the real sign-in session. Neither the Rust engine (auth_session_alive reads auth.sessions) nor Bun reads that stamp | the other device stays signed in and can refresh for ever: the button does nothing real | S1, SQL E233 |
| A2 | account_sessions is keyed by the hash of the access token, and every refresh makes a new token, so one device becomes a new row every hour | the device list fills with copies; a user cannot tell which is which | S1, SQL E233 (key = sign-in session id) |
| A3 | the table grants DELETE to the client role | a signed-in client can delete rows and hide a device from the list | S1, SQL E233 (no client write right) |
| A4 | the awam login route carries the founder bootstrap (an env password branch and a founder workspace maker) | founder logic inside the awam door; founder and awam must never be mixed | S1: the Rust awam login has NO founder branch; the founder signs in at his own portal |
| A5 | no ledger of sign-ins, sign-outs, ended sessions or password changes | nothing to show a customer who asks who signed in | S1, SQL E233 |
| A6 | sign-out ends the session at the auth service but the Rust engine keeps a token valid in its cache for up to 20 seconds and a session answer for 5 | small window, to be closed by dropping the cache entry on sign-out | S1 |
| A7 | the Account page description still promised two-step verification | against his law | FIXED NOW (AUTH-2) |
| A8 | passwords are limited to 6 to 15 characters in the Lovable code | too short a ceiling; the limit is his product decision | S3, his word |

## 4. THE LIVE LOOK COMES BEFORE THE SQL (the standing method since the E227 to E229 mistakes)

docs/cursor-work/server/auth-signin-look.sh (read only, numbers and names only) prints the real shape of account_sessions, who may write it, whether a door of ours is allowed to end a sign-in session (the fix of A1 depends on it), how many accounts still have two-step on (S4 depends on it) and the old-row load. E233 is written against that paste, on a scratch database built from the real files, run twice with a reverse test.

## 5. SUB-PHASES

S0 this audit and the look (now). S1 session doors: login, refresh, logout, sessions list, end a session (E233 + Rust). S2 sign-up, identity claim, onboarding, profile. S3 password and links (forgot, reset, change, sign-in link, recovery, appeal, oauth callback). S4 the five two-step routes retired after the look shows no enrolled account, his word. Safety: the old road stays until each twin is proven with a real sign-in by him; every install prints its rollback line. Billing-sync is NOT part of this phase and is not touched (his word).

## 6. HIS LOOK PASTE (13 Dec 2026 01:59 PKT) AND WHAT S1 DID WITH IT

Facts of the paste (read only): account_sessions has NO sid column; anon AND authenticated hold EVERY right on it (worse than the repo file said); row level security on, not forced, one select policy; 553 rows, 478 "live", 11 accounts, 132 live rows on one account, 343 live rows older than 30 days (ghosts of the token-hash key); auth.sessions 367 rows for 18 accounts; the door owner (postgres) MAY delete from auth.sessions and auth.refresh_tokens; two-step: 0 factors, 0 accounts (so S4 can retire the five routes on his word); signup_holds and identity_claims do not exist; newest applied E file E232.

S1 IN CODE (written and tested, see docs/claude/AWAM-AUTH-FEATURE-CHECKLIST-13DEC.md AUTH-4 to AUTH-16):
- SQL E233 (docs/cursor-work/sql/E233_signin_sessions_and_events.sql, CHECK_E233.sql 14 rows): A1 fixed (session_end233 deletes the real sign-in session), A2 fixed (one row per sign-in session, column sid), A3 fixed (no client right, restrictive deny policies, truncate wall), A5 fixed (signin_events233, SHA-256 AND SHA-512 chain, every line checked when written).
- Rust sessx (session.list, session.end): A6 fixed (the engine forgets an ended session at once); verified doors (footer road, four proofs).
- The Account page asks the Rust doors; the old sign-in code writes one row per session.
NOT IN S1 (next step S1b): login and refresh as Rust doors (T4: two signatures over a browser nonce; A4: no founder branch). They stay on the old road until the Rust twins are proven by his real sign-in.
NOT CHANGED BY THE INSTALL: his 478 old rows. session_legacy_close233 only counts them (dry run); they are stamped ended only on his word. The list no longer reads them: it reads the real sign-in sessions.
HONEST LIMITS: a sign-in session that began before E233 has no device name until that device opens the Account page (it then names itself) or signs in again; such a line reads "Earlier sign-in". The list shows at most 100 sessions. The Rust doors do not see the network address of the caller (the engine dispatch has no headers), so the address on a line comes from the sign-in code only.

T7 DBSC: HIS WORD 13 Dec 2026 03:30 = YES, by the three proposals: (1) Chrome gets a device bound session; Firefox and Safari keep a normal session and are NOT blocked; (2) first only record who is bound, nobody is signed out; the lock comes later on his word, with rollback; (3) it is built at the END, after T1 to T6 are GREEN. Checklist AUTH-38.

T1 TO T6 IN CODE (13 Dec 2026, sub-phases S2 and S3, written and tested, NOT INSTALLED): every door before sign-in has a signed Rust twin (acctx: sign-up, review request, forgot, reset, sign-in link; passkey and recovery-code sign-in on the signed road); the account doors after sign-in are the area me.* (WebTransport first, signed HTTP/3, four proofs); password change and reset end the other sign-in sessions for real; every account event is a SHA-256 AND SHA-512 ledger line. Checklist AUTH-25..37. NOT MIGRATED ON PURPOSE: the five two-step routes (his law, S4), the social sign-in callback (no screen starts a social sign-in, so that path is dead code and is retired with S4), auth.session stays on the plain WebTransport-first road so a browser without a kernel can still open the app.
