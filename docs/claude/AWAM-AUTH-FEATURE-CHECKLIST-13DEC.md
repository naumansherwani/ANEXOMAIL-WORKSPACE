
# AW-SIGNIN (P7-AUTH) FEATURE CHECKLIST (13 Dec 2026). Every line has a gate id BL-AWAM-AUTH-n that looks INTO the code or file named.

| No | Feature | Where | State |
|---|---|---|---|
| AUTH-1 | S0 read-only sign-in look: real shape of account_sessions, client rights, whether a door may end a sign-in session, two-step count, old-row load; prints no secret | docs/cursor-work/server/auth-signin-look.sh | IN CODE, tested on a scratch database |
| AUTH-2 | The Account page description no longer promises two-step verification (his no 2FA law) | src/routes/app.account.tsx, test src/lib/no-two-step.test.ts | IN CODE, 3 tests pass |
| AUTH-3 | The technology of the phase (T1 to T8) and the eight findings are written before any sign-in code | docs/claude/AWAM-SIGNIN-S0-AUDIT-13DEC.md | WRITTEN |
| AUTH-4 | One row per sign-in session: account_sessions gets the column sid and a unique index; an old token-hash row of the same token is adopted, a token refresh stays the same row | docs/cursor-work/sql/E233_signin_sessions_and_events.sql (session_touch233) | IN CODE, selftest + scratch database |
| AUTH-5 | The client roles lose EVERY right on account_sessions (his look: anon and authenticated held all of them); three RESTRICTIVE deny policies; truncate wall ENABLE ALWAYS | docs/cursor-work/sql/E233_signin_sessions_and_events.sql | IN CODE, CHECK rows 2, 3, 10 |
| AUTH-6 | The sign-in event ledger signin_events233: append-only, one chain per account, SHA-256 AND SHA-512, every line checked by the database when it is written, forced row level security | docs/cursor-work/sql/E233_signin_sessions_and_events.sql (signin_events_guard233, signin_event_append233, signin_events_verify233) | IN CODE, a forged, changed or removed line is refused |
| AUTH-7 | End a device REALLY ends it: session_end233 deletes the real sign-in session and its refresh tokens, stamps the row, writes the ledger line, in one transaction; the same answer for a missing and a foreign session; a brake (30 in ten minutes, ONE refused line) | docs/cursor-work/sql/E233_signin_sessions_and_events.sql | IN CODE, auth_session_alive true before and false after |
| AUTH-8 | The list is the truth: session_list233 reads the sign-in session table of the auth service, the current session first, never another account | docs/cursor-work/sql/E233_signin_sessions_and_events.sql | IN CODE |
| AUTH-9 | The old ghost rows: session_legacy_close233 is a DRY RUN by default (counts only); apply only on his word | docs/cursor-work/sql/E233_signin_sessions_and_events.sql | IN CODE, not applied |
| AUTH-10 | Wall census signin_wall_drift233 (must be empty), DDL guard signin_guard233 (a later GRANT, a disabled wall, a dropped policy, an old end door or a drop is refused; the file can still repair itself), install line on the E225 ledger | docs/cursor-work/sql/E233_signin_sessions_and_events.sql, docs/cursor-work/sql/CHECK_E233.sql (14 rows) | IN CODE, reverse test done |
| AUTH-11 | Rust doors session.list and session.end (Rust only, no Bun fallback); rules in sessx_core.rs (uuid shape, session id of a verified token, device names equal to the old code) | server/rust/sessx_core.rs, server/rust/sessx_glue.rs | IN CODE, 8 + 2 unit tests, end to end against the real SQL |
| AUTH-12 | After an end the engine forgets that session AT ONCE (the 5 second alive answer and the 20 second token cache), so the device is out without a wait (finding A6) | server/rust/sessx_glue.rs (forget_session) | IN CODE, unit test and end to end |
| AUTH-13 | The session doors are VERIFIED doors: WebTransport first, signed HTTP/3 fallback, four proofs (area session. on both sides, lists kept equal by a test) | server/rust/ansign_core.rs, src/lib/answer-verify.ts | IN CODE |
| AUTH-14 | The Account page asks the Rust doors (never the old Bun path), names a device without a record Earlier sign-in, says refusals in plain words | src/routes/app.account.tsx, src/lib/account-sessions-pure.ts (+ test) | IN CODE, 6 tests |
| AUTH-15 | The old sign-in code (still the login road until S1b) writes ONE row per sign-in session through session_touch233; a failure never stops a sign-in | server/routes/auth.ts (saveSession), server/lib/session-id.ts (+ test) | IN CODE, 3 tests |
| AUTH-16 | Installer: module sessx registered (two procedures, post-check); the look prints the E233 numbers, the wall census and the ghost-row dry run | docs/cursor-work/server/rust-engine-install.sh, docs/cursor-work/server/auth-signin-look.sh | IN CODE |
| AUTH-S1b | Login and refresh as Rust doors (the two signatures over a browser nonce, no founder branch), logout through session.end | planned, gate ids join the code | NOT YET |
| AUTH-S2 | Sign-up, identity claim, onboarding, profile | planned | NOT YET |
| AUTH-S3 | Password and links | planned | NOT YET |
| AUTH-S4 | Two-step routes retired | planned, his word | NOT YET |
