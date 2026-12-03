# BL-29CC1-F4 (SIDE: FOUNDER) FEATURE CHECKLIST (his 3 Dec 2026 words: haan, shuru kero; codes real likho)
Name on screen: Anexomail Command Center OS. Sidebar entry "Command Center". Money matters only. No outside product name. Rule 52: every answer comes through the kernel (api.post), bad answer = "Data unavailable". HTTP/3 only.
F4-1 Command Center is a FOLDER inside the Bridge page (tab next to Overview); there is no separate sidebar entry (his 3 Dec 2026 03:27 order); the existing Bridge below is untouched.
F4-2 Connection state is honest: Connected only after a real answer; Paused, Not set up, Waiting for the key check, Off, Not answering.
F4-3 Send form with the closed money reasons, priority, note up to 280, one retry-safe request id per form.
F4-4 Sent list with case number and answer-due countdown; the note is never shown back.
F4-5 Counts tiles appear only when the answer is real; small numbers shown as "A few".
F4-6 Activity list in plain words.
F4-7 A failed or unprovable answer shows "Data unavailable", never a number.
F4-8 New read door /founder/v1/command-center/wire with a closed answer shape (nothing else leaves).
F4-9 Responsive 390 / 820 / 1200+: fluid grids, 44 px targets, reduced motion respected.
F4-10 The EXISTING Bridge greeting and flip clock are reused above the Command Center folder (his 03:27 order); cinematic look kept.
F4-11 Pressing Send twice never sends twice (the id changes only when the form is edited).
## NOT IN THIS CODE (open, not green, his decision or a later phase)
O1 receipt with inclusion proof (S1). O2 fresh touch above his limit (S2, limit not given). O3 two-place saved match on the page (S3). O4 Trusted Types in the founder CSP (S4).
O5 Desk intake rule (separate ADMIN DESK phase). O6 ML-DSA-65 signature inside the founder answer to the browser kernel (today the kernel proves Ed25519 of the founder server; the two Desk signatures are checked by the founder server). O7 his money reason words (dispute, billing error, credit, fraud) need new words in SQL E212 and AD55. O8 live Chrome looks.
## WEB SEARCH features (3 Dec 2026, written at once) and RULE 52 advance technology
WEB SEARCH: finance approval practice (tiered limits, only above-limit items go up, audit trail, due-time reminders) and admin consoles that keep connection health and approvals as their own sidebar entry, status first, then the queue. They became lines F4-1, F4-2, F4-4 above.
RULE 52: every answer reaches the page through the kernel (api.post, F4-7); the founder server checks both Desk signatures (Ed25519 AND ML-DSA-65) before it signs its own answer; HTTP/3 only; no new fetch. Open: O6.

## ANIMATIONS (his word: Slow, Medium, Fast, Max or None; Reduced removed; OS reduced-motion still wins)
WEB SEARCH (written here at once): WCAG 2.2 SC 2.3.3 and prefers-reduced-motion (the operating system choice always wins, non-essential motion removable); speed and amount of motion are separate user controls and None must mean really still; a closed list of levels, never a free number. RULE 52: setting travels through the existing signed kernel door; SQL closes the list and migrates stored values with an audit line.
F4-12 (docs/cursor-work/sql/E214_founder_animations_speed.sql, CHECK_E214.sql) E214 SQL: the key appearance.animations accepts only slow, medium, fast, max, none (validator wrapper over E199).
F4-13 E214 SQL: default is max; stored full becomes max and reduced becomes slow through the audited write door.
F4-14 E214 SQL: rolling-back selftest + CHECK_E214 10 lines.
F4-15 Rust settings door: the same five words, default max, old words refused on write.
F4-16 Browser: five levels with a speed factor, old words read as new, OS reduced-motion and Reduce motion always give none.
F4-17 Settings > Appearance > Animations picker shows Slow, Medium, Fast, Max, None.
F4-18 Every animation speed follows one variable (rail light, glass ring, send dot); the rule that forced 0.2 s once is gone.
F4-19 Ambient looks: Slow = calm breathe, None = still, the rest keep the pattern.

## F4-OPEN-1: RULE 52 HYBRID ANSWER (his word: "pehle is ka masla solve kero, rule 52 hybrid kero ... codes likho, yeh GREEN kero")
WEB SEARCH (written here at once): IETF LAMPS composite ML-DSA draft (datatracker draft-ietf-lamps-pq-composite-sigs, revisions up to 19): a hybrid is valid only if BOTH components verify, AND-composition, no acceptance on one half; IETF CFRG ML-DSA security considerations (draft-connolly-cfrg-ml-dsa-security-considerations-02, March 2026): a fixed FIPS 204 context string per protocol use prevents cross-protocol use of one key, hedged signing is the safe default, the verifying key must be bound to the signer by the protocol (here: SHA-256 pin inside the kernel). WHAT WE TAKE: AND-composition, own context, hedged signing, hash pin, no downgrade.
F4-21 (web-wasm/src/ed.rs, web-wasm/src/founder_pq_key.bin) The founder server ML-DSA-65 public key (the key log key, kid 7074cbe1f7d4dcef) is BUILT INTO the kernel and checked against its pinned SHA-256; nothing is fetched for it.
F4-22 (web-wasm/src/ed.rs, server/founder/src/main.rs) Every founder answer is signed twice over the same message (Ed25519 AND ML-DSA-65); the kernel requires both, a stripped, missing or altered half is refused, no key loaded = every answer refused.
F4-23 Own FIPS 204 context "anexo-founder-envelope-v1": a key log head or device proof signature never passes as an answer.
F4-24 Composite name "ed25519+ml-dsa-65"; the old single "ed25519" answer is refused (no downgrade).
F4-25 Golden vector made by the founder server code verifies in the kernel (web-wasm/tests/f4_envelope_golden.json).
F4-26 GET /founder/v1/keys publishes the ML-DSA-65 public key, its kid and the answer algorithm.
F4-27 Kernel 0.25.0 = 0.24.0 + envelope@2 (founder kernel only; the user site pin is unchanged).
