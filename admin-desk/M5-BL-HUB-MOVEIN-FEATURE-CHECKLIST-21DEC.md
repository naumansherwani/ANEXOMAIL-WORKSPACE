# M5 BL-HUB-MOVEIN FEATURE CHECKLIST (21 Dec 2026): THE HUB MANAGED MOVE-IN CARD (sidebar item Managed Move-In, phase R4-11 / B7)

SIDE: RESOLUTION HUB lane, for the AWAM Move-In line (rows 10 and 11, order 2 line 33, step M5). Hub code, Hub install; never mixed with awam or founder code.
HIS WORDS (21 Dec 2026 09:34): "TUM DEMO DEKHO AGAR SAHI LAGA HAI TOH YEH SIDE BAR MAIN MOVE IN WALAY MAIN YEH AYE GA ... YEH DEMO CODES KO GATES KO DO SHURU KERO. AUR HUB KA BLUEPRINT MAIN YEH PHASE THA BHI MANAGED MOVE IN USE KO ACTIVATE KERO". 09:45: "WORLD'S ADVANCE CODES LIKHO ... SQL DUNIYA KA ADVANCE LIKHO HUB KI RULE 52 TECHNOLOGY KO SAMNE RAKHO DEMO CODES READ KERO INCLUDE KERO."
DEMO (approved by this word): docs/claude/anexomail-command-center/admin-desk/demo/HUB-M5-MANAGED-MOVEIN-CARD-DEMO-21DEC.html
DECISION READ: docs/claude/MOVE-IN-SYSTEM-PLAN-24NOV.md (staff see the queue and deadlines; a Move-In requester is not bound to a tenant by this card; no money on Desk screens).

RULE 52 OF THE HUB USED HERE: the Desk asks the Control Plane with a signed request (Ed25519, own audience desk-movein, 60 s expiry, one-time request id) over HTTP/3 (TLS 1.3 AES-256-GCM, X25519MLKEM768); the Control Plane answers a signed envelope (kind movein); the Desk verifies key, request id, freshness, kind, SHAPE and SUMS; the browser gets the reply through the sealed Desk router and the Rust WASM kernel verifies it (deskCall) before a number is shown; the Desk database writes one hash-chained ledger line per opening (throttled) and an hourly SHA-256 chained series. Fail closed everywhere: Data unavailable, never a made-up number.

## Lines (each is found in CODE by the gate, ids BL-HUB-MOVEIN-n)

AWAM DATABASE, AD82 (counts only, read only)
M5-1 cp.movein(): ONE SECURITY DEFINER door, fixed search_path, 5 s statement and 1 s lock timeout, EXECUTE only for cp_lookup.
M5-2 Six counts of the demo: open moves, stuck on our side 24 h (newest line of the append-only E253 chain), waiting for the customer (clock paused), due this month, slots left this month, waiting list.
M5-3 The 11 steps (and step 0) with a count each, split by who is waited on (ours, theirs), from the E251 step map.
M5-4 Move slots for the next 6 months (cp.movein_window; total from movein_capacity or its own column default, never a number written in the function).
M5-5 Needs a look: open problems, domain records failing after the switch, copy check not passed, step change without its signed receipt (E253 rule), paid move with no move opened (E251 rule); parity with both drift functions proven in the selftest.
M5-6 Never shown: no company, address, domain, reference, deal id or amount in the answer (asserted in the selftest and the CHECK).
M5-7 awam-sql.sh installs AD82 with its CHECK; a failed install leaves the card on Data unavailable, the rest continues.
M5-8 tests/sim-awam.sh builds the Move-In objects in the live shapes (tests/sim-awam-movein.sql) so the receipt comes from a real run, twice.

CONTROL PLANE (Rust, HTTP/3)
M5-9 Own audience desk-movein, no input field; a census or deliverability request is refused here and the reverse.
M5-10 POST /control/v1/movein in the ONE list of doors; handler: rate, verify, ONE read-only function, 60 s cache, signed answer kind movein; 503 when the database is down.

DESK DATABASE, AD83 (commit 2)
M5-11 fadm_movein_begin: the customer.lookup right and ONE ledger line per ten minutes per person.
M5-12 fadm_movein_record: validates the verified counts again, writes this hour once into an append-only SHA-256 chained series, returns the 24-hour line of open moves and a trend word.

DESK SERVER (commit 2)
M5-13 movein.rs: signed request, verified answer, shape and sums checked (closed key lists, steps 0..10 add up to the open moves, theirs adds up to the waiting count, slots left = total minus booked), fail closed.
M5-14 POST /desk/v1/movein/board on the sealed router.

SCREEN (commit 2)
M5-15 desk_movein_pure.ts: fail-closed parser with the same shape and sums; the step titles of docs/claude/MOVE-IN-11-STEPS-21DEC.md.
M5-16 DeskMoveIn.tsx: six counts, the 11 steps with who is waited on, six months of slots, needs a look, Data unavailable state, the never-shown note; no red, Hub colours.
M5-17 Look inside one move: the card sends staff to the existing Customer data access screen (case number, the customer's passkey yes, time limit, End access now, every look a ledger line); no new door.
M5-18 The sidebar item Managed Move-In is live and opens the card; the Dashboard card says what it shows.

WEB SEARCH features (pages read 21 Dec 2026, Customer Lockbox 16 Dec; own words, nothing quoted)
M5-19 Google Workspace Migrate monitor page: status groups with a count each -> the six counts and the count per step.
M5-20 Zendesk SLA: the timer pauses while the customer is waited on -> waiting_customer is counted apart and is never "stuck on our side".
M5-21 Microsoft Customer Lockbox: looking inside needs the customer's own yes -> M5-17, the existing consent door.
M5-22 Microsoft FastTrack data migration (plan, schedule, migrate, monitor, report) -> the slots of six months and the needs-a-look list.
M5-23 Sidebar only (his 21 Dec 2026 19:51 word): the Managed Move-In card and its counts are NOT a dashboard tile; SIDEBAR_ONLY in desk_cards.ts and the DeskCardGrid filter keep it off the dashboard; the sidebar page stays wired.
M5-24 Only PAID moves are counted (his 21 Dec 2026 20:06 word: a 1 from an unpaid row is mock): cp.movein counts a deal only when paid_in_full or its deposit leg is paid; an unpaid enquiry (LEAD) changes no count, no slot and no waiting-list number; selftest and CHECK row prove it.
Files named by this checklist: sql/AD82.sql, sql/AD83.sql, tests/sim-awam-movein.sql (harness), control-plane census.rs core.rs db.rs answer.rs h3srv.rs, server/src/movein.rs.

## Honest limits
- The card is counts only; the staff work queue (owner, checklist, evidence per move) is a later Hub step and needs the Rust migrator (phase P).
- "Look inside" uses the existing consent door; a move of a company that has no account yet cannot be looked into (MOVE-IN-SYSTEM-PLAN note 3).
- GREEN only after his Hub SQL line, his Hub WEB line and a live look.
