# AW-BROWSER-WALL, no browser talks to the database (SIDE: AWAM, every package; order row 3c.3d-5)

His words, 1 Jan 2027 08:16 PKT: "AGAR ITNE LOOPHOLES HAI SQL JOD BHI RAHAY HO TOH PEHLE LOOPHOLES KO ROOT SE NAIKALO AUR DETAIL MAIN AUDIT KERO REVIW CODES KERO SQL KERO PEHLE SARAY KE SARAY".

What the audit asked of the whole database (copy with E299): functions with the rights of the owner a browser may run; functions without a pinned path; tables without row security; tables a browser may write or read; rules that say yes to everybody; walls asleep; views; SQL built by gluing; functions that take a person as an input and never ask who is calling. Only the first and the last had a finding; both are this file.

Technology: PostgreSQL rights, default privileges, event triggers; forced row security; SHA-256 AND SHA-512 chain. Our site speaks WebTransport primary, HTTP/3 fallback with our own engine (Rust + Tokio + Axum) and never with the database.

Web search, 1 search and 1 page read: Supabase, Securing your API (https://supabase.com/docs/guides/api/securing-your-api): new functions are given to the browser roles by themselves; row security does not apply to functions. Applied in BW-2 and BW-3.

SQL: docs/cursor-work/sql/E300_browser_wall.sql, CHECK_E300.sql (9 rows and 2 info rows). Attack: docs/cursor-work/server/browser-attack, 27 run, 0 fail. 35 older files answer the same with and without the wall.

Said honestly: how many doors were open on HIS database is known only from his own output; the number in the sandbox (321, with the six new functions of this file among them) is from a copy. Whether a stranger ever used one is not known from the code.

| Line | What | File | In the code | State |
|---|---|---|---|---|
| BW-1 | One question for the database: what may a browser touch | docs/cursor-work/sql/E300_browser_wall.sql | `create or replace function public.browser_open300(` | in code |
| BW-2 | Every function, table and number is taken from both browser roles, many in one command | docs/cursor-work/sql/E300_browser_wall.sql | `revoke all on %s %s from public, anon, authenticated` | in code |
| BW-3 | New things are not given to a browser by themselves | docs/cursor-work/sql/E300_browser_wall.sql | `alter default privileges in schema public revoke all on functions from anon, authenticated` | in code |
| BW-4 | What is made or given later is closed in the same moment | docs/cursor-work/sql/E300_browser_wall.sql | `create event trigger zz_browser_ddl300` | in code |
| BW-5 | The engine, the Hub and the founder roles keep every right they had | docs/cursor-work/sql/E300_browser_wall.sql | `grant execute on function %s to %I` | in code |
| BW-6 | What was closed stands in a chain of both hashes | docs/cursor-work/sql/E300_browser_wall.sql | `encode(sha512(convert_to(e.prev512` | in code |
| BW-7 | A guard put to sleep or a door opened is named | docs/cursor-work/sql/E300_browser_wall.sql | `create or replace function public.browser_drift300()` | in code |
| BW-8 | His own output tells how many doors were open on his database | docs/cursor-work/sql/CHECK_E300.sql | `found open on this database at the first install` | in code |
| BW-9 | Every door our code calls is asked: none is lost | docs/cursor-work/server/browser-attack/hack.py | `the engine keeps every door it had` | in code |
| BW-10 | A signed-in attacker tries the heaviest doors | docs/cursor-work/server/browser-attack/hack.py | `a paid plan for nothing` | in code |

## His words of 1 Jan 2027 10:15 to 10:44, each line noted by his order
- "AUDIT TUMNE KIYA HAI 40MINS USE MAIN SE KYA MILA HAI? JO HISA GREEN HAI ... GATES KO BATAO JO NAHI SIRF USE KA MASLA SOLVE KER KE WAPIS AAO"
- "PRIVACY PAGE PE ANEXOMAIL KA LIKHO PROFFESSIONAL INFORMATION THORI SE KOI ZEDIA NAHI"; company registration is not named again until he shares it himself
- "YEH KYA BAQWAS HAI MAX KE 150 ENDPOINTS BAQI"
- "YEH READ ONLY COMMAND DO PHIR USE PHER KE EK HI SQL MAIN USE KO GUARD LAGA DAI GAY? EK EK LINE READ KERO GATES EK EK LINE NOTE KERO MERA CHAIRMAN KA HUKAM HAI"
- "e 299 server aur supabase pe sucess hai. aur e 300 ka error yeh hai ... the five heaviest doors belong to the engine alone"

| Line | What | File | In the code | State |
|---|---|---|---|---|
| BW-11 | A read only look: which doors a browser may open today, and whether the database remembers a call | docs/cursor-work/server/browser-look.sh | `begin transaction read only` | in code |
| BW-12 | The server line waits for a lock and ends only a run that a closed screen left behind | docs/cursor-work/server/sql-run.sh | `somebody else holds a table` | in code |
| BW-13 | The five heaviest doors are closed by name, and a refusal names the door and its rights | docs/cursor-work/sql/E300_browser_wall.sql | `in every form of the name, whatever an older file left on them` | in code |
| BW-14 | His 10:22 word: a short professional word about ANEXOMAIL on the privacy page, no company details | src/lib/policies/policy-text.json | `"About ANEXOMAIL"` | in code |
| BW-15 | The Business Max line of the package table is counted from the list, never typed | docs/cursor-work/server/package-table.py | `It is counted now.` | in code |
