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
