# R1-BL-AWAMSQLRUN: AW-SQL-ONE-RUN, one press of Run in the Supabase SQL editor (SQL E290, E291, E292)

SIDE: AWAM. Order rows 3c.1 and 3c.3. Road WebTransport primary, HTTP/3 fallback; engine Rust + Tokio + Axum (not changed here).
His words: 30 Dec 2026 07:35 "JAB TAK MERE SUPBASE SQL EDITOR MAIN E290 NAHI CHALAY GI ..."; 07:43 "TUNE SQL NAHI FIX KIYA EDITOR KE LIYE"; 07:58 "WEB SEARCH SE BHI DUNIYA KI ADVANCE ADD KERO ... E290 NA QABOOL HOGI BINA WEBSEARCH KE"; 08:03 "WEB SEARCH AUR SQL DETAILS GATES KO CHECK LIST DAINA QANOON HAI NO FRAUD"; 08:08 "E291 ALL STEPS COMPLETE AYA HAI SUPABASE EDITOR MAIN GATES KO BATAO".

HIS DATABASE, SEEN: 30 Dec 2026 about 08:08 PKT, his photo of the Supabase SQL editor: "E291 COMPLETE: all 173 steps are installed" (installed with the part-by-part file, Run pressed several times). CHECK_E291 on his database is not seen. The one-press way below is tested in the sandbox only.

WEB SEARCH 30 Dec 2026: 3 searches, 2 pages read.
- https://supabase.com/kb/troubleshooting/pg_cron-stalls-other-scheduled-jobs-during-long-running-multi-statement-tasks-649df1 : NOTICE lines of a scheduled multi statement command can stall the scheduler. APPLIED: line R1-8.
- https://supabase.com/docs/guides/database/postgres/row-level-security : RLS on every exposed table, default grants revoked, named roles in policies, definer functions with a fixed search_path, views security_invoker, index the columns. CHECKED on the installed E290, E291, E292 (sandbox): 214 functions, 173 security definer and 0 without a fixed search_path, 0 runnable by a client role; 65 tables, 0 without forced RLS, 0 touchable by a client role; 107 policies, 0 without a named role; 0 views without security_invoker; 11 foreign keys without a leading index, NOT APPLIED here (speed only), they go into E293.
- The one minute wait of the dashboard editor was read on 30 Dec 2026 04:5x (Supabase docs, Timeouts).

OWN MEASUREMENT: a scheduled command of 218,000 bytes never arrived over the scheduler's connection (the run stayed "running" for ever); a short command that reads the text from the closed table finishes.

| Line | What | Where in code | Gate id |
|---|---|---|---|
| R1-1 | One press: the editor run hands the whole file to the database scheduler and answers at once | docs/cursor-work/server/sql-one-statement.py | BL-AWAMSQLRUN-R1-1 |
| R1-2 | The scheduler gets a short command; the text waits in a closed jobs table | docs/cursor-work/server/sql-one-statement.py | BL-AWAMSQLRUN-R1-2 |
| R1-3 | Files run one after the other: E290, E291, E292, in any order of pasting | docs/cursor-work/server/sql-one-statement.py | BL-AWAMSQLRUN-R1-3 |
| R1-4 | A half run file goes on from its step | docs/cursor-work/server/sql-one-statement.py | BL-AWAMSQLRUN-R1-4 |
| R1-5 | A real error stops the job and keeps the reason | docs/cursor-work/server/sql-one-statement.py | BL-AWAMSQLRUN-R1-5 |
| R1-6 | A lock or deadlock is tried again | docs/cursor-work/server/sql-one-statement.py | BL-AWAMSQLRUN-R1-6 |
| R1-7 | Scheduled runs keep their work every 45 seconds, so the live site is not held | docs/cursor-work/sql/E290_package_truth.sql | BL-AWAMSQLRUN-R1-7 |
| R1-8 | No NOTICE lines in a scheduled run | docs/cursor-work/sql/E291_crm_sales_engine.sql | BL-AWAMSQLRUN-R1-8 |
| R1-9 | The job removes itself when done | docs/cursor-work/sql/E292_company_tools.sql | BL-AWAMSQLRUN-R1-9 |
| R1-10 | The kept text is removed when done | docs/cursor-work/sql/E290_package_truth.sql | BL-AWAMSQLRUN-R1-10 |
| R1-11 | A database without the scheduler still runs part by part | docs/cursor-work/sql/E291_crm_sales_engine.sql | BL-AWAMSQLRUN-R1-11 |
| R1-12 | The jobs table is closed to every client role | docs/cursor-work/sql/E292_company_tools.sql | BL-AWAMSQLRUN-R1-12 |
| R1-13 | The answer names the line that shows progress | docs/cursor-work/sql/E291_crm_sales_engine.sql | BL-AWAMSQLRUN-R1-13 |
| R1-14 | A press while another run is still working waits for its turn in place of an error | docs/cursor-work/sql/E290_package_truth.sql | BL-AWAMSQLRUN-R1-14 |

A second press while an earlier run is still working (his 08:18 error, session 7231) does not end in an error any more: it is queued and waits for its turn.
FOUND BY THE TWICE TEST and fixed the same hour: a database without the scheduler refused the server road, because one condition named the scheduler table.

RULE 52 technology of this phase: pg_cron inside PostgreSQL as the runner of the install (entry SIXTY-EIGHTH); silent scheduled runs by the Supabase KB; the row level security list of Supabase checked on the installed tables. Road and engine unchanged.

Numbered features (each is the line of the same number above):
R1-1 One press: the editor run hands the whole file to the database scheduler and answers at once
R1-2 The scheduler gets a short command; the text waits in a closed jobs table
R1-3 Files run one after the other: E290, E291, E292, in any order of pasting
R1-4 A half run file goes on from its step
R1-5 A real error stops the job and keeps the reason
R1-6 A lock or deadlock is tried again
R1-7 Scheduled runs keep their work every 45 seconds, so the live site is not held
R1-8 No NOTICE lines in a scheduled run
R1-9 The job removes itself when done
R1-10 The kept text is removed when done
R1-11 A database without the scheduler still runs part by part
R1-12 The jobs table is closed to every client role
R1-13 The answer names the line that shows progress
R1-14 A press while another run is still working waits for its turn in place of an error
