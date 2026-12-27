# LIVE OLD SERVER AGAINST THE REPO, 27 Dec 2026 (his 22:54 word: "EK EK LINE READ KERO LIVE CHORME SE MATCH KERO YEH DIFFERNECE KAUN SA PHIR USE DIFFERNECE KO REPO MAIN LIKHO")

Sources: his server pastes of brain-drift-check.sh (same=42 diff=13 missing-live=2) and brain-drift-diff.sh (27 Dec 22:5x), the repo history, and
Claude's own new Chrome tab (signed out, read only, closed after; his tabs untouched). An answer 401 means the old door still runs and asks for a
sign-in; 410 means it is closed; 404 means it does not exist.

Why it happened: the WEB line (pull.sh) installed only the website files; the old Bun server got code only through separate brain-*-install.sh
patch lines, so every Bun fix made in the repo after those patches never reached the server. None of the 13 live files equals any repo version
exactly (only routes/security.ts equals the repo of 27 Dec 22:01 minus one commit): the live files are older repo files with hand patches.

| File | His diff (repo adds / live only) | Live Chrome fact | What it means | Brought to the repo by |
|---|---|---|---|---|
| lib/founder-host-guard.ts | missing live (33 lines) | - | the guard that keeps founder hosts off the old server is not live | brain sync |
| lib/session-id.ts | missing live (14 lines) | - | session id helper used by the newer auth.ts | brain sync |
| lib/plan.ts | +6 / -2 | - | newer plan names | brain sync |
| routes/auth-passkey.ts | +12 / -2 | - | newer passkey rules | brain sync |
| routes/auth.ts | +80 / -114, live has the four two-step routes | the two-step doors answer 401 and 400, a made-up door 404: **LOOPHOLE, the two-step doors still run** | his no-2FA law (10 Nov, 16 Dec) is not live on the old server | brain sync, proof: two-step door 404 |
| routes/billing-sync.ts | +36 / -11, repo closes intent, settle, sync, guest-intent (410) | /api/billing/intent 401, /api/public/billing/sync 401, /api/public/billing/guest-intent 400: **the old checkout doors still run** | the repo moved them to Rust; live still serves them | **waits for his word** (Polar NO TOUCH) |
| routes/calendar.ts | +0 / -0 (only line ends or spacing differ) | - | no code change | brain sync |
| routes/crm.ts | +6 / -2 | - | E228 and E229 shape | brain sync |
| routes/mail-compose.ts | +4 / -4 | - | customer words cleaned (22 Dec) | brain sync |
| routes/mail.ts | +4 / -2 | /api/mail/send 410 | the sender is closed by the 25 Dec patch; the repo has the same closing in its own form | brain sync, proof: old mail sender 410 |
| routes/org.ts | +27 / -8, live serves the old export | /api/org/export 401: **LOOPHOLE, the old Org export still runs** (no owner check, 5,000 row cut, raw token in the address: the Lovable faults closed in P7.2) | P7.2 retired it in the repo only | brain sync, proof: old org export 410 |
| routes/release.ts | +10 / -6 | - | founder release check expects 410 from moved doors | brain sync |
| routes/revenue.ts | +9 / -7 | - | money census reads only the real revenue view (E222) | brain sync |
| routes/security.ts | +16 / -10 | - | the earned security score (S9) | brain sync |
| routes/workspace.ts | +7 / -43 | /api/workspace/invitations 410 | closed tonight by the patch line; the repo closes it in its own form | brain sync, proof: old invite door 410 |
| index.ts, anexochat.ts, mail-worker.ts, config, accounts, mail | not compared before tonight | /api/settings/list 401: **the old settings door still runs** (the repo index.ts answers 410 since 24 Dec) | the drift check looked only at routes and lib | brain sync, proof: old settings 410 |

Files only on the live server (lib/leo-brain, lib/rag-memory and others) are imported by the repo code and are never deleted.

After the next WEB line, BRAIN MATCH must show diff=0 missing=0 with only routes/billing-sync.ts named as kept apart.
- 27 Dec 2026 23:54 PKT, his word: "billing-sync(YEH MERI HAAN HAI LEKINN YEH USI PHASE MAIN K11.3 KE NADAR FIX HOGAY". So routes/billing-sync.ts is brought to the repo (old checkout doors closed on the old server, Polar Rust program never touched) INSIDE K11.3, not before.
