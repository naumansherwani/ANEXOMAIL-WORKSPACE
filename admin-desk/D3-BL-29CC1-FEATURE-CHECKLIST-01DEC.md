# BL-29CC1-D3 (SIDE: ADMIN DESK) FEATURE CHECKLIST, 1 Dec 2026 23:5x PKT (his order "SHURU KERO", universal law 1000%: web search + Rule 52 hybrid inside the checklist, the gate looks into the CODE for every line)
WHAT D3 IS: the Desk half of "a founder escalation becomes a real case with its SLA": ONE signed write door on the existing bridge (purpose escalate), the case made by the existing escalation engine (AD10, BL-09), the audit line. The founder-side sender is F3 (SIDE: FOUNDER), not here.
FILES OF THIS PHASE: SQL docs/claude/anexomail-command-center/admin-desk/sql/AD55.sql (+ sql/checks/AD55-check.sql); Rust docs/claude/anexomail-command-center/admin-desk/server/src/bridge_door.rs (door escalate, mounted in main.rs).
## WEB SEARCH 1 Dec 2026 (written here at once, gate told)
(1) IETF httpapi Idempotency-Key header (draft-ietf-httpapi-idempotency-key-header): a retry of a non-idempotent POST carries the SAME key; same key + same payload gives the SAME result and never a second effect; the same key with a DIFFERENT payload is an error (conflict), never silently accepted. WE TAKE: request_id is the idempotency key; its payload SHA-256 is stored; a retry returns the same case; a changed payload = conflict.
(2) Incident intake best practice (ServiceNow / GitLab support / OneUptime incident intake and dedup articles): one open problem is one case (dedup window), the SLA clock starts at INTAKE time, every intake leaves an immutable audit line. WE TAKE: the existing 10-minute same company + same reason dedup, the SLA acknowledge target from fadm_escalation_target_min starts when the case is made, answer carries the due time.
(3) RFC 9421 / WIMSE (as D2): the intake is a workload-to-workload message, signed twice (Ed25519 AND ML-DSA-65), nonce echoed, no bearer secret.
(4) Desk sees of the founder: ZERO (his 24 Nov decision): the Desk stores only the registered key id, the request id, the nonce hash, the payload digest and the case number; never a founder table or secret.
## CHECKLIST (each line is found in CODE by the gate, ids BL-29CC1-D3-n)
D3-1 INTAKE DOOR (SQL): desk.fadm_bridge_escalate(nonce_hash, key_id, created, request_id, company, reason, priority, note): off? -> shape -> live registered key -> fresh -> rate -> replay -> the crossing is written FIRST -> only then the case; counts and words only come back.
D3-2 CLOSED PURPOSE: the crossing purpose list becomes glance and escalate (migration of the AD53 CHECK, nothing else of AD53 is touched); any other word is refused by the table itself.
D3-3 BRIDGE PRINCIPAL: one non-login system account (agent role, no password, no passkey, address ends .invalid) is the actor of bridge cases; it can never be an owner and never sign in.
D3-4 IDEMPOTENT BY REQUEST ID (IETF Idempotency-Key): same request id + same payload = the same case with duplicate true and no second case; same request id + different payload = conflict, no case.
D3-5 ONE PROBLEM ONE CASE: the existing 10-minute company + reason dedup applies through the bridge too (duplicate true, the first case number).
D3-6 SLA: the answer carries the case number, the acknowledge TARGET minutes (urgent 15, high 60, normal 240, from the existing AD10 function; a target, never a promise) and the due time; the clock starts at intake.
D3-7 CLOSED FIELDS: company, reason (10 words), priority (3 words), note <= 280 characters without money words; anything else is refused before the crossing.
D3-8 AUDIT: ledger kind bridge.escalate (closed detail: priority word and case number, never the note, never a key); every refusal is bridge.refused with a closed word.
D3-9 RATE: at most 10 accepted escalations a minute through the bridge, on top of the 30 crossings a minute of the whole bridge.
D3-10 APPEND-ONLY INTAKE RECORD: desk.fadm_bridge_intake (forced RLS, no UPDATE/DELETE/TRUNCATE, request id UNIQUE, nonce hash tied to its crossing, case number tied to the escalation); desk.fadm_bridge_intake_verify() proves every row points at a real case and a crossing of purpose escalate.
D3-11 SELFTEST AND CHECK: AD55 selftest (rolled back) proves off, key, stale, replay, rate, bad input, good call, retry, conflict, dedup, SLA words, audit, append-only; AD55-check.sql proves the installed shape on his server.
D3-12 RUST DOOR: POST /desk/v1/bridge/escalate, HTTP/3 ONLY, the same hybrid parse and verify as glance (Ed25519 AND ML-DSA-65, both always evaluated, key bound to its registered fingerprint, window, pre-limit, body cap), the signed path is the escalate path.
D3-13 SIGNED ANSWER: the answer is signed by BOTH Desk keys with the WIMSE nonce echo; the reply record (AD54) is written before the answer leaves (fail closed).
D3-14 CLOSED BODY: exactly the eight keys purpose, pk_ed, pk_pq, request_id, company, reason, priority, note; unknown or missing keys, wrong purpose or a glance body on the escalate path = refused.
D3-15 RULE 52 HYBRID: every escalation request AND answer carries two signatures (Ed25519 + ML-DSA-65); a request with one valid signature is refused (tests).
D3-16 ISOLATION + ONE WAY: the Desk code names no founder table, key or route; the door only answers the founder reader, the Desk never calls the founder; Desk SQL is in the AD folder only.

WEB SEARCH 2 (his 23:58 list: IETF httpapi Idempotency-Key, drafts 00..07, read draft 07 of Oct 2025): s2.1 header is a Structured Field String; s2.2 key unique, UUID or random recommended, MUST NOT be reused with a different payload; s2.3 expiry policy is published; s2.4 payload fingerprint (checksum or signature) MAY be kept with the key; s2.6 concurrent twin = conflict; s2.7 different payload = 422, in-flight twin = 409; s5 fixed key format validated before processing.
D3-18 SAME KEY + DIFFERENT PAYLOAD = HTTP 422 (the word conflict maps to 422 in the Rust door, test).
D3-19 KEY FORMAT FIXED AND CHECKED FIRST: request id 16-64 of A-Z a-z 0-9 _ - refused before any work (SQL and table CHECK).
D3-20 PAYLOAD FINGERPRINT KEPT: SHA-256 of the payload stored with the request id (payload_sha256).
D3-21 CONCURRENT TWIN: one door call at a time (advisory lock), the twin waits and gets the same case (never two cases).
D3-22 EXPIRY POLICY WRITTEN: a request id is never forgotten (append-only intake); stated in the AD55 header.
