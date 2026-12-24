> ## >>> ONLY THE WORLD'S ADVANCED SQL IS APPROVED (his 13 Dec 2026 18:26 PKT, IN CAPITALS, STANDING, EVERY SQL OF THE REPO): HE WILL NOT RUN ANY SQL, AND WILL NOT RUN ITS COMMAND, THAT IS NOT AT THE WORLD'S ADVANCED LEVEL. A NEW E-FILE THAT IS NOT AT THE LEVEL OF THE SQL SUPER ADVANCE LAW (E-SERIES-READ, SCHEMA-FIRST, ADVANCE-RESEARCH, CHECK FILE, 6 OF 12 ADVANCE MARKERS, SELFTEST WITH REFUSALS, RUN TWICE, REVERSE TEST) IS REFUSED BY THE GATE (E-SERIES ADVANCE DEPTH) AND NEVER COMMITTED. docs/claude/SQL-SUPER-ADVANCE-LAW-12DEC.md <<<

# SQL SUPER ADVANCE LAW (Chairman Nauman Sherwani, 12 Dec 2026 00:42 PKT, STANDING, EVERY SQL of the whole repo: founder, awam, Admin Desk, shared)
His words (capitals): "SQL E227 EDIT KER KE DUNIYA KA ADVANCE SQL LIKHO. AB SE YEH RULE KO LIKHO: SARAY REPO MAIN SQL HAMESHA DUNIYA KA SUPER ADVANCE LIKHA JAYE GA. YEH PICHAY JO SQL LIKHE HAIN E-SERIES KE SAB READ KERO SQL, PHIR UN KO SAMNE RAKH KE SQL LIKHA JAYE GA."

This law sits on top of docs/claude/SQL-WORLD-CLASS-LAW-23NOV.md and docs/claude/SQL-SCHEMA-FIRST-LAW-20NOV.md (both stay exactly as they are). It adds: the OLD E-SERIES IS READ FIRST AND KEPT IN FRONT, and the depth of the newest files (E222 to E227) is the floor, not the ceiling.

## 1. The rule, in order (every new SQL file, no exception)
1. Read the older SQL that owns the tables and functions you touch (SCHEMA-FIRST) AND read the best older E files for every technique you will use (the toolbox below). Put what you took in the header line `-- E-SERIES-READ: E226 (what was taken), E225 (...), E223 (...)` (at least 3 older numbers whose files exist; continuation lines start with `--   `).
2. Web research first (Rule 52), the ADVANCE-RESEARCH line, the CHECK file, the checklist line and its gate id in docs/claude/TECH-LAW-GATE.json (existing laws).
3. Write the SQL on top of what exists: the same ledger door, the same helpers, never a parallel copy, never a rename. Additive and IDEMPOTENT; an applied E-file is never edited after it ran on his server (a new E-number extends it).
4. Prove it BEFORE it reaches him: a scratch PostgreSQL 16 that carries the real older SQL, the file run TWICE, the selftest passed twice, the CHECK file true on every row, and one REVERSE TEST (put the old bug back with the guard off and show that the CHECK or the census goes false, then show that the file repairs it).
5. No fake signal: a measured value comes from real rows, a test must be able to fail.

## 2. What the E-series survey found (12 Dec 2026, 214 E files, 4.9 MB read by pattern; the named files read in full)
Used in how many of the 214 files: pinned search_path 202, idempotent DO block 180, REVOKE FROM PUBLIC 175, rolled-back selftest 137, CHECK constraint 135, advisory lock 96, hash chain 42, forced RLS 36, Merkle (RFC 9162) 23, ledger line 19, dry-run default 5, ENABLE ALWAYS triggers 5, DDL guard (event trigger) 4, SHA-512 double chain 3, RESTRICTIVE policy 1, session_replication_role proof 2.
Meaning: the TOP tier (ENABLE ALWAYS, DDL guard, SHA-512, RESTRICTIVE, replication-role proof) is rare, and it lives in E222 to E227. That tier is the floor for every new file.

## 3. The toolbox (technique, the file to READ first, when it is needed)
| Technique | Read first | Use when |
|---|---|---|
| Forced RLS, no client right, service role only | E167, E223, E224, E225 | every new table |
| Append-only SHA-256 hash chain | E167 (fmail_ledger), E210 (fbridge_crossing) | history that must not change |
| Double chain SHA-256 AND SHA-512 on the governance ledger | E225 (org_system_ledger225, org_ledger_append225) | any change to plans, numbers, keys, walls |
| Merkle heads, RFC 9162 consistency proofs | E210, E211, E218, E224 | a log a customer or auditor must check |
| Witness and cosignature (zero vendor) | E216, E225 | a head must exist in a second place |
| ENABLE ALWAYS triggers plus the session_replication_role proof | E222, E223, E225, E227 | a wall that even replica mode must not bypass |
| RESTRICTIVE policies as a wall | E223 | a later permissive policy must not open a write |
| DDL guard (event triggers, also ALTER TABLE) | E223, E226, E227 | a later statement must not undo the walls |
| Dry-run default repair and quarantine | E222, E223 | anything that could move or change customer data |
| Atomic door (lock, kill switch, role check, change, audit line, one transaction) | E224 | every write the screens ask for |
| Plan list as DATA, not inside a function | E226 | a list that grows with the product |
| Pure decision function plus PARITY proof against the old behaviour | E227 | replacing a live function: no existing customer may change |
| Drift census (a read-only query that must return zero rows, demanded by CHECK) | E227, E222 | a bug class that a screen would otherwise find first |
| Selftest that rolls back with a custom SQLSTATE and asserts at least 15 facts | E226, E227 (P0E27) | every file |
| Closed lists, state machines, CHECK constraints | E167 (outbox), E218 | every status or kind column |
| Advisory-lock idempotent writers | E224 doors | bind, claim, register, grant |

## 4. The gate (rules-gate.py, check "E-SERIES ADVANCE DEPTH", listed in GATE FOREVER so it can never be deleted)
Every NEW docs/cursor-work/sql/E<n>_*.sql from E228 needs: (1) the `-- E-SERIES-READ:` line naming at least 3 older E numbers whose files exist; (2) at least 6 of 12 advance markers in its CODE (comment lines do not count): CHECK constraint, pinned search_path, REVOKE FROM PUBLIC, hash-chain ledger line, SHA-512, DDL guard, ENABLE ALWAYS or RESTRICTIVE, lock or idempotent writer, forced RLS, parity or property proof, dry run or rollback probe, drift census or invariant; (3) at least 10 asserted selftest facts and a REFUSAL test; (4) no fake signal; (5) a CHECK file with at least 8 rows. Probed on 12 Dec 2026: a thin E-file (3 markers, 1 fact, no refusal) was refused with three reasons; the real E227 renamed passed.

## 5. Where it is written (so a compaction never loses it)
Top of CLAUDE.md (boxed line), this file, pointer lines at the top of SQL-WORLD-CLASS-LAW-23NOV.md and SQL-SCHEMA-FIRST-LAW-20NOV.md, docs/cursor-work/sql/index.md, RESUME-POINT.md, WORKING-NOW.md, the awam blueprints.

## LIVE-TEXT EDIT RULES (his 24 Dec 2026 03:09 word: "REPATIVE NAHI HO PHIR SE YEH MASLA"; learnt from E269, which failed twice on his live database; gate check LIVE-TEXT EDIT, in GATE FOREVER)
When an E-file changes a function of ANOTHER E-file on its live text (pg_get_functiondef, then execute):
1. Windows line ends: bodies saved from the Supabase editor end each line with CR + LF. Every pattern on the body accepts a CR (`[ \t\r]*\n`) and keeps it.
2. The owning file's DDL guard: E234, E242, E260, E262, E264, E266 and later files refuse a changed body unless their install switch is on. Open exactly the owners' switches with `set_config(..., 'on', true)` for that block only, set them back at its end.
3. Rights after the last function: the platform's default privileges give every NEW function to anon and authenticated. The `revoke all on function ... from public, anon, authenticated` pass runs AFTER the last public function of the file (guard functions included).
4. Per-door result row with its reason, and a CHECK info row that prints the reason, so a live failure explains itself in one paste.
5. Test on a scratch copy that carries the live shape: default privileges for anon/authenticated, a guarded door, a door saved with Windows line ends.
6. Catalog race (24 Dec 2026 20:29, E275 stopped on his server with "tuple concurrently updated" on a REVOKE): another session can touch the same catalog row at that moment. Every GRANT, REVOKE and RLS ALTER of a new E-file goes through a session-local retry helper (pg_temp.eNNN_ddl: run, on that one error wait 0.2 to 0.5 s and run again, up to 30 tries, any other error raised at once), and sql-run.sh runs the same file once or twice more on that error (files are idempotent by law). Gate check LIVE-TEXT EDIT refuses a new E-file from E276 that grants or revokes without the helper.
7. Server key exchange (24 Dec 2026 21:16, Gemini's advice on E275 accepted by Claude): public.transport_security_ok275 is a CLIENT check (it also accepts a browser that negotiated classic X25519). A new E-file from E277 that uses it for a road, a footer or any server rule must ALSO say kx_first = 'X25519MLKEM768' (the column law of the E275 table constraint transport_roads275_security), or read the column alone; the helper is never the source of truth for the server. E276 already does this. Gate check TRANSPORT ROAD LAW refuses a new E-file that calls the helper without the column law.
