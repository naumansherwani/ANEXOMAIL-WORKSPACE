# BL-29CC1-D5 (SIDE: ADMIN DESK) FEATURE CHECKLIST: the Bridge screen = the Executive Command link (his 2 Dec 2026 19:24 + 19:33 orders)
Names (his order, no "owner" in any UI text): the human role = ADMINISTRATOR; the sending side = EXECUTIVE COMMAND; employee button = "Escalate to Executive Command" (that sending button belongs to the founder side, F4). International level (Zendesk / Salesforce): KPI cards, filter chips, search, side panel, tabs. FUTURE-PROOF: tabs, filters, KPIs, lease lengths and every word sit in ONE config in desk_bridge_screen_pure.ts.
Web search (written at once, 2 Dec 19:08): PagerDuty operations console (actionable rows, side panel, filters), delivery-log and integration-health dashboards (refusal groups by reason), role-aware panels (each role sees only its job), SLA clocks (due from intake, breached = open and past due).
Gate ids BL-29CC1-D5-1..22 point at REAL code. Lines not built yet are NOT in this list; they are on the open list at the bottom (nothing is claimed that is not in code).

D5-1  The Bridge sidebar item is LIVE and opens /dashboard/bridge (module status live, card id bridge).
D5-2  ONE read door in SQL AD57 (fadm_bridge_screen): window open + seconds left, last crossing, four KPI numbers, the escalation cases that came over the link, the last 30 crossings, refusals of 24 h by reason word.
D5-3  ROLE AWARE: an Agent reads; the Administrator also gets the Security tab. The role word is internal; the screen shows Administrator or Agent only.
D5-4  Four KPI cards: median first answer, open escalations, at risk, breached; zero is data.
D5-5  Escalation list: case number, topic, company, priority, status, "Answer due in 6 min" / "Answer overdue by 14 min" (a target, not a promise).
D5-6  Filter chips with counts (All, Urgent, At risk, Breached), search box, and a side panel with the case detail (Escape closes it).
D5-7  Refusal groups of the last 24 hours in plain words (window closed, repeated request, asked too often, ...).
D5-8  Administrator window controls: 15 min / 1 h / 8 h / 24 h, Open window with a fresh passkey touch and the key fingerprint, Close window, Emergency stop, through the D4 doors, inside the open Security Vault.
D5-9  Keys and trust: key age with the 80 day warning and 90 day critical words.
D5-10 Needs attention panel: breached and at-risk cases first, then the window state in words for the role.
D5-11 Everything clickable and keyboard reachable: rows are buttons, chips are toggle buttons, tabs are a tablist.
D5-12 RULE 52: every answer goes through the Desk kernel (deskCall), HTTP/3 only; a bad answer shows "Data unavailable" and keeps nothing; polling every 15 s (no WebSocket).
D5-13 Closed answer shape: Rust refuses any top-level field the screen does not know; no key, touch, signature or founder word leaves the door.
D5-14 No screen text says "owner" (tested over the pure module).
D5-15 390 / 820 / 1200+ from the SAME code: fluid grids, 44 px targets, no sideways scroll.
D5-16 Pure module + unit tests (parse, clocks, filters, KPIs, roles, bodies of the lease doors).
D5-17 New read door only because none existed; SCHEMA-FIRST on AD10, AD53, AD55, AD56 (header of AD57).
D5-18 RULE 52 COMBO: S=yes (RFC 9421 + WIMSE on every Desk call), M=N/A, L=yes (OWASP: the lease doors write their audit lines, the screen never writes). Closed contract line in tech-contracts/CURRENT.md.
D5-19 FUTURE-PROOF config: tabs, filters, KPI cards and lease lengths are data tables; a new tab or filter is one line.
D5-20 Rust route POST /desk/v1/bridge/screen registered, any active staff, empty body only.
D5-21 The D4 rule "no screen calls a lease door" is replaced by "only the D5 Bridge screen files may" (Rust test).
D5-22 Names: roleLabel Administrator, sending side Executive Command, in screen, demo and records.

OPEN (not in this phase's code yet, told plainly): "Check records" button (verify the crossing chain from the screen), sidebar count badge on Bridge, 24 h availability bar (needs a stored history), assign / open case buttons in the side panel (belong to Cases), the founder Bridge screen and the "Escalate to Executive Command" button (F4), live proof with a real window and a TEST- escalation (his hand: key ceremony and touch).
