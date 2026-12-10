# P3 AND P4 CLOSING LINES (his 11 Dec 2026 02:21 PKT word: "YEH EK EK LINE REPO MAIN LIKHO, PHIR JAB P3 AND P4 100% GREEN HAIN, VERIFY HO JAYE GA CHORME SE, PHIR P5 SHURU HOGA")
P5 starts only when every line below is GREEN (WIRED: YES / REAL: YES, his paste plus my live Chrome). Honest state written, nothing claimed early.

## P3 AW-WALL-SCREENS
P3-1 Customer counts read only real_customer_accounts: code installed (E222 views, readers in b5_glue.rs, revenue.ts, release.ts). GREEN by his paste of 10 Dec; a look at the Founder revenue pipeline page with real data waits for real customers (zeros expected today).
P3-2 Money numbers read only real_revenue_accounts: code installed, same state as P3-1.
P3-3 Plan counts read only real_plan_counts222: code installed, same state.
P3-4 Read-only look at who can write the money tables: docs/cursor-work/server/money-write-look.sh (his one command, prints grants, policies, counts).
P3-5 SQL E223 money write lockdown (four walls: privilege revoke, RESTRICTIVE deny policies, row wall with a hash-chained append-only evidence ledger, DDL guard event trigger; repair function dry run by default). GREEN (WIRED: YES / REAL: YES) by his paste of 11 Dec 02:4x PKT: E223 ran through sql-run.sh, ledger written, CHECK_E65 all OK.
P3-6 CHECK_E223 on his server: 13 of 13 OK, including "wall 4: the DDL guard exists and is armed". GREEN by his paste. Live look (my own new Chrome tab, read only, closed after): the Max dashboard still works after the revoke, h1 Workspace dashboard, no "Data unavailable", dashboard.summary, dashboard.calendar, dashboard.analytics, dashboard.activity, calendar.events, mail.domains.list, mail.addresses.list, team.members.list, account.integrity.me, auth.passkey.status all 200, /rpc/answer-keys 200. Only chat.unread is 403 (the separate chat plan gate, known, not E223). GREEN.
P3-7 GREEN: P3-1 to P3-6 are all green (P3-1 to P3-3 with zeros expected until real customers exist; P3-4 his look paste of 11 Dec; P3-5 and P3-6 his install paste plus my live look). Left open on purpose, never claimed: the one revenue_jobs row (class look only, nothing moved without his word), FORCE RLS and a DROP TABLE guard (not applied, they could lock out the service connections).

## P4 AW-R52-A kernel verifies every answer
P4-1 Dashboard answers signed Ed25519 AND ML-DSA-65 and checked by the kernel: GREEN (installed, PROOF answers true, key id 2fea2f25ccc4c27c, my live Chrome of 10 Dec).
P4-2 Slim kernel 0.28.0 served (268,227 bytes, 107,061 on the wire): GREEN (my live Chrome of 11 Dec).
P4-3 SHA-256 of the body inside the signed text: GREEN (in code since 10 Dec).
P4-4 HMAC-SHA256 on the answer (his 11 Dec 02:09 word "HMAC KO HISA BANAO"): WRITTEN + TESTED 11 Dec 03:0x PKT, NOT INSTALLED, NOT GREEN. Design read in the repo: the request tag of E90 already uses a per-session key (kernel.ticket, session key = HMAC of the ticket body by the database master key, 15 minutes); the answer MAC will be HMAC-SHA256 of the same signed text with that session key, so the answer is bound to THIS browser session; check order Ed25519 AND ML-DSA-65 AND HMAC; a missing or wrong MAC on a request that carried a ticket = Data unavailable (fail closed, never Bun). Now in code: server/rust/ansign_core.rs + ansign_glue.rs (x-ax-mac), src/lib/answer-verify.ts (kernel hmacVerify), src/lib/kernel/boot.ts (answerSession); wtrpc is installed together with ansign (installer guard). GREEN only after his install paste and my live Chrome look.
P4-5 The other verified doors: only dashboard.* is verified today; each further door group is added one at a time (list kept equal on server and browser by a test), never claimed before it is installed and seen.
P4-6 Pinned awam key inside the kernel (today the keys come over TLS on first use): OPEN, proposed after P4-4.
P4-7 GREEN only when P4-4 is installed and seen live; P4-5 and P4-6 are listed as OPEN under P4 and do not block P5 unless he says so.


UPDATE 11 Dec 2026 02:5x PKT (his 02:30 word: the first E223 was casual, write it at steel level): E223 is rewritten as FOUR WALLS: (1) privilege revoke, (2) RESTRICTIVE deny policies, (3) row wall with a hash-chained append-only evidence ledger and a chain head for the signer, (4) a DDL guard event trigger; plus a repair function (dry run by default), a revenue_jobs class look and a selftest with a live client probe. CHECK_E223 has thirteen rows. P3-5 and P3-6 stay NOT GREEN until his SQL paste shows E223 and CHECK_E223 on his server and my live Chrome look. P4-4 HMAC is still the next code after E223.
