# AW-IRON-DOORS (order row 3c.3d-7, SIDE: AWAM, every package)

## His words, 1 Jan 2027 11:20
"MUJHE HER CHEEZE LOHA CHAYE HAIN EK BHI LOOPHOLE NAHI MILE IS KO LOHA BANAA DO EK SQL LIKHO JIS SE SARAY DARWAZAY LOHA BANA JAYE YEH DUNIYA KI SAB SE ADVANCE LIKHO WEBSEARCH SE BHI HELP LO. GATES YEH EK EK LINE ADD KERO"

- 1 Jan 2027 13:04: "YEH PEHRE KA PEHLA CHAKKAR BAKI KO THEEK KER KE GREEN KERO SAMJHAY YEH PEHLE KERO ABHI EK ABHI GATES YEH NOTE KERO"; "HAAN MAINAY KIYA HAI GATES KO BATAO" (pg_graphql switched off by himself).

| Line | What | File | In the code | State |
|---|---|---|---|---|
| ID-1 | A browser does not even enter the schema; whoever else has a way in gets it by name | docs/cursor-work/sql/E302_iron_doors.sql | `revoke all on schema public from public, anon, authenticated` | in code |
| ID-2 | No login but the owner makes temporary tables, so a door of the owner is never shown a false table | docs/cursor-work/sql/E302_iron_doors.sql | `revoke temporary, create on database` | in code |
| ID-3 | The engine empties no table and hangs no rule on one | docs/cursor-work/sql/E302_iron_doors.sql | `revoke truncate, trigger, references on table ` | in code |
| ID-4 | The key of the engine rewrites no chained record | docs/cursor-work/sql/E302_iron_doors.sql | `revoke update, delete on table ` | in code |
| ID-5 | What PostgreSQL gives by itself to new things is taken back | docs/cursor-work/sql/E302_iron_doors.sql | `alter default privileges revoke execute on functions from public` | in code |
| ID-6 | The helper schemas of the platform are shut for a browser, or named | docs/cursor-work/sql/E302_iron_doors.sql | `'graphql_public', 'pgsodium'` | in code |
| ID-7 | A SHA-512 print of every door that runs with the rights of the owner | docs/cursor-work/sql/E302_iron_doors.sql | `create or replace function public.iron_now302()` | in code |
| ID-8 | A door that was changed, added or taken away without an SQL file is told | docs/cursor-work/sql/E302_iron_doors.sql | `a door changed and no SQL file wrote its line: ` | in code |
| ID-9 | A new login, or one with more power, is told | docs/cursor-work/sql/E302_iron_doors.sql | `a login that did not stand at the last seal` | in code |
| ID-10 | The engine asks the watch every six hours; a finding goes as a signed mail to security@anexomail.com | server/rust/techwatch_core.rs | `format!("iron:{}", short_key(w))` | in code |
| ID-11 | After every start of the engine the first look comes at once; then the doors are asked every hour. A soft door is asked a second time 90 seconds later, so a running SQL file is no alarm | server/rust/techwatch_glue.rs | `if fresh \|\| now_s() - last >= ROUND` | in code |
| ID-12 | Who takes the watch itself away does not get silence: three passes without an answer are mailed as critical | server/rust/techwatch_core.rs | `the watch of the doors gave no answer three times in a row` | in code |
| ID-13 | A read only look at the watch: last pass, doors sealed, doors soft, mails waiting | docs/cursor-work/server/doors-watch-look.sh | `darwazon ka chakkar aakhri dafa` | in code |

## Web search (1 Jan 2027, 2 searches, 3 pages read)
- https://supabase.com/docs/guides/api/securing-your-api : default rights, schemas that are not exposed, rights one by one. Applied in ID-1, ID-5, ID-6.
- https://supabase.com/blog/supabase-security-2025-retro : graph interface off, event triggers, keys. Applied in ID-6.
- https://dev.to/michelfaure/3-supabase-security-incidents-one-shared-root-cause-security-definer-inherits-execute-to-public-coa : rights given at CREATE, a standing look that must answer 0 rows. Applied in ID-5, ID-8.

## Honest limits
- Who holds the password of the database owner can change everything, the watch too; the mail of the engine is the only sign then.
- The engine still holds about 1,700 doors of the database and uses about 700 by name. Closing the others needs a counted look at real use first; it is not done here.
- The watch is asked every hour, not every second (until 1 Jan 2027 13:00 every six hours, and a restart did not ask at once: his 13:04 word found it).
