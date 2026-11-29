# B13 T3d: the CASE CARD says which company a case belongs to: confirmed / waiting / not confirmed, with the reason in plain words (AD38). Research told to the gate FIRST (29 Nov 2026 18:1x PKT)
His rule (29 Nov): every feature and advance technology goes to the gates before code. RULE 52 COMBO S=yes (RFC 9421 signed call, kernel-verified answer) M=N/A L=yes (OWASP logging: a reader writes no ledger line; the answer holds no person id, no reason text, no evidence). His order 29 Nov 17:54: start T3d.

## What T3d is (honest)
The case SCREEN itself is Folder 3 Cases (not built; Folder 2 mail comes first). T3d builds everything the case card needs NOW: the database reader, the signed Rust door, the pure words and a ready component, and mounts it on the screen that already takes a case reference (Customer data access). Folder 3 only has to place the component on its card and the batch door on its list.

## Web research (searched 29 Nov 2026, nothing from memory)
1. Zendesk, Verifying an end user's email address (https://support.zendesk.com/hc/en-us/articles/4408886752410-Verifying-an-end-user-s-email-address), read 29 Nov: agents see a warning mark next to an UNVERIFIED identity; a ticket from an address that is not verified is flagged for the agent; agents may NOT act as if it were verified. DECISION: an unconfirmed company is shown as a plain warning ("Company not confirmed") with the reason, never as a guess, and it says what unlocks it (a verified domain, or two people confirming by hand).
2. Own installed facts: AD30 binding (source verified_domain | verified_member | manual_exception), AD32 latest resolve attempt (verdict resolved | shared | unknown | ambiguous | multi_member | unaligned, or outcome unavailable | refused | invalid), AD34 bind proposals, AD37 corrections (effective company). The card reads these, it never invents one.
3. OWASP ASVS V4 (least privilege) + OWASP Logging: the reader needs an ACTIVE staff person, returns only closed words, a company id, a seconds counter; no person ids, no note, no reason text, no evidence; a read writes no ledger line.
4. Rule 52 + own T4e: the company NAME comes from the Control Plane (signed, never cached); no answer = "name unavailable", never a stale name.

## Decisions
- Closed states: `confirmed` (how: verified_domain | verified_member | manual_exception | corrected), `waiting` (kind: binding | correction, seconds left), `not_confirmed` (why: not_asked | shared | unknown | ambiguous | multi_member | unaligned | unavailable).
- A bound case is `confirmed` even while a correction is waiting; the card then adds `correction_waiting = true` (the checker sees it on the correction list).
- One reader takes up to 50 case references (the Folder 3 list needs a badge per row); an unknown case simply has no row.
- The component is read-only: no button on it changes anything.

## FEATURES (gate ids T3D-R, T3D-F1..F11)
F1 SQL reader case_company_states(actor, refs[]) with closed state words, max 50, active staff only
F2 confirmed + how (original source, or `corrected` when the effective company differs from the first binding)
F3 waiting + kind + seconds left (open bind proposal or open correction of an unbound case)
F4 not_confirmed + why from the latest resolve attempt (AD32), `not_asked` when never asked
F5 no person ids, no reason text, no evidence in the answer; the reader writes nothing
F6 selftest (rolls back) + CHECK file + scratch run twice
F7 Rust door /desk/v1/case/company (actor = session, deny_unknown_fields, max 50, closed words, 503 on database failure)
F8 company NAME via the Control Plane (one signed question per distinct company, at most 20)
F9 pure TS: strict parser + plain words + tests
F10 component DeskCaseCompany.tsx (read-only, same code 390 / 820 / 1200+)
F11 mounted on the Customer data access screen (DeskConsent) beside the case reference
