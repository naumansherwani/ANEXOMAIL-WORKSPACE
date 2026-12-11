# AWAM TEST ACCOUNTS: THE WAY (saved 10 Dec 2026 03:5x PKT by his word: TAREEKA KO SAVE KERO KISI FOLDER MAIN)
> **A TEST ACCOUNT IS A REAL USER (his 11 Dec 2026 word, standing):** the only difference is that it logs in without paying; no fake, mock or seeded data, ever; an empty workspace with a live wire is the real thing. Full rule and the list of differences: docs/claude/AWAM-TEST-ACCOUNT-IS-A-REAL-USER-11DEC.md


This is the ONE way every awam package test account is made and given its password. It is the Hub / Lovable-gold way. It was proven on his server on 10 Dec 2026
(business.max.test and business.premium.test: password set, GoTrue password-grant HTTP 200 for both). Never invent another way.

## The install is EXACTLY two lines (his rule, every package, never a third)
1. SQL  = `git -C /opt/anexomail-web fetch -q origin main && bash <(git -C /opt/anexomail-web show origin/main:docs/cursor-work/server/sql-run.sh) 2>&1 | tail -25`
   The SQL line has NO account step and stays untouched (his words: SQL WALA INTACT RAHY GA, YEH SQL SE PASSWORD MAANGNE LAGA HAI, YEH TOH WEB INSTALL SE ATA HAIN).
2. WEB  = `git -C /opt/anexomail-web fetch -q origin main && bash <(git -C /opt/anexomail-web show origin/main:docs/cursor-work/server/pull.sh) 2>&1 | tail -30`
   At its very end (only after build OK and /health 200) pull.sh runs docs/cursor-work/server/max-account.sh from origin/main. That is where the server asks the password.

## What the server does (docs/cursor-work/server/max-account.sh)
- Guards: the plan ids exist in workspace_plans (E201) and the closed plan lists accept them (E219 business_max, E220 business_premium). Otherwise a plain line says run the SQL line first.
- E76 test registry: `public.register_test_account(email, note)` BEFORE the seed (a name that matches x.test is refused with handle_reserved otherwise).
- Password: asked TWICE from a silent prompt written to and read from /dev/tty (so it shows even through `| tail`). Both entries must match, at least 6 characters. One password for all accounts of the run.
  Never stored: no file, no history, no repo, no chat, no random password file. It reaches psql ONLY as a stdin line `\set pw '...'` (never the command line or ps) and is hashed with crypt().
  Error text masks it as `<password>`.
- New account: the E28 seed (docs/cursor-work/sql/E28_seed_buyer_test_account.sql) through stdin with handle, name, org, own test domain, plan. Existing account: its encrypted_password is updated with crypt().
- Asks only when needed: an account is missing, or its password was not yet given. Marker /var/lib/anexomail/max-test-accounts.done holds only the handles (no secret). RESET=1 asks again.
- Proof: GoTrue password-grant (the website login way), printed without the password; then WEBSITE RASTA (read only, no password, admin magic-link token): Brain /api/auth/session fields and Rust /rpc/billing.subscription fields for each account and for pro.buyer as the known good one.
- Old random password files of the first (wrong) version are removed after the password is set.

## To add another package account (Premium dashboard, Business Pro, Business)
Add one row to the ACCOUNTS array of max-account.sh (handle | display name | org name | test domain | plan id), make sure its plan id is in the closed plan lists (a new E-file widening them, like E219 and E220), then the same two lines. Never a new script, never a third line.

## How he logs in
Awam site, email = the handle@anexomail.com, password = what he typed at the WEB prompt. Founder test names (.test) skip the passkey gate (E76 wall 3), so email and password are enough.

## Mistakes never to repeat (each cost him hours)
- A random password in a file he must cat. (The repo way is the prompt: bizpro-login-fix.sh and admin-desk/scripts/desk-owner.sh.)
- The account step inside the SQL line. (Password is a WEB step.)
- A third install line.
- Writing the step before reading the repo way.
Gate ids: BL-AWAM-MX-57 (registry), 58, 59 (pull.sh runs the step), 60 (prompt twice), 61 (stdin hash), 62 (website look), 63 (this file).

## Company domain of a test account (10 Dec 2026 19:1x PKT, his word)
A test account must look like a NEW CUSTOMER, never like the founder. The test company domains are neutral (maxcompany.example.com, premiumcompany.example.com); the founder's own company name (axonetis) is never used for a customer-style account. max-account.sh runs `align_domain` on every WEB install: it fixes an account made earlier, only while its domain still ends with .axonetis.com and only for the two registered test accounts. The dashboard strip "Domain not verified / Finish setup" is the ORIGINAL awam behaviour for every new business user who types their own company domain; it is not changed.

