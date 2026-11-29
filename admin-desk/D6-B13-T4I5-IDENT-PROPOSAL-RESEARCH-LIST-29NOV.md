# B13 T4I-5: company identifier WRITE door = proposal + confirm (AD36). Research list told to the gate FIRST (29 Nov 2026 16:4x PKT)
His rule (29 Nov 16:30): every feature and advance technology goes to the gates before code; no gate approval = no commit. RULE 52 COMBO S=yes (RFC 9421 signed call, kernel-verified answer) M=N/A L=yes (OWASP logging: closed ledger words, never the number). Naming: "transparency log" and "signed checkpoint" in new text; installed `ledger` names stay.

## The gap this phase closes (honest)
AD35 `company_identifier_set(actor, SECOND, ...)` takes the second person as an argument and `desk_app` may run it. A browser call cannot prove the second person agreed: one staff member could name any colleague. So the Rust layer kept the write door CLOSED (T4I-5 open in the gate). AD36 makes the second person act in their OWN session, exactly like T4a (bind propose / decide).

## Web research (searched 29 Nov 2026, nothing from memory)
1. NIST SP 800-53 AC-5 Separation of Duties (https://www.upguard.com/compliance/nist-sp-800-53/ac/ac-5) and OWASP ASVS V4 Access Control (https://raw.githubusercontent.com/OWASP/ASVS/v4.0.3/4.0/en/0x12-V4-Access-Control.md): the person who creates a sensitive change is never the person who approves it, and the rule is enforced on the server side, not in a screen. DECISION: table CHECK + function answer `same_person`.
2. Snowflake Multi-party Approval (https://docs.snowflake.com/en/user-guide/multi-party-approval), read 29 Nov: a request is BOUND to the exact original statement and one approval is used for ONE execution; one Reject ends the request; the approval window is limited (3 days default); service users cannot approve; self-approval is a setting that is on by default. DECISIONS: (a) the proposal is bound to an exact payload hash and executes once (state machine pending -> one end state, guard trigger); (b) a single deny ends the proposal; (c) our window is 24 h (same as T4a); (d) self-approval is NEVER possible (CHECK, no setting).
3. Maker-checker / four-eyes (https://en.wikipedia.org/wiki/Maker-checker and https://www.opcito.com/blogs/maker-checker-implementation-guide-for-secure-fintech-systems, https://docs.sumsub.com/docs/4-eyes-review): the checker must be able to see what is being confirmed. DECISION: the pending reader shows the checker the exact register, number and company, and `decide` needs the 12-character payload hash the checker's screen showed (`changed` if the proposal does not match what they saw).
4. Own T4a pattern (AD34, installed and GREEN): advisory lock + SELECT FOR UPDATE so confirm and deny racing on one proposal run one after the other; the sweep only moves pending -> expired; writer = ONE function (here `company_identifier_set` / `company_identifier_end`, which re-check both people and the right).
5. PostgreSQL SECURITY DEFINER hygiene (pinned search_path, REVOKE PUBLIC, NOLOGIN owner): same as AD35 (`desk_proof_owner`), already proven by `ad35_definer_report`.

## Decisions
- Kinds: `set` (record or replace a registry number) and `end` (withdrawn or wrong). One table, one workflow.
- The number is a PUBLIC register number, but the ledger still never carries it: lines carry ids, kind word, 12-character hash, closed `why` words.
- Direct write access of the app role to `company_identifier_set` / `company_identifier_end` is REVOKED (the loophole closes); only `company_identifier_decide` (owner role) calls them.
- The company must exist: the Rust propose door asks the Control Plane first (T4e tenant_cp, signed); no answer = nothing proposed.
- Screen (React section on Company confirmation) is the NEXT sub-phase (T4I-6); this phase = SQL + Rust doors, tested.

## 15 FEATURES (gate ids T4I5-F1..F15 in TECH-LAW-GATE.json, all must be code before GREEN)
F1 table fadm_ident_proposal (kind set|end, payload shape CHECK per kind, two-people CHECK, 24 h window CHECK, no late confirm CHECK, forced RLS, closed to every client)
F2 guard trigger: append-only, pending -> one end state, nothing else changes
F3 one open proposal per (company, register), one per (register, number), one per identifier to end (partial unique indexes)
F4 company_identifier_propose_set (shape check, normalise, taken / already early, rights, max 5 open per person)
F5 company_identifier_propose_end
F6 decide bound to the payload hash the checker saw (`changed`)
F7 decide goes through the ONE writer (company_identifier_set / _end); a refusing writer voids the proposal
F8 REVOKE of direct execute on set / end from the app role (loophole closed, proven in CHECK)
F9 withdraw (proposer only) + sweep + background expiry worker
F10 pending reader shows the exact payload (register name, country, number, company id, proposer role, seconds left, mine)
F11 ledger kinds identp.* with closed keys only, never the number
F12 Rust doors (propose set, propose end, decide, withdraw, pending): actor = session, deny_unknown_fields, closed words, 503 on database failure
F13 Control Plane confirms the company exists before a proposal (T4e)
F14 selftest (rolls back) + CHECK file + scratch-database run twice
F15 Rule 52: routes on the sealed router (RFC 9421 signed + MAC + live session + DBSC), answers kernel-verified; tests for every closed word

## T4I-6 SCREEN (29 Nov 2026 17:1x PKT, same research, told to the gate before the screen code)
The checker's screen shows him the exact sentence he confirms (register, number, company, whether it is a record or an end), and the confirmation carries the 12-character payload hash of that item (Snowflake multi-party approval: bound to the exact request; maker-checker: the checker must see the payload). W3C WAI-ARIA native controls and 44 px touch targets are reused from the finder; the company NAME comes from the Control Plane, never guessed. No new advance technology beyond T4I-5; it is the screen of the same flow.
Features (gate ids T4I6-F1..F3): F1 pure logic desk_identifier_pure.ts + 7 bun tests (hash only on confirm, closed words, fail-closed parsing, sentence built from the item only); F2 screen DeskIdentifier.tsx (propose, numbers on record with propose-to-end, waiting list with Confirm / Decline / Take back, kernel-verified answers, "Data unavailable" on a bad answer); F3 mounted on Company confirmation after the finder (additive; the finder only gained an optional onSelect prop, nothing of his look changed).
