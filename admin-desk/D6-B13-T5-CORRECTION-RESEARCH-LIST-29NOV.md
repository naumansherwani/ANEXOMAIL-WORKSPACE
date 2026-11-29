# B13 T5: dual-approved CORRECTION of a wrong case-to-tenant binding (AD37). Research told to the gate FIRST (29 Nov 2026 17:3x PKT)
His rule (29 Nov): every feature and advance technology goes to the gates before code. RULE 52 COMBO S=yes (RFC 9421 signed calls, kernel-verified answers) M=N/A L=yes (OWASP logging: closed ledger words, never the reason text). His order 29 Nov 17:18: the locked goal is to finish the Admin Desk as fast as possible; 15 Dec 2026 is only a health buffer, not a plan to take that long.

## The gap this phase closes (honest)
AD30 binds a case to ONE company forever (`fadm_case_binding`, frozen trigger "a bound case never changes tenant"). A wrong binding (wrong domain claim, wrong manual exception) is therefore unfixable today, and consents issued under it point at the wrong company. T5 adds the only legal way to fix it: a correction that two different staff agree on, appended as history, with every consent of the wrong company closed.

## Web research (searched 29 Nov 2026, nothing from memory)
1. Martin Fowler, Bitemporal History (https://www.martinfowler.com/articles/bitemporal-history.html), read 29 Nov: the original record is NEVER edited; the later knowledge is APPENDED with a later record time; the old belief stays queryable next to the corrected view. DECISION: `fadm_case_binding` stays frozen; corrections are new append-only rows; effective tenant = latest confirmed correction else the binding; an as-of reader answers "who was the case bound to at time T".
2. B2B tenant misassociation incident steps (https://guptadeepak.com/ciam-compass/incident-response/b2b-tenant-misconfiguration/), read 29 Nov: contain, revoke access grants and sessions, notify each affected organisation, reconstruct from audit logs, move to the correct organisation, add guardrails. DECISION: confirming a correction closes every open consent request (cancelled) and every live consent window (revoked now) of the case in the SAME transaction, counts go to the ledger, the old company is returned in the answer so the notice step can follow.
3. NIST SP 800-53 AC-5 + OWASP ASVS V4 + Snowflake multi-party approval + maker-checker (same sources as T4I-5): proposer never confirms, approval bound to the exact payload hash, one deny ends it, 24 h window, the checker sees the exact payload.
4. Own AD36 pattern (installed, GREEN): advisory lock + row lock, ONE writer, REVOKE of direct execute, closed outcome words, selftest that rolls back.

## Decisions
- Table `desk.fadm_binding_correction` (append-only; pending -> one end state). Kinds of end: confirmed, denied, withdrawn, expired, refused.
- A correction applies only if its `from_tenant` is STILL the effective tenant at confirm time (else `moved`, proposal voided): two corrections can never silently overwrite each other.
- `fadm_case_tenant(case)` is replaced in place (same signature) to return the EFFECTIVE tenant, so every existing reader (consent, bind checks) sees the fix.
- Reason text (20..300 chars) is shown to the checker but never goes to the ledger; the ledger carries ids, closed words, a 12-char hash and counts.
- The new company must exist: Rust asks the Control Plane first (T4e), no answer = nothing proposed.

## 15 FEATURES (gate ids T5-R, T5-F1..F15)
F1 table fadm_binding_correction (shape, two-people, 24 h window, no late confirm CHECKs, forced RLS, closed to clients)
F2 guard trigger: append-only, pending -> one end state, nothing else changes
F3 one open proposal per case (partial unique index); max 3 open per person
F4 correction_propose (staff, case.assign right, bound case, to <> effective, reason shape)
F5 correction_decide bound to the payload hash the checker saw; different person with the right
F6 ONE writer path: decide re-checks `from = effective` under advisory + row lock (`moved` voids)
F7 effective tenant: fadm_case_tenant replaced to read corrections (old belief kept)
F8 consent clean-up in the same transaction (requested -> cancelled, approved -> revoked now), counts only
F9 withdraw (proposer only) + sweep + expiry worker call
F10 pending reader shows the exact payload (case, from, to, hash, reason, proposer role, seconds left, mine)
F11 as-of reader (case_tenant_as_of) + history reader (binding then corrections)
F12 ledger kinds casecorr.* closed keys, never the reason text
F13 selftest (rolls back) + CHECK file + scratch DB run twice
F14 Rust doors (propose, decide, withdraw, pending, history): actor = session, deny_unknown_fields, closed words, Control Plane check, 503 on DB failure
F15 Rule 52: sealed router (RFC 9421 + MAC + session + DBSC), kernel-verified answers, tests for every closed word; screen (React section) in T5 too
