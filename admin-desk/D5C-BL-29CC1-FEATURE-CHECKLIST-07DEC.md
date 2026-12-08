# D5c (SIDE: ADMIN DESK (RESOLUTION HUB)) FEATURE CHECKLIST, 7 Dec 2026 17:39 PKT
Phase key BL-29CC1-D5C. Written BEFORE code. UI law: demo first, his pick, his word code kero. Founder code is READ and COPIED, never imported (Desk isolation law). Gate ids BL-29CC1-D5C-n are added WITH the code.
Mandatory rule of his (7 Dec): for the Mailboxes phase the web search and the demo are MANDATORY.

## Reading of the founder code (7 Dec): Settings.tsx (221 lines) sections Profile, Home city, Sending, Company-wide behaviour, Who may interrupt you, Tracking and read receipts, This device (Motion and delight), Account (Appearance); SettingsS2.tsx (232 lines) Every setting change reversible, How far you are from safe defaults, Apply later with automatic rollback; Palette.tsx (30 lines) Ctrl/Cmd+K jump to a page, listbox, arrows, Enter, Esc. Hub today: DeskSettings.tsx 36 lines (Appearance only).

## WEB SEARCH 7 Dec (read from pages)
1. W3C WCAG 2.2 what is new: 3.2.6 Consistent Help (help in the same place on every page), 3.3.7 Redundant Entry, 2.4.11 Focus Not Obscured, 2.5.7 Dragging, 2.5.8 Target Size 24x24 minimum (we keep 44), 3.3.8 Accessible Authentication.
2. SAP command palette usage: opens from the header input; prefix modes: none = search, / = navigation, > = actions; results in titled groups; first view shows recent and context suggestions; keyboard footer hints; do not list everything at once.
3. Search result lists of the W3C APG combobox pattern were found but the pattern page itself was not read: nothing quoted from it.

## LINES
- W1..W15 plain words (his 3 Dec list, exactly as written in CLAUDE.md D5c block).
- U1 profile menu and sign out; U2 search and command palette (founder Palette copied, plus SAP prefix modes); U3 notification bell; U4 help and what is new (WCAG 3.2.6 same place on every page); U5 breadcrumbs; U6 tab title per screen; U7 light and dark, Urdu RTL ready; U8 list columns, sort, date range, paging, saved views, bulk actions; U9 detail pages; U10 retry; U11 latency history; U12 setup wizard; U13 export; U14 case work; U15 alerts reach people; U16 roles view; U17, U18 live wire items already GREEN; U19 h2 note; U20 390/820 looks.
- S-1..S-8 Hub Settings pages copied from the founder list: Profile, Home city, Sending defaults (only if Hub has mail), Who may interrupt you, Tracking, This device motion and delight, Account appearance, Every change reversible, Distance from safe defaults, Apply later with rollback. His question to answer: which of these pages.
- Rule 52 hybrid: every Settings read or write answer is checked by the kernel, Ed25519 AND ML-DSA-65, fail closed Data unavailable.
- Own settings law: every moving part has its own switch apart from Animations. Hand cursor law. 44 px targets, 390/820/1200+.

## CODE LINES WRITTEN 7 Dec (gate ids BL-29CC1-D5C-1..9)
- D5C-1 W1-W3 title and sub-line; D5C-2 W4-W9; D5C-3 W10 group names; D5C-4 W11 vault lock; D5C-5 W12-W13 chip and urgent line; D5C-6 W14 words; D5C-7 W14 zone; D5C-8 W15 coming soon; D5C-9 version line in Settings About.

## PART 2 HEADER CODE LINES WRITTEN 7 Dec (gate ids BL-29CC1-D5C-10..17)
- D5C-10 U6 tab title; D5C-11 U5 breadcrumbs; D5C-12 U2 prefix modes + recent first; D5C-13 palette groups; D5C-14 U3 bell (real numbers only); D5C-15 U2/U3/U4 tools in one place; D5C-16 U1 Settings row + tab title; D5C-17 U7 theme and language per device.
- HONEST LIMITS: light theme changes the shell colours, inner screens with fixed dark colours are to be looked at live; Urdu sets right-to-left only, screen words stay English until translated; Profile and Devices rows stay disabled until their screens exist; notifications show only the signed bridge badge numbers.
- D5C-18 U2 wide search box (founder find copy); D5C-19 U3 bell row says where it opens (gate ids BL-29CC1-D5C-18..19).

## PART 3 HUB SETTINGS PAGES CODE LINES WRITTEN 7 Dec (gate ids BL-29CC1-D5C-20..23)
- D5C-20 every founder Settings page except AI is a page of the Hub list (Personal, Workspace, Appearance, Notifications, Privacy, Time machine, Drift and schedule, About); D5C-21 rows stored per device, a stored value is trusted only if the row knows it, every change is logged with its old value; D5C-22 Time machine one click undo and Drift distance from the safe defaults; D5C-23 the Settings screen: list left, open page right, the six old Appearance rows kept, link to the Security Vault.
- HONEST LIMITS: rows are per device (like the other Hub switches), not yet account-wide on the server; the mail rows (undo send, retention, external flag, tracking pixels) are stored and show Works when the Mailboxes screens are built; Apply later and automatic rollback are not built; Devices and sessions stays Coming soon.

## PART 4 LISTS U8 (STARTED 8 Dec 2026 by his word; checklist written BEFORE code; DEMO FIRST, UI law)
His answers: columns = case number, reason, company, urgency, due time, state (his haan to my proposal); bulk = select and open only, no bulk change (money matters move only by their own doors).
WEB SEARCH (read from the GitLab pagination guidelines page, 8 Dec): offset paging reads and skips every earlier row (page 50,000 of 20 rows read a million rows, about 5.5 s); keyset paging needs an ordering, a unique last tiebreaker column and one index over the ORDER BY columns; limits: no jump to a page number (next, previous, first, last only), several sort columns and nullable columns make the query harder, cursor values show in URLs.
- U8-1 Columns: the six columns above, show or hide each, choice kept per device (own-settings law), at least one column always on.
- U8-2 Sort: click a column head to sort up or down, one sort at a time, ties broken by the case id so the order never shuffles (the unique tiebreaker of the search above).
- U8-3 Date range: from and to on the arrival time, server clock, plain words.
- U8-4 Paging: next, previous, first, last with a page size (25, 50, 100); NO jump to page number (the limit of keyset, told plainly on the screen); the cursor is opaque and never shows a column value in the address.
- U8-5 Saved views: name a combination of filter, search, sort, columns and range, kept per device, delete, rename; a view never stores an answer, only the question.
- U8-6 Select and open: tick rows, Open selected opens them one after another; NO bulk change of any case.
- U8-7 Server: a read door with keyset paging and a tiebreaker (SQL only if the old doors cannot do it, schema-first on AD10, AD55, AD59, AD67), answers closed shape, signed Ed25519 AND ML-DSA-65 and checked in the kernel; TEST- companies never listed.
- U8-8 Screen: React 19 TypeScript, WCAG 2.2 AA grid (aria-sort on heads, 44 px targets, status message when the list changes), Hub colours, hand cursor, static colours under the mouse, one code for 390/820/1200+, phone shows a card per row.
- U8-9 Rule 52 COMBO: RFC 9421 + WIMSE on the door, OWASP logging of every read.
- U8-10 (his haan 8 Dec) Row height: Comfortable or Compact, kept per device (own-settings law, apart from Animations).
- U8-11 (his haan 8 Dec) Reload button: asks the same page again from the server, says Reloaded.
- U8-12 (his haan 8 Dec) Selected-count bar: N selected, Open selected, Clear; nothing changes any case.
- U8-13 (his haan 8 Dec) Full screen: the list opens full screen and leaves it again with Escape; kept as a button with a plain label.
- U8-14 (his haan 8 Dec) Cinematic look on top of the UNCHANGED Hub colours (v2 colours preserved in the demo folder): aurora, glow, edge light, own switch, reduced motion respected.
- U8-15 Home: the list lives INSIDE the Escalations sidebar item (his word: Escalations ke side bad walay mein jaye ga), under the form; the Bridge screen keeps only its own link card. TEST- companies stay out of the list unless that exact company reference is asked.
- U8-16 SQL AD68 desk.fadm_escalation_page: keyset on the case id (unique, indexed, newest first), first/next/previous/last, size 25/50/100, date range, search by case number or company prefix, opaque cursor, one audit line per member per 10 minutes; Rust door POST /desk/v1/escalations/page. HONEST LIMIT told on the screen: sorting by another column orders the cases on this page, not the whole history.
- U8-17 (his word 8 Dec 01:10) Sort across the WHOLE history: SQL AD69 desk.fadm_escalation_page2, keyset on the composite key (sort value, case id), one sort-value function desk.fadm_escalation_sortkey; a click on a column head asks the server again from the first page.
- U8-18 (his word) All companies in one list: the Chairman only (owner role), never with a company, TEST- stays out; button All companies shown to the Chairman only.
- U8-19 (his word) The public case number is STORED: desk.fadm_escalation.public_no = ANEXOM- plus the engine number (generated column, unique index); the engine number is not changed.
- U8-20 Read evidence: every page read is a SHA-256 hash-chained row with a page digest (never the cases); desk.fadm_escalation_read_verify.
- U8-21 RFC 9162 Merkle head and inclusion proof over the read record; append-only heads table; every stored head recomputes (desk.fadm_escalation_read_heads_verify).
- U8-22 Read rate limit 120 pages a minute per member (OWASP API4); the screen says so in plain words.
- U8-23 Counts for the same question (facets): total, late, by urgency, by route; capped at 10000.
- U8-24 One case with its whole timeline (desk.fadm_escalation_detail, Rust door /desk/v1/escalations/detail), shown under Open selected; never the note. Heading gradient (his word).

## PART 5 DETAILS U9 + RETRY U10 (STARTED 8 Dec 2026 by his order; checklist written BEFORE code; DEMO FIRST, UI law)
WEB SEARCH (read from the pages, 8 Dec): (1) GitHub redelivery docs: deliveries are listed with a GUID, you open one and press Redeliver; only the last 3 days can be redelivered; GitHub does NOT redeliver failed deliveries by itself; only owners/admins may redeliver. (2) Oracle case details page: header with list name and Next record, a summary region of only the fields that have values, a details region, Related (links to other cases), Actions, and a read-only History folder that updates by itself. (3) ServiceNow / Dynamics case timeline pages (titles read): one ordered timeline of every event on the case.
DECISION FROM THE ONE-WAY LAW (told plainly): the Hub NEVER calls the founder, so a retry cannot be pressed in the Hub. The retry of a failed crossing lives where the sender lives: the founder sender already retries by itself (E212: backoff, same request id, quarantine after 8). Hub U10 therefore = the Hub shows the failed or refused crossing with its plain reason and plain next step ("the sender tries again by itself; nothing to press here"); the manual Send again button belongs to the founder Bridge page (F4 family, his demo first). HIS ANSWER NEEDED before U10 code.
- U9-1 Own detail page per escalation: /dashboard/escalations/<public number> (address = the stored public number ANEXOM-ESC-..., no cursor, no column value); opens from a row and from Open selected; Back goes to the list with its filters kept (Oracle: list name on the header).
- U9-2 Header: public number, company, reason, urgency chip, state chip, due time countdown (server clock), previous and next case in the list (Oracle Next record), 44 px targets.
- U9-3 Summary region shows only fields that have a value (no empty rows, no "N/A"); the note is never shown.
- U9-4 Timeline: every event of the case in order from the existing detail door (U8-24), read-only, append-only look, kernel-checked answer.
- U9-5 Related: other open cases of the same company (count and numbers), TEST- never.
- U9-6 Crossing detail: for the case, the signed crossing that carried it: arrival time, answer, refusal reason in plain words, request id stored, hashes never shown as raw columns except the short check mark.
- U9-7 Evidence: one line says the read is on the hash-chained read record (U8-20), plain words.
- U9-8 One code for 390/820/1200+, WCAG 2.2 AA, Hub colours + hand cursor, status message when a case loads, unknown number = plain Not found page.
- U9-9 Server: reuse doors escalations/detail and crossings; any new read door only by schema-first on AD53, AD55, AD59, AD67, AD69; closed shape, Ed25519 AND ML-DSA-65.
- U9-10 Rule 52 COMBO: RFC 9421 + WIMSE on the door, OWASP logging of every read.
- U10-1 Failed or refused crossing shown with reason group, time, request id and the plain line that the sender retries by itself (no button in the Hub).
- U10-2 Retry window words: the founder outbox keeps trying up to 8 times with growing waits, then holds the row (quarantine); the Hub shows the last arrival it saw, never a guess.
- U10-3 (founder side, later, his demo first) Send again now button in the founder Bridge page for quarantined rows only, same request id (idempotency), owner touch.
U9 IN CODE (8 Dec 2026, his word REAL CODES LIKHO on demo V3; SQL AD70 on top of AD69, nothing older edited):
- U9-11 Case mark ANEXO-M- (his word): append-only mark history desk.fadm_escalation_mark, stored public_no = ANEXO-M- + engine number, the older mark ANEXOM- still opens a case (desk.fadm_escalation_no_norm).
- U9-12 ONE case door desk.fadm_escalation_case (AD70) + Rust POST /desk/v1/escalations/case: case, events with who did them, first answer time, due, route, crossing, related cases of the company, previous and next, record check; never the note.
- U9-13 As-of view: the case as it stood at any past moment; a moment before the case = not yet; a moment in the future refused.
- U9-14 Also viewing: other members who opened the case in the last two minutes (from the read record), shown as a plain line.
- U9-15 Case page DeskCaseDetail.tsx at /dashboard/escalations?case=ANEXO-M-ESC-...: path Received to Closed, two clocks (first answer, time to close: amber 50 percent, red 90 percent), proof with Check again, tabs Activity (filters), Crossings, Proof, earlier-time control, keys J K Esc 1 2 3 C, Hub colours only.
- U9-16 Opens from the list (Open the case page under Open selected); copy number and copy link.
WORLD-LEVEL EDIT OF AD70 (his 8 Dec 03:15 word):
- U9-17 Case-scoped record proof desk.fadm_escalation_case_proof: every event of the case recomputes from its own link and its link equals the event right before it in the whole chain; domain-separated, length-prefixed SHA-256 digest shown as a short mark.
- U9-18 Server facts first_answer_met and past_due (server clock decides met, missed and late, never the browser).
- U9-19 The case door carries its own statement_timeout 5 s and lock_timeout 2 s; as-of index (case_id, at, id).
- U9-20 The change of the mark writes ONE hash-chained ledger line case.mark (closed kind list), only when it really changes.
- U9-21 FIX from his live editor run: the AD10 event hash covers the time as text, which changes with the reader's time zone (proven: true under UTC, false under Asia/Karachi). The case proof, the case door and the audit are pinned to UTC by their own function setting; the selftest proves the same answer from Karachi and Los Angeles; facts about the real table are named CHECK lines, never a silent selftest stop.
- U9-22 FIX from his second live run: an earlier editor run had changed the column without its ledger line; AD70 now records that real change once in the hash-chained ledger, marked recorded_late, never twice.
- U9-23 (his 8 Dec 03:45 word: ANEXO-M-ESC- sirf, phir auto generate number; 03:53: no new SQL, existing AD70 edited): the public number is ANEXO-M-ESC- plus the case's own database number, 6 digits, grows, never cut, no date (stored generated column).
- U9-24 the numbering scheme history is append-only, SHA-256 hash-chained, forced RLS (mark_plus_engine then mark_plus_sequence); the change is one case.mark ledger line.
- U9-25 every older number somebody copied (ANEXO-M-ESC-YYMMDD-NNNNN, ANEXOM-ESC-..., ESC-...) still opens its case through the one place.
- U9-26 FUTURE-PROOF: the AD10 engine number no longer cuts an id of 100000 or more (lpad 5 collided); existing engine numbers unchanged.
- U9-27 the Rust doors take the new number shape (6 to 19 digits).
- U9-28 the list, the selected-case panel and the case page show only the stored number from the signed answer; web search reading of 8 Dec: one large help desk numbers tickets sequentially in its database engine and a failed attempt leaves a gap; another platform keeps one prefix with padding per table.
RULE 52 COMBO: S=yes M=N/A L=yes.
- SR-1 Settings > Appearance row Card animation speed (Slow, Medium, Fast, Max, None), moulded from the founder Animations row; it governs only the Dashboard cards sliding in, every other moving part keeps its own switch (own-settings law). Web search: none new, the founder row and the law are in the repo. Gate id BL-29CC1-D5C-85.
- SR-2 Settings > Appearance row Slim sidebar (icons only, names stay for screen readers and tooltips), moulded from the founder sidebar_slim row. Gate id BL-29CC1-D5C-86.
- SR-3 the CSS of SR-1 and SR-2 in the shared Settings style block. Gate id BL-29CC1-D5C-87. LEFT OUT WITH REASON (told to him): ambient looks (the Hub has its own fixed aurora), celebration and transitions (no such moments in the Hub), only-VIPs (covered by Only urgent alerts interrupt), require passkey (Hub signs in by passkey alone), profile photo (needs file storage, a screen of its own), Apply later with rollback (own part, needs a server record), Devices and sessions (Coming soon).
- SB-1 Hub sidebar: the 2 px edge light on the right of the rail changes colour along its way (platinum at the top, sky blue, violet in the centre, deep blue at the bottom, and back), its glow follows (his demo column 2, FINAL). Web search: none new, the colour technique is registered CSS colour properties. Gate id BL-29CC1-D5C-88.
- SB-2 Hub sidebar: the founder look (calm blue-grey icons, active row gradient with glow, group labels) and the cinematic hover (navy-to-blue wash, one soft shimmer sweep, glowing icon), also on keyboard focus. Gate id BL-29CC1-D5C-89.
- SB-3 its own switch Settings > Appearance > Sidebar light, default on; reduced motion and Reduce motion keep it still. Gate id BL-29CC1-D5C-90.
- ST-1 (part 3d, PLAN, demo first, gate ids are added WITH the code) Settings new design: a search box on top that finds a setting by its title or its text, across every page.
- ST-2 a Changed mark on every row that differs from its safe default, and the same mark as a dot on the page name in the list.
- ST-3 a one-click Reset on every changed row and a Reset this page link; the existing Time machine undo stays.
- ST-4 a summary on top of each page (how many settings, how many changed); Drift page shows the same count.
- ST-5 the remaining founder rows, each on his word: Ambient looks and Profile photo (file storage), Apply later with automatic return (a server record); Devices and sessions stays Coming soon. Demo: demo/HUB-SETTINGS-UI-DEMO-V2-08DEC.html.
- ST-1..ST-4 are NOW IN CODE (his 8 Dec word: demo V3 approved, toggle size stays 46 x 26): search (ST-1), Changed mark and page dot (ST-2), Reset of a row and of a page (ST-3), page summary ring and the cinematic look (ST-4). Gate ids BL-29CC1-D5C-91..94.
- AMB-1 Settings > Appearance > Ambient looks (Aurora, Calm, None), moulded from the founder Ambient row; Calm lowers the Hub glow, None removes it. Gate id BL-29CC1-D5C-95. The founder Ambient favourites are NOT brought (three fixed looks are enough here).
- SL-1 own switch Settings page light (the light on the settings box, the ring and the page list edge), apart from every other animation setting. Gate id BL-29CC1-D5C-96.
- ST-6 PART 3e APPLY LATER (his word: MUST, moulded for the Hub): a change is scheduled for a time and takes effect on trial; unless he confirms in a set time it returns by itself (the commit confirmed pattern, Junos: default 600 s, confirm cancels the rollback, repeat to extend, a killed session restores). Needs a server record (new SQL, schema-first). Demo first.
- ST-7 PART 3f PROFILE PHOTO (his word: definitely, for employees tomorrow, as on a large social site, add it by web search): OWASP File Upload rules: allowlist of types, content type AND file signature check, random server name, size limit, stored away from the page folder (Storage Box), image decoded and re-encoded without metadata, antivirus scan (ClamAV is allowed), only a signed-in member; crop and round shown in the account button. Needs SQL and Rust. Demo first.
- ST-8 PART 3g DEVICES AND SESSIONS (his word: take the founder code and mould it for the Hub, Rule 52 advance): OWASP session rules: the member sees every active session with address, browser, sign-in time and idle time, can end any of them from here, idle and absolute timeouts are decided on the server, an alert on a second sign-in. Founder code read first, copy never import. Demo first.

## U10 REAL CODE (his 8 Dec 2026 15:45 order: V3 APPROVED, every line of the demo becomes code, nothing left out; checklist written BEFORE code; gate ids BL-29CC1-D5C-97.. are added WITH the code)
Source of the design: demo/HUB-U10-REFUSED-CROSSINGS-DEMO-V3-08DEC.html (exactly this file, his 15:51 word). WEB SEARCH of the 27 pages: rec400. Hub never calls Executive Command: no retry door.
- U10-4 Every arrival at the bridge door (accepted AND refused) is one line in a new append-only, hash-chained record (AD71 fadm_bridge_arrival): time, purpose, key id, outcome, closed reason word, request number, company, both signature flags (true, false, or not checked), answer time in ms, case number. Flood guard 200 lines a minute. Gate id BL-29CC1-D5C-97.
- U10-5 The Rust door writes that line for every arrival it parsed, fail-open (a failed note never blocks an answer), with the answer time it measured and which signature half failed. Gate id BL-29CC1-D5C-98.
- U10-6 Six tiles from the real record: arrived, accepted share with 'N of M', refused with rate and the 5% limit, still waiting at sender with the oldest age, answer time typical p50 plus p95 and p99, time since the last arrival with the 24 h quiet alarm. Gate id BL-29CC1-D5C-99.
- U10-7 Chart data: accepted and refused per bucket for 1 h, 24 h, 7 days, 30 days and picked dates, with the refusal rate per bucket and the 5% limit line. Gate id BL-29CC1-D5C-100.
- U10-8 Four alert rules computed from the record: refusal rate above 5% over 10 minutes (firing, with its start), a message waiting at the sender over 30 minutes, nothing arrives for 24 hours, a key refused even once (seen, with last time). Gate id BL-29CC1-D5C-101.
- U10-9 Problems grouped by cause: one problem per request number (or per key for glance), reason, company, times seen, first and last seen, an 8-hour histogram, state Still trying / Held by sender (8 refused arrivals, the sender stops) / Seen by team / Got through. Gate id BL-29CC1-D5C-102.
- U10-10 Mark seen: an append-only record (fadm_bridge_problem_seen), one line per staff member and problem, any active staff, a ledger line bridge.problem_seen; the alert stays until the problem is fixed. Gate id BL-29CC1-D5C-103.
- U10-11 The story closes itself: when a refused request later gets through, the problem becomes Got through and links to the case number it opened. Gate id BL-29CC1-D5C-104.
- U10-12 See any past moment: the read door takes an as-of time (up to 90 days back) and shows the screen as it stood then, from the same record. Gate id BL-29CC1-D5C-105.
- U10-13 TEST- traffic is left out of every count and list by default; an own switch 'Include test traffic' (default off) shows it, marked test. Gate id BL-29CC1-D5C-106.
- U10-14 Export proof pack: the record lines of a range or of one problem with prev hash and row hash, the chain head, and the plain rule to recompute them; the answer is kernel-verified before it can be saved. Gate id BL-29CC1-D5C-107.
- U10-15 Check record: recomputes the whole arrival chain and answers true or false with rows and head; the row shows its record line number. Gate id BL-29CC1-D5C-108.
- U10-16 Rust doors in a new file: POST /desk/v1/bridge/refused (read), /refused/seen (mark), /refused/proof (export), /refused/check; HTTP/3 only, closed small bodies, closed answer shapes, any active staff, never a call to Executive Command, no send-again door. Gate id BL-29CC1-D5C-109.
- U10-17 Routes mounted in the Desk router. Gate id BL-29CC1-D5C-110.
- U10-18 Pure module with every word and rule of the screen: refusal words in plain language, state words, time shown Local / UTC / Relative, tile and alert words, filters, search, keys, CSV and JSON export text, trace picture. Gate id BL-29CC1-D5C-111.
- U10-19 The screen inside the Bridge page as the tab Refused crossings: header with Live and Pause chip, time switch Local / UTC / Relative, Export menu (List as CSV, List as JSON, Proof pack, Trace picture). Gate id BL-29CC1-D5C-112.
- U10-20 Six tiles, chart with range buttons and the 5% line, alerts box, in Hub colours (no green), 44 px targets, one code for 390 / 820 / 1200+. Gate id BL-29CC1-D5C-113.
- U10-21 Tabs Problems / Every arrival / Saved views; search by request number, reason or company; filters All / Open / Seen by team / Closed by itself; Save this view (per device). Gate id BL-29CC1-D5C-114.
- U10-22 Open row: The whole journey (Executive Command, On the way, Hub, Case), What the Hub saw timeline, Details, both signature chips (classic, quantum-safe), What happens next, buttons Copy request number, link to the fixing place, Check record, Mark seen, Copy link. Gate id BL-29CC1-D5C-115.
- U10-23 Four only-Anexomail boxes: both signatures on every line, proof not a log kept for good, the story closes itself, see any past moment (with a time picker). Gate id BL-29CC1-D5C-116.
- U10-24 Keys J K Enter A C P and the deep link per row; Live and Pause with its own switch for the pulse motion (own-settings law), reduced motion keeps it still. Gate id BL-29CC1-D5C-117.
- U10-25 Never a Send again or bulk retry button and never a guessed next-try time; the Hub only answers. Gate id BL-29CC1-D5C-118.
- U10-26 Tests: SQL selftest and AD71 check file; Rust door tests; bun tests for the pure module and the render. Gate id BL-29CC1-D5C-119.

- U10-27 The four Rust doors of the Refused crossings screen live in server/src/bridge_refused.rs (screen, seen, proof, check): closed bodies, closed answer shapes, 12 s timeout, no call to Executive Command, HTTP/3 only, answers signed by both algorithms. Gate id BL-29CC1-D5C-109 (and 110 for the routes in main.rs).

- U10-28 SQL AD72 (sql/AD72.sql, check sql/checks/AD72-check.sql): the refusal-rate alert reaches the alert bell. An AFTER INSERT trigger on the arrival record raises ONE open system alert (kind bridge.refusal_rate, deduped) when the 10-minute refusal rate is above 5%; counts and window only, never a request number, company or key; test traffic never; any error inside never loses an arrival. Gate id BL-29CC1-D5C-120.
- U10-29 The alert line reads exactly: Active since T. Shown in Urgent alerts. (the Hub word for the alert card, true because of AD72: the AD03 feed carries the alert to the Urgent alerts card). Gate id BL-29CC1-D5C-121.
- U10-30 V3 header and chart in code: Live status pill with a separate Pause/Resume button, chart title Crossings and refusal rate, legend Accepted / Refused / Refusal rate / Alert limit 5%, chart and Alerts side by side, N active chip. Gate id BL-29CC1-D5C-122.
- U10-31 V3 rows in code: reason + detail row with spark, seen N times, last time, state chip; first row open by default; the whole journey as a line with dots; Details list (Request number, Company, Reason, Detail, Arrivals seen, Record line proven); search on one row with the V3 placeholder and the four pills; tab counts; messages as a toast. Gate id BL-29CC1-D5C-123.
- U10-32 Advanced control "Include test traffic": a real switch (role switch) with the note "TEST- companies, left out unless this is on"; off by default; the counts and the chart follow it. Gate id BL-29CC1-D5C-124.
- U10-33 Advanced control "See this screen as it was at": quick moments (15 minutes ago, 1 hour ago, Same time yesterday), a date-time picker limited to the last 90 days with a plain message when outside, Back to now, and a sentence saying what is shown. Gate id BL-29CC1-D5C-125.
- U10-34 Exact times kept: every journey box and timeline line carries the signed time and the arrived time to the second (and the delay) as a hover hint; nothing is invented, the times come from the signed answer. Gate id BL-29CC1-D5C-126.

## PART 6 (SIDE: ADMIN DESK (RESOLUTION HUB)) U11 Reliability + U13 Export: checklist written BEFORE code (8 Dec 2026 17:3x PKT, his "AUR NEXT SHURU KERO")
WEB SEARCH (read from the pages, written here at once): (1) a published delivery-observability guide: latency average, p95 and p99 per destination; success rate and failure rate; average attempts per event (healthy is close to 1.0); queue depth and age of the oldest waiting item; a 24 hour live series and weeks-to-months trends; alert examples (waiting above a limit for 5 minutes, a normal sender silent for 30 minutes); error groups (destination 5xx, validation 4xx, timeouts, connection); history of every attempt with status and latency; replay filters by time, status, connection; the page does not recommend exporting raw history, only metrics. (2) RFC 9162 section 2.1: Merkle tree hash, inclusion proof (2.1.3), consistency proof (2.1.4), signed tree head: a bundle that carries leaf, path, tree size, root and the head signature can be checked offline. DECISION: counts and timings only, never payloads or customer data; the evidence pack is the signed head plus inclusion path, checked by the kernel offline.
- U11-1 Reliability tab inside Refused crossings: success rate and refusal rate for 24 hours, 30 days, 90 days, from the real arrival table, test traffic off by default. Gate id BL-29CC1-D5C-127.
- U11-2 Latency p50, p95, p99 (signed to arrived age) per window, small cells under 3 shown as "Too few to show". Gate id BL-29CC1-D5C-128.
- U11-3 Attempts per request (average, healthy near 1.0) and oldest waiting age. Gate id BL-29CC1-D5C-129.
- U11-4 Refusal reasons grouped in plain words with counts and share, same words as the screen. Gate id BL-29CC1-D5C-130.
- U11-5 Daily history chart for the window with the 5 percent alert limit line; zero is data, never "Not measured yet". Gate id BL-29CC1-D5C-131.
- U11-6 SQL AD73 read door fadm_bridge_reliability(window, test) signed answer, counts only, selftest, CHECK. Gate id BL-29CC1-D5C-132.
- U13-1 Export CSV of the shown list (columns of the screen, no payload). Gate id BL-29CC1-D5C-133.
- U13-2 Export JSON of the same rows with the filter used and the time of export. Gate id BL-29CC1-D5C-134.
- U13-3 Evidence pack per problem: signed head, tree size, root, leaf, inclusion path (RFC 9162 2.1.3), both signatures; kernel checks it offline and says Proven or Not proven. Gate id BL-29CC1-D5C-135.
- U13-4 Every export writes one ledger line (counts only, who, when). Gate id BL-29CC1-D5C-136.
- U11-7 RULE 52 ADVANCE: the reliability answer comes over HTTP/3 only, signed Ed25519 AND ML-DSA-65 (composite id-MLDSA65-Ed25519-SHA512, both must verify), RFC 9421 with WIMSE nonce echo; the kernel checks it in the browser, else "Data unavailable". Gate id BL-29CC1-D5C-137.
- U11-8 RULE 52 ADVANCE: percentiles computed in SQL with percentile_cont over the real arrival rows, small-cell suppression k=3 (statistical disclosure control), the past-moment picker of U10 reused as the bitemporal as-of. Gate id BL-29CC1-D5C-138.
- U13-5 RULE 52 ADVANCE: every export file carries a signed manifest (SHA-256 of the file, RFC 9530 Content-Digest) signed Ed25519 AND ML-DSA-65, so a copy that was changed is seen at once. Gate id BL-29CC1-D5C-139.
- U13-6 RULE 52 ADVANCE: the evidence pack also carries an RFC 9162 consistency proof between the head signed earlier and the newest head (the record only grew), checked offline by the kernel; OWASP logging: the export ledger line says who, what, when, counts only. Gate id BL-29CC1-D5C-140.

## PART 3e APPLY LATER + PART 3f PROFILE PHOTO (SIDE: ADMIN DESK (RESOLUTION HUB)) checklist written BEFORE code (8 Dec 2026 18:1x PKT, his order: these FIRST, before part 6; Devices and sessions LAST, at the end of the Hub)
WEB SEARCH (written here at once): (1) commit-confirmed (OpenConfig gNMI page): the change names a client id, a rollback duration (default 10 minutes), expiry = reverted, Confirm and Cancel need the same id, extending REPLACES the remaining timer, only ONE commit active at a time; Junos and IOS XR the same idea. (2) File upload security guide (title list read; page body only partly readable): magic-byte validation, safe storage, malware scan, filename sanitising, no path traversal; client-side re-encode removes EXIF and location before upload. DECISIONS: Apply later = the founder SettingsS2 form moulded for the Hub, but the change is a SERVER record (Hub settings today live in the browser only, so they first get a per-person server copy); Profile photo = founder Profile.tsx shrink idea moulded for employees, any normal photo up to 10 MB goes in, the browser shrinks it, the server keeps only the small safe copy.
- AL-1 Hub settings get a per-person server copy (browser keeps a local cache), so a scheduled change can land with the browser closed. Gate id BL-29CC1-D5C-141.
- AL-2 Form: setting (Hub rows only), new value, Apply at (not in the past, at most 90 days ahead), Safety (no rollback, 5 minutes, 1 hour, 24 hours), reason of at least 8 characters kept in the record. Gate id BL-29CC1-D5C-142.
- AL-3 Commit-confirmed behaviour: Keep it, Cancel, Extend (replaces the remaining timer); expiry reverts by itself on the SERVER clock; one open rollback window per person. Gate id BL-29CC1-D5C-143.
- AL-4 Client request id on every action (same id twice = same result); a change never overwrites a value changed in the meantime (compare against the value seen at scheduling). Gate id BL-29CC1-D5C-144.
- AL-5 SQL (AD73): append-only hash-chained state log, forced RLS, doors, worker applies due changes, selftest, CHECK, sim-twice receipt. Gate id BL-29CC1-D5C-145.
- AL-6 List of scheduled changes with plain state chips and the count; ledger line on every step (counts only). Gate id BL-29CC1-D5C-146.
- AL-7 RULE 52 ADVANCE: doors over HTTP/3 only, RFC 9421 signed both ways Ed25519 AND ML-DSA-65, WIMSE nonce echo, kernel check, else "Data unavailable". Files: admin-desk/server/src/hub_settings.rs (the five doors + the 15 second worker), founder-web/src/desk/desk_settings_sync.ts, desk_later_pure.ts, DeskLater.tsx. Gate id BL-29CC1-D5C-147.
- PP-1 Upload any normal photo (jpg, png, webp) up to 10 MB; too big or not a picture gets a plain message. Gate id BL-29CC1-D5C-148.
- PP-2 Square crop with drag and zoom, round preview exactly as the account button. Gate id BL-29CC1-D5C-149.
- PP-3 The browser kernel re-encodes: EXIF and location removed, sRGB, two sizes (512 and 96 px); the original never leaves the browser. Gate id BL-29CC1-D5C-150.
- PP-4 Server checks magic bytes, size after shrink, dimensions, ClamAV scan, random file name (never the person's name). Gate id BL-29CC1-D5C-151.
- PP-5 Stored in the Desk's own storage (Desk isolation law), SHA-256 in the SQL record; served same-origin with nosniff and a strict CSP. Gate id BL-29CC1-D5C-152.
- PP-6 SQL (AD74): append-only photo versions with the current pointer, remove photo, each person writes only their own, forced RLS, selftest, CHECK, receipt. Gate id BL-29CC1-D5C-153.
- PP-7 Shown on the account button, the header, next to the person's actions in the case timeline and on the Team page; initials when no photo. Gate id BL-29CC1-D5C-154.
- PP-8 RULE 52 ADVANCE: upload door HTTP/3 only, RFC 9530 Content-Digest checked, signed hybrid Ed25519 AND ML-DSA-65, kernel check; ledger line counts only. Gate id BL-29CC1-D5C-155.
- PP-9 UI law: a demo of both screens first, his pick, then code; 390 / 820 / 1200+, 44 px targets. Gate id BL-29CC1-D5C-156.
- PP-DESIGN (8 Dec 2026, written with the code): pictures live as bytes in the Hub own table desk.fadm_photo (big 512 px up to 256 KiB, small 96 px up to 32 KiB, WebP or JPEG), base64 inside the signed doors, RFC 9530 Content-Digest covered by signed::guard, dimensions parsed by hand in photo.rs, ClamAV clamd fail closed, id 154 and 156 are added WITH the screen.
- HM-1 (his 8 Dec 2026 19:24 + 19:28 order) HOME PAGE ONLY: the sidebar edge line continues along the top edge of the Dashboard, from the sidebar edge to the right edge (full width on a phone), never over the logo, never on Settings or any other page, not on cards. Gate id BL-29CC1-D5C-157.
- HM-2 The top edge line has the same colours and timing as the sidebar line, the same switch (Sidebar light) turns it off, and it stands still under reduced motion. Gate id BL-29CC1-D5C-158.
- ST-1 (his 19:12 order) Settings: the strip "settings on this page, changed, Reset this page" and the chip "of 21 settings differ from the safe default" are REMOVED; every other Settings row, the lights and the per-row Reset stay. Tested by desk_settings_v3.test.ts (no gate id: the gate looks for presence).

