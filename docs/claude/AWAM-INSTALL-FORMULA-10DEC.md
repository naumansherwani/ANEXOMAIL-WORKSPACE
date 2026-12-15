> 10 Dec 2026 03:5x PKT THE PROVEN WAY IS SAVED IN docs/claude/AWAM-TEST-ACCOUNT-WAY-10DEC.md (his word: TAREEKA KO SAVE KERO). Read it before any awam test account work.
> 10 Dec 2026 03:2x PKT (his word, 03:23: the password comes from the WEB install, twice, like the Hub; SQL stays intact): the awam install is EXACTLY TWO lines, SQL then WEB, for every package. The SQL line (sql-run.sh) has NO account step. The test accounts (business.max.test, business.premium.test) are made at the END of the WEB line (pull.sh runs max-account.sh from origin/main): it asks the password twice from a silent prompt, only when an account is missing or its password was not yet given, never stores it. Never give a separate third line for them again.

# AWAM INSTALL FORMULA (his 10 Dec 2026 01:58 PKT, STANDING, SAME FOR EVERY PACKAGE: Max, Premium, Business Pro, Business, Pro, Basic)

His order: keep only TWO main installs (SQL and WEB), plus ONE restart. Verified in the scripts' own headers on 10 Dec.
Awam never uses the Desk lines (desk-install.sh, desk-sql-install.sh). Those belong to the Hub only.

## FINAL (his 10 Dec 2026 02:04 PKT: GATES KO BATAO KE YEH FINAL HAI, PACKAGES KE HISAB SE SAB AWAM PE SAME USE HOGA)
These two lines are the FINAL awam install for EVERY package (Max, Premium, Business Pro, Business, Pro, Basic). Gate ids BL-AWAM-MX-43..46 read this file and pull.sh for them.
1 SQL:
git -C /opt/anexomail-web fetch -q origin main && bash <(git -C /opt/anexomail-web show origin/main:docs/cursor-work/server/sql-run.sh) 2>&1 | tail -25
2 WEB:
git -C /opt/anexomail-web fetch -q origin main && bash <(git -C /opt/anexomail-web show origin/main:docs/cursor-work/server/pull.sh) 2>&1 | tail -30
ONE WEB LINE CARRIES EVERYTHING (his 10 Dec 2026 20:46 PKT word, in anger, it SUPERSEDES his 02:11 word below): pull.sh now also installs the Rust engine INSIDE the same line, but ONLY when server/rust on origin/main differs from the tree last installed here (marker /var/lib/anexomail/rust-installed.tree holds a git tree id, no secret). It runs rust-engine-install.sh from origin/main (its own unit tests, backup, build, ONE restart, health check, rollback); a failed Rust step prints a plain line, the installer rolls back by itself and the web exit code is not changed; SKIP_RUST=1 skips it. So the reply gives him SQL only when a new E-file exists, and ONE WEB line. NO separate Rust line, ever. The first run after this change installs Rust once (a few minutes of cargo build); runs with no Rust change stay at about 50 seconds.
(Older text, superseded:) The WEB line had NOTHING to do with the Rust engine (his 10 Dec 02:11 word). It ends with the advance technology proof (PROOF kernel = the served Rust WASM kernel against the repo pin, PROOF source = web files against origin/main, TECH line). The Rust line and the standalone restart appear only when a step changed a server/rust file.

## SIMPLE RULE (his 10 Dec 02:01 word: EK WEB PULL, EK SQL, JAISE PEHLE FOUNDER AUR HUB KA RULE THA, SIMPLE RAKHO)
Every reply gives him exactly TWO lines, in this order, and says plainly "no Rust needed" or names the Rust line only when a server/rust file changed:
  1 SQL  = sql-run.sh (AUTO; says "no new SQL" and does nothing when there is none)
  2 WEB  = pull.sh (builds, restarts itself)
Rust (rust-engine-install.sh) and the standalone restart line stay out of the reply unless a Rust file really changed.
A test account (E28 seed, needs a password) is the one exception: it has its own script and is given only after his word. For Max: max-account.sh runs in ONE transaction and rolls back with the real error line, so it is safe without a separate look.

1. SQL (awam database, E-series only). Run ONLY when the step added a new E-number SQL file.
   git -C /opt/anexomail-web fetch -q origin main && bash <(git -C /opt/anexomail-web show origin/main:docs/cursor-work/server/sql-run.sh) 2>&1 | tail -25
   Runs new E37+ files in number order from the sha ledger (/var/lib/anexomail/sql-applied.tsv), then their CHECK_E files. A file already applied never runs again. E28 and E36 (test-account seeds) are NOT in AUTO: they need a password and have their own script (for Max: max-account.sh).

2. WEB (awam website). Run for EVERY screen or TypeScript change.
   git -C /opt/anexomail-web fetch -q origin main && bash <(git -C /opt/anexomail-web show origin/main:docs/cursor-work/server/pull.sh) 2>&1 | tail -15
   Syncs docs, applies DEPLOY-MANIFEST.txt files with a sha guard, builds, ALWAYS runs pm2 restart anexomail-web and pm2 save, then the health check. Web only: it never touches Rust (anexomail-rust) or the Brain.

3. RUST (awam advance technology, same formula as the Hub). Run ONLY when a server/rust/* file changed.
   git -C /opt/anexomail-web fetch -q origin main && bash <(git -C /opt/anexomail-web show origin/main:docs/cursor-work/server/rust-engine-install.sh) 2>&1 | tail -15
   One backup, one build, ONE restart of anexomail-rust, one /rpc/health check, rollback to the old binary if health is not 200. So the restart is INSIDE this command.

4. THE ONE RESTART LINE (only when Rust must restart WITHOUT a new build, for example after an env change; never after command 3, which already restarts):
   pm2 restart anexomail-rust --update-env && pm2 save && sleep 3 && curl -s -o /dev/null -w "rust /rpc/health %{http_code}\n" --max-time 5 http://127.0.0.1:3200/rpc/health

ORDER when several apply: 1 SQL, then 3 RUST, then 2 WEB (SQL first so the tables exist; Rust before web so the screen finds its door).
Every reply says plainly which of the three are needed and which are NOT needed (Rule 75B, ONE line each, no quotes, no heredoc).
Read-only look scripts (for example max-account-look.sh) run first and he pastes the output before any seed.

## SHORT ENDING (his 16 Dec 2026 04:00 word: tail -80 is too long to copy)
pull.sh now writes the whole output to /root/i9/pull-last.log and ends with a SHORT SUMMARY of about 15 lines (build, health, sync, proofs, the test accounts, every !! and FAIL line). The WEB line he copies from now:
git -C /opt/anexomail-web fetch -q origin main && bash <(git -C /opt/anexomail-web show origin/main:docs/cursor-work/server/pull.sh) 2>&1 | tail -20
(The older tail -30 line above stays valid, it only shows more.)
