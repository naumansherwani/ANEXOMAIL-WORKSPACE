# PLAIN SQL FILE LAW (his 30 Dec 2026 09:05 PKT word, STANDING)

His words: "22HOURS KE BAAD JA KE YEH SQL RUN HOGAYE HAIN YEH LIFE MAIN PEHLI BAAR HUWA AUR AINDA NAHI HO YEH SIRF AUR SIRF ECEPTIONAL CASES MAIN HOGA AGAR STUCK HO JAYE PHAS JAYE KOI RAASTA NAHI YEH MERA FASILA GATES KO DO OTHERWISE IN SE PEHLI WALI SQLS JAISE SUPABSE EDITOR MAIN RUN HOTI THI WASIYE HI HOGI WASIYE SERVER PE SQL INSTALL COMMAND AYE GI WOH NAHI CHANGE HOGA."

The law:
1. Every E-file from E293 on is a plain SQL file, as the files before E290 were: he copies it into the Supabase editor and presses Run once, or runs his server line. No numbered steps, no scheduler, no "run again".
2. The steps and the scheduler of E290, E291 and E292 are an exception. They may be used again only for a file that is stuck with no other road, and only when the file carries a line "-- EXCEPTION-HIS-WORD:" with his own words.
3. The server SQL install command never changes: git -C /opt/anexomail-web fetch -q origin main && bash <(git -C /opt/anexomail-web show origin/main:docs/cursor-work/server/sql-run.sh)
4. A new file is small enough for the editor, which waits one minute: Claude measures it on the copy shaped like his database, and work that needs longer is cut into two files with their own numbers before he ever sees it.
5. A file that is already complete is not run a second time: E290 to E292 look at their own record first, and the server line writes it into its ledger without running it.
   Why: on 30 Dec 2026 between 09:19 and 09:22 E290 ran again on the live database, and each part held the lock of the package table, so the CRM pages answered "could not be read".

## THE LIVE SITE NEVER STOPS FOR A SQL FILE (his 30 Dec 2026 09:34 PKT word)
His words: "YEH MASLA JAB HUM LIVE WEBSITE FIX KARAY GAY MASLA AYE GA TOH YEH NAHI ANA CHAIYE HAIN USER KO HER CHEEZE MAGIC LAGAY IS KA HAAL WEB SEARCH SE TALASH KERO."
Cause on 30 Dec: a part of up to 45 seconds kept the lock of the package table until its end, and every reader of that table waited behind it.
Read: postgres.ai "Zero-downtime Postgres schema migrations need this: lock_timeout and retries"; xata.io "Schema changes and the Postgres lock queue".
From E293 on:
6. A file asks for a lock for at most 2 seconds (set local lock_timeout) and tries again after a short pause; it never waits in the queue in front of the readers.
7. Slow work (checks, selftest, filling of data) is done where it holds no lock of a table the site reads.
8. The engine asks again by itself when one reading fails, and the page keeps what it showed before; this is planned code, not done yet.
