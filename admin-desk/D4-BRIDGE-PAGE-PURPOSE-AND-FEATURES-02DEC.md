# BL-29CC1-D4 / D5: PURPOSE AND FEATURES OF THE BRIDGE PAGE (his 2 Dec 2026 00:39 order: "bridge ke mutabiq kya features aaye ge, maqsad tai karo web search se"). NO CODE YET. SIDE: ADMIN DESK (page 1) + FOUNDER (page 2, F4).

## PURPOSE (one sentence)
The Bridge page is where the Desk owner SEES and CONTROLS the one-way wire to the Founder OS: is it on, is it healthy, what crossed, what became a case with its SLA, and the kill switch. The founder page is the same wire seen from the other end. Both are one story, told from both ends; neither shows the other side's content (Desk Isolation law).

## WEB SEARCH (2 Dec 2026, written here at once, told to the gates)
1. GitHub webhook "viewing deliveries" docs: a delivery log lists every delivery with its GUID, send time, request, the response it got and a Redeliver action; a short retention window (3 days).
2. Webhook failure dashboard practice (Schmalbach): per event row = id and type, event AGE and time since last attempt (two separate values), attempt count, last status, error reason normalised into a CATEGORY, replay eligibility; failure GROUPS by endpoint, type and category with counts and age ranges; filters and sorting; replay controls stay disabled until the operator may use them, with a duplicate-processing warning.
3. mTLS / certificate health monitoring (OneUptime, DigiCert operational control loops): an expiry COUNTDOWN sorted soonest first, rotation status (requests vs successful issuance), alert thresholds (30 days warning, 7 days critical), failures that should normally be zero.
4. ServiceNow case/account escalation: an escalation has a LEVEL (severity), a type, an approval path, an SLA window chosen by the severity, a watch list; only administrators change escalation templates and SLAs; Zendesk/Zapier escalation guides: an immutable audit trail of every step.

## THE FEATURES (each becomes a numbered checklist line of its phase and is found in CODE by the gate; real tables only, zero is data, never "Not measured yet")
DESK PAGE (Command Center OS, sidebar COMPANY > Bridge):
 BR-1 WIRE STATE CARD: one closed word (off, waiting, live, strained, broken) from real data: policy on/off (AD53), last crossing time, last accepted answer, crossings this minute against the limit of 30, accepted escalations this minute against 10.
 BR-2 OWNER CONTROLS (owner only, fresh passkey touch, agents see read-only): Switch ON, Switch OFF (the kill switch, one touch, always available), Register key, Retire key. Every change is an audit line.
 BR-3 CROSSING LOG (like GitHub deliveries): every crossing as a row: id, time, AGE, purpose (glance or escalate), key id (short), outcome word, whether its reply record exists; filters by purpose, outcome and age; click a row for its detail (short nonce hash, reply digests recorded, Merkle leaf). Never a count payload, never a note.
 BR-4 REFUSAL GROUPS: refused calls grouped by closed word (off, key, stale, replay, rate, bad_input, conflict) with counts and age ranges, so the owner sees what the other end does wrong.
 BR-5 ESCALATION INTAKE LIST (the real purpose of the wire): every bridge escalation with its CASE NUMBER (clickable, opens the case in Cases / Escalations), level (urgent, high, normal), SLA target minutes, DUE countdown, duplicate flag, case state, and a red mark when the SLA is breached.
 BR-6 KEY AND TRUST HEALTH: the registered founder key fingerprint (short) and its age, the Desk's own two signing key ids and their age, an age policy with warn and critical thresholds (proposal: warn at 80 days, critical at 90 days, owner can change), a retire-and-replace flow.
 BR-7 INTEGRITY BUTTON "Verify now" (read only): runs the crossing-chain verify, the intake verify and the Merkle head verify and shows one honest line each (true or the first bad row).
 BR-8 ALERTS: a refusal spike (more than 10 refused in 5 minutes), key retired, bridge switched on or off, chain verify false each raise a real alert in the existing Alerts engine.
 BR-9 EVERY ICON AND CARD CLICKABLE (his 00:17 order): cards open their list, rows open their detail, case numbers open the case, the sidebar Bridge item carries a dot (red when broken, amber when strained) and a number (unhandled bridge escalations).
 BR-10 SAME CODE ON MOBILE, TABLET, LAPTOP (390 / 820 / 1200+), 44 px touch targets, no sideways scroll; seen live on all three before GREEN.
FOUNDER PAGE (Founder OS, sidebar Bridge, F4, his demo first):
 BF-1 WIRE STATE from the founder end: bridge configured or not, circuit breaker state (closed, open, half-open), last crossing, last signed head and its copy on the Storage Box, copy gap count.
 BF-2 SEND ESCALATION form: company, reason (closed list), priority, note up to 280 characters, one button; a retry-safe request id is made by the page.
 BF-3 ESCALATION LIST (E212 outbox): state word (queued, waiting, failed, sent, refused, quarantined), attempts, CASE NUMBER, target minutes and DUE countdown once sent; never the note.
 BF-4 GLANCE COUNTS from the Desk (queue pressure, alerts, customers by state, open escalations), already built in F2, shown with the signed-twice mark.
 BF-5 CROSSING LOG of the founder end (E210): intent and outcome rows with outcome words.
 BF-6 EVERY ICON CLICKABLE and the same responsive rule.

## ORDER (proposal, to be decided with him): D4 (live wire first: setup script, keys, owner touch ON, one real test escalation seen as a Desk case) -> D5 (Desk Bridge page BR-1..BR-10, his demo first) -> F4 (founder Bridge page BF-1..BF-6, his demo first).
