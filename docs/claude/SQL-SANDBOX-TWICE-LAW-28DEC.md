# SQL SANDBOX TWICE LAW (his 28 Dec 2026 12:11 word, STANDING)

His words: "82 LINES PE SQL FAILED HAI KABHI SUNA HAI TUMHAY YEH QANOON FOLLOW NAHI KIYA HAI GATES KO DO YEH QANOON KAM SE KAM TUM 2BAR SQL RUN KERO GAY SANDBOX MAIN SAMJHAY."

Why: E289 passed in the sandbox through psql but stopped in his Supabase SQL editor at its selftest. The editor runs the whole file as one long
transaction, so now() is the time the transaction started; a ten second brake compared clock_timestamp() with a line stamped now() and never saw it.
On his server the same file stopped at the rights block, and the server runner cut the real cause off (it showed only the last 12 lines).

The law:
1. Every new or changed awam E-file (E289 and later) runs in Claude's sandbox before any commit, on every template database:
   the server way TWICE (the second run proves it is idempotent), the Supabase editor way ONCE (one transaction that started 11 seconds earlier),
   and its CHECK file with every row OK.
2. Only `docs/cursor-work/server/sql-sandbox-twice.sh` writes the receipt (`docs/claude/state/E-SQL-SANDBOX-RECEIPT.txt`) with the SHA-256 of the file.
   A later edit makes the receipt stale. The gate (rules-gate.py SQL SANDBOX TWICE, in GATE FOREVER) refuses the commit without it.
3. A time brake inside SQL stamps its line with clock_timestamp() whenever it compares with clock_timestamp().
4. The server runner prints the real cause at the very end ("ASAL GHALTI"), one line each: the ERROR, DETAIL, HINT and the function that refused.
5. A rights step names its statement and the refusal in one line ("E289 step refused: ... because ..."), and tries a catalog race, a deadlock
   or a lock wait again; any other refusal is raised at once.
6. Templates must be as close to his live database as the sandbox can make them: the founder chain (e288base) and the awam chain with all its
   guards plus the Lovable admin tables (e287lov). Claude says plainly which shape was not tested.

7. (31 Dec 2026 09:22, E293 on his server: "canceling statement due to statement timeout") The sandbox copy is filled with live-sized data before every run
   (docs/cursor-work/server/sql-sandbox-load.sql). A guard that runs on every change of structure asks walls and rights only and never works out data that grows.
