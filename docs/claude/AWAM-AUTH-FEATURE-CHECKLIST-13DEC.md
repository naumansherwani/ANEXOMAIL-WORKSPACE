
# AW-SIGNIN (P7-AUTH) FEATURE CHECKLIST (13 Dec 2026). Every line has a gate id BL-AWAM-AUTH-n that looks INTO the code or file named.

| No | Feature | Where | State |
|---|---|---|---|
| AUTH-1 | S0 read-only sign-in look: real shape of account_sessions, client rights, whether a door may end a sign-in session, two-step count, old-row load; prints no secret | docs/cursor-work/server/auth-signin-look.sh | IN CODE, tested on a scratch database |
| AUTH-2 | The Account page description no longer promises two-step verification (his no 2FA law) | src/routes/app.account.tsx, test src/lib/no-two-step.test.ts | IN CODE, 3 tests pass |
| AUTH-3 | The technology of the phase (T1 to T8) and the eight findings are written before any sign-in code | docs/claude/AWAM-SIGNIN-S0-AUDIT-13DEC.md | WRITTEN |
| AUTH-S1 | Session doors (login, refresh, logout, sessions list, end a session): SQL E233 + Rust | planned, gate ids join the code | NOT YET, waits for the look paste |
| AUTH-S2 | Sign-up, identity claim, onboarding, profile | planned | NOT YET |
| AUTH-S3 | Password and links | planned | NOT YET |
| AUTH-S4 | Two-step routes retired | planned, his word | NOT YET |
