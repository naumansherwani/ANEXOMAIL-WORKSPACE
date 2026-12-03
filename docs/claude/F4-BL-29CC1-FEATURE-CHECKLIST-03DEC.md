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

## F4-OPEN-2: S1 RECEIPT + RFC 9162 INCLUSION PROOF (his word: "F4-OPEN-2 ... SHURU KERO CODES ADVANCE LEVEL", 3 Dec 2026)
WEB SEARCH (written here at once): RFC 9942 COSE Receipts (June 2026) and IETF SCITT: a receipt is a signed statement by the log that a record is in the log: it carries the signed tree size and root plus the RFC 9162 inclusion path of the record leaf, so it verifies offline with only the signer public key and the record; the verifier recomputes the root from leaf, index, size and path (RFC 9162 2.1.3.2) and checks the signature over the root. Our version keeps that shape with the founder hybrid key: the signature is Ed25519 AND ML-DSA-65 (LAMPS composite rule, both must verify), own FIPS 204 context, no third-party log (vendor ban).
F4-28 (docs/cursor-work/sql/E215_founder_bridge_receipt.sql + CHECK_E215.sql, fbridge_receipt) One append-only, forced-RLS, SHA-256 hash-chained receipt row per escalation that reached the Command Center (a sent event with its case number); one row per outbox request, never changed, never deleted.
F4-29 (E215 SQL, fbridge_receipt_row_hash) The row hash is domain-separated (E215.v1) and length-prefixed over request id, payload SHA-256, case number, target minutes, due time, sent time, so no field can slide into another.
F4-30 (E215 SQL, fbridge_receipt_proof) RFC 9162 Merkle tree over the receipt rows (reuses the E210 fbridge_mth and fbridge_path): the door returns leaf, index, size, root and the inclusion path of the asked receipt, and checks it with the RFC 9162 2.1.3.2 verifier before it answers.
F4-31 (E215 SQL, fbridge_receipt_issue) A receipt is issued only for a request that has a sent event; asking again returns the SAME receipt (idempotent); an unsent, refused or unknown request gets a closed word, never a receipt.
F4-32 (E215 SQL, fbridge_receipt_attest) The hybrid attestation of every issued receipt (SHA-256 of the Ed25519 signature and of the ML-DSA-65 signature over the receipt note, tree size, root, key id) is stored append-only, once per receipt, size and key.
F4-33 (E215 SQL, fbridge_receipt_audit) Audit door recomputes every row hash and the chain; a changed row or a broken link is reported with the first bad sequence.
F4-34 (E215 SQL, fbridge_receipt_selftest + CHECK_E215.sql) Selftest rolled back (idempotent issue, unsent refused, inclusion proof of first and newest row verifies, a wrong leaf does not, tables refuse change) and a read-only CHECK file; doors closed to PUBLIC, anon and authenticated; run twice must pass.
F4-35 (server/founder/src/bridge_reader.rs, receipt_note) The receipt note is closed text: label line, request id, case number, due time, payload SHA-256, tree index, tree size, base64 root, issue time; nothing else is ever added.
F4-36 (bridge_reader.rs, sign_receipt, CTX_RECEIPT) The note is signed with BOTH the founder bridge Ed25519 key AND ML-DSA-65 under its own FIPS 204 context anexo-bridge-receipt-v1, so a head or a request signature never passes as a receipt.
F4-37 (bridge_reader.rs, merkle_verify) A Rust RFC 9162 2.1.3.2 inclusion verifier recomputes the root from the leaf, index, size and path.
F4-38 (bridge_reader.rs, verify_receipt_text) Offline verifier: a receipt file is accepted only if both signatures verify AND the inclusion path recomputes the signed root AND the note fields equal the file fields; any one failing is refused.
F4-39 (bridge_reader.rs, receipt door, main.rs route) POST /founder/v1/command-center/receipt {request_id}: founder session + device token, closed one-key body, answer through the F4-OPEN-1 hybrid envelope to the kernel; bridge off or key missing = the word off, never a made-up receipt.
F4-40 (main.rs, bridge-receipt-verify) Subcommand `anexomail-founder bridge-receipt-verify <file>` verifies a downloaded receipt offline with the founder public keys and prints the result; bridge-selftest also signs and verifies a receipt.
F4-41 (founder-web/src/CommandCenter.tsx, command_center_pure.ts) A Receipt button on every delivered matter: asks the door, shows "Receipt ready" in plain words and saves the receipt as a file; the answer is kernel-verified like every other number; any failure says "Receipt not available" and nothing is faked; works at 390 / 820 / 1200+.
OPEN (not in F4-OPEN-2, told to him): the browser kernel does not yet verify the receipt inclusion path itself (the server and the offline Rust verifier do); it is the next small kernel part if he wants it.

## F4-OPEN-2 FOLLOW-UP: THE BROWSER KERNEL CHECKS THE RECEIPT (his word: "YEH CODES LIKHO FIX KERO", 3 Dec 2026; closes the OPEN line above)
WEB SEARCH (written here at once): RFC 9942 COSE Receipts (June 2026): a verifier checks the receipt signature with the signer key and recomputes the tree root from the inclusion path of the record; the receipt is verifiable offline, so the check belongs in the client, not only on the server. LAMPS composite rule: both ML-DSA and Ed25519 must verify. RULE 52: the WASM kernel is the one place the browser verifies (kernel 0.26.0, module receipt@1).
F4-42 (web-wasm/src/receipt.rs, verify) Kernel module receipt@1: the BROWSER checks a receipt itself: closed file shape, Ed25519 AND ML-DSA-65 (FIPS 204 context anexo-bridge-receipt-v1, both always evaluated, both must pass, LAMPS composite rule), canonical 12-line note byte for byte, keys of exact size.
F4-43 (receipt.rs, root_from_path) RFC 9162 2.1.3.2 inclusion verifier inside the kernel: the path must recompute the signed root; tested for every leaf of every tree size 1..17 and a wrong index is refused.
F4-44 (bridge_reader.rs, f4_43_golden_receipt_for_the_kernel + web-wasm/tests/f4_receipt_golden.json) A receipt made by the SERVER code (fixed seeds) is the golden vector the kernel test verifies; kernel and server contexts and note label are compared by a test that reads the server source.
F4-45 (bridge_reader.rs, receipt door) The receipt answer hands the browser the two public keys and the composite fingerprint, inside the F4-OPEN-1 hybrid answer the kernel already verified.
F4-46 (command_center_pure.ts, receiptKernelGate + CommandCenter.tsx, getReceipt) The Receipt button saves the file ONLY after the kernel verdict is ok AND names the same case; otherwise plain words, nothing is saved.
F4-47 (web-wasm/src/lib.rs receipt_verify, kernel.worker.ts, kernel.ts receiptVerify) Kernel C ABI + worker message + typed call; kernel 0.26.0 = 0.25.0 + receipt@1, pinned by SHA-256 (kernel.pin.ts); real-wasm bun test refuses every changed signature, note, key. The user site pin is unchanged.
HIS WORD (STANDING): 'asli receipt file tab dikhegi jab key ceremony ho' is HOW THE SYSTEM WORKS, not an open item.


## F4-OPEN-3: S3 SAVED IN TWO PLACES, 2 OF 2 (his word: "F4-OPEN-3 ... AB SHURU KERO CODES", "DUNIYA K ADVANCE CODES LIKHN HAI", 3 Dec 2026; the name F4-OPEN-3 means the part of F4 that is being worked, not a stopped item)
WEB SEARCH (written here at once): (1) C2SP tlog-witness add-checkpoint: the witness keeps ONLY the latest head it cosigned per origin; old size must equal the stored size; a smaller size is refused; the same size needs the same root; a bigger size needs an RFC 9162 consistency proof from the stored head; the new head is persisted BEFORE it answers and the size check and the store are ONE atomic step; (2) C2SP tlog-cosignature: the cosigner signs label + origin + size + root + time; tree sizes of one origin never decrease; (3) IETF LAMPS composite: ML-DSA AND Ed25519 must both verify; no outside witness (vendor ban): his own server is the witness with its OWN keys. RULE 52 HYBRID: Ed25519 AND ML-DSA-65, own FIPS 204 context anexo-witness-v1.
F4-48 (server/founder/src/bridge_witness.rs, CTX_WITNESS + Keys::sign_both in bridge_reader.rs) The witness is a SEPARATE identity: its own Ed25519 AND ML-DSA-65 seeds (never the bridge seeds), its own FIPS 204 context, so a head, request or receipt signature never passes as a cosignature.
F4-49 (bridge_witness.rs, verify_consistency) RFC 9162 section 2.1.4.2 consistency verifier in Rust, step for step; tested for EVERY pair of tree sizes 1..24 and refuses a cut, extended, bent or wrong-root proof.
F4-50 (bridge_witness.rs, witness_note / witness_line / verify_witness_line) The cosignature is a closed 7-line note (label, witness key id, origin, size, root, head time, cosign time) plus a closed 7-key file line (head id, the SHA-256 of the exact place-1 line the witness SAW); both signatures always evaluated and both must pass.
F4-51 (bridge_witness.rs, verify_witness_text) The witness file verifier: every line verifies and the size of one stream NEVER decreases.
F4-52 (bridge_witness.rs, save_state + one lock) The latest cosigned head per stream is stored FIRST (temp file, fsync, atomic rename, folder fsync), under one lock, then the cosignature line is appended and flushed; a damaged state stops the witness.
F4-53 (bridge_witness.rs, decide) The decision is pure and tested: first head signs; smaller refused; same size same root signs; same size other root refused; bigger needs a proof.
F4-54 (bridge_witness.rs, witness_round) The round reads place 1, requires BOTH founder signatures on every line, takes the consistency proof from the database door but checks it in Rust against the roots the WITNESS stored (the database is never believed), cosigns, and records the digests in E216. Any doubt = no cosignature.
F4-55 (SQL E216, public.fbridge_witness) Append-only, forced RLS, SHA-256 hash-chained (domain separated, length prefixed), ONE row per head, consistent must be true, line and saw digests differ.
F4-56 (E216, fbridge_witness_note) The door writes only for a head already attested AND copied to place 1, only if the witness saw exactly the place-1 line, and re-proves the RFC 9162 consistency against the last witnessed head of the stream; refuses shrank, fork, inconsistent, exists.
F4-57 (E216, fbridge_places_status) "Saved in N of 2 places": counts and ages only, zero is real data.
F4-58 (bridge_reader.rs, places_shape + wire door) The founder wire answer carries the closed places numbers inside the F4-OPEN-1 hybrid answer the kernel verifies; a failed question says unavailable, never a made up number.
F4-59 (command_center_pure.ts placesLine + CommandCenter.tsx chip) The page shows "Saved in 2 of 2 places" (or 1 of 2 / 0 of 2 / data unavailable) in plain words on the Command Center hero.
F4-60 (bridge_reader.rs, worker) The witness runs after every head copy round, OFF unless FBRIDGE_WITNESS_DIR and its seeds are set, fails closed.
F4-61 (docs/cursor-work/server/fbridge-witness-setup.sh, bridge-witness-keys) Setup makes the witness seeds root-only 0600 once, a folder of its own 0700 (refuses the head-copy folder), the FBRIDGE_WITNESS_* drop-in; `bridge-witness-keys` prints only public values; bridge-selftest signs and verifies a witness line.
F4-62 (E216, fbridge_witness_audit + CHECK_E216 + selftest) The audit recomputes the chain and re-proves every consecutive pair; CHECK_E216 12 lines; selftest rolls back.
HONEST LIMIT (told to him): both places sit on his Storage Box account in separate folders under separate keys; the witness stays dormant until the bridge is live (key ceremony, his hands) because heads exist only after the first crossing.
F4-55..62 FILES: docs/cursor-work/sql/E216_founder_bridge_witness.sql, docs/cursor-work/sql/CHECK_E216.sql, server/founder/src/bridge_witness.rs, docs/cursor-work/server/fbridge-witness-setup.sh.

## F4-OPEN-4 (SIDE: FOUNDER) S4 TRUSTED TYPES, his word "F4-OPEN-4 SHURU KERO CODES". REFERENCE for wording: none on screen (no UI change). FOUND FIRST: the site already sends require-trusted-types-for 'script' (main.rs csp) and three narrow policies exist (anexo-kernel-worker, anexo-rich-inert, anexo-flare-sw); the MISSING part is the trusted-types ALLOW-LIST, so any script could still create its own policy. WEB SEARCH (written here at once): MDN trusted-types directive and web.dev Trusted Types: require-trusted-types-for turns the sinks into TrustedHTML/TrustedScript/TrustedScriptURL only; the trusted-types directive lists the ONLY policy names the page may create, a name not listed is refused, a duplicate name is refused unless 'allow-duplicates' is given (we never give it); the securitypolicyviolation event reports every blocked sink or policy. RULE 52 HYBRID untouched (no data path changes).
F4-63 (server/founder/src/main.rs, csp) The CSP carries `trusted-types anexo-kernel-worker anexo-rich-inert anexo-flare-sw` next to require-trusted-types-for 'script', and NEVER 'allow-duplicates'.
F4-64 (main.rs test csp_trusted_types_allow_list) A Rust test proves the directive, the three names, no allow-duplicates and that the old directives (connect-src self, frame-ancestors none) are intact.
F4-65 (founder-web/src/tt_pure.ts, TT_POLICIES + policyNames) One pure list of the allowed policy names, used by the page check and by the test that reads main.rs.
F4-66 (tt_pure.test.ts) A bun test reads the source: every createPolicy name in founder-web/src equals the list in the CSP, no extra, none missing (a new policy without the allow-list entry fails the build).
F4-67 (tt_pure.ts ttSelfCheck + main.tsx one call) At start the page proves the allow-list works: it tries to create a policy named anexo-rogue-probe; the browser must refuse it; the result (enforced true/false) is kept in memory only, nothing is sent anywhere, no screen text.
F4-68 (tt_pure.ts watchViolations) A securitypolicyviolation listener counts trusted-types violations in memory and writes one console.warn line per violation (no data leaves the browser).
F4-69 (live proof, sandbox + his Chrome) The New mail editor opens under the EXACT new CSP with zero trusted-types violations (it crashed once on 20 Nov); then the same in my live Chrome after his install.
F4-63..69 FILES: server/founder/src/main.rs, founder-web/src/tt_pure.ts, founder-web/src/tt_pure.test.ts, founder-web/src/main.tsx.

## F4-OPEN-5 (SIDE: FOUNDER) NEW MONEY-MATTER WORDS (his word 3 Dec 2026: PEHLE FOUNDER COMPLETE KERO SHURU KERO)
REFERENCE (world-level law): the big payment processors keep dispute, billing error and suspected fraud as separate categories; the founder form copies that in plain words: Payment dispute, Billing error, Suspected payment fraud. WEB SEARCH (3 Dec 2026): PostgreSQL practice (wiki Enum, Crunchy Data, Encore, Close): a native enum cannot lose a value and an inline CHECK list is repeated in every place, so an evolving closed list is a reference table with a foreign key. HIS DECISIONS: three new words only; NO refund word, NO credit approval word (the company offers neither; such a matter goes under Other money matter and the Chairman/Founder decides); old words unchanged; the Desk gets the same words in its own phase FD-OPEN-5, never mixed.
F4-70 (E217_founder_money_reasons.sql) The reason registry table (closed list as a reference table, forced RLS).
F4-71 (E217_founder_money_reasons.sql) Append-only: a word never changes and never leaves.
F4-72 (E217_founder_money_reasons.sql) SHA-256 row digest set by a trigger.
F4-73 (E217_founder_money_reasons.sql) The three new money-matter words (payment dispute, billing error, suspected payment fraud).
F4-74 (E217_founder_money_reasons.sql) Table law: no refund or credit word, the company offers none.
F4-75 (E217_founder_money_reasons.sql) The outbox points at the registry (old inline list dropped).
F4-76 (E217_founder_money_reasons.sql) The queue door reads the registry.
F4-77 (E217_founder_money_reasons.sql) Selftest, rolled back.
F4-78 (CHECK_E217.sql) CHECK_E217 read-only proof incl. facts from real rows.
F4-79 (command_center_pure.ts) The page offers the three new words in the send form.
F4-80 (command_center_pure.test.ts) A bun test keeps the page list equal to the SQL registry.
F4-81 (command_center_pure.ts) The note guard (refund, credit, money words) stays intact.
F4-82 (bridge_reader.rs) The words ride unchanged inside the Rule 52 hybrid signed escalate body (Ed25519 AND ML-DSA-65).
F4-83 (CommandCenter.tsx) Live proof: the send form lists the reasons from the one list.
F4-70..83 FILES: docs/cursor-work/sql/E217_founder_money_reasons.sql, docs/cursor-work/sql/CHECK_E217.sql, founder-web/src/command_center_pure.ts, founder-web/src/command_center_pure.test.ts, founder-web/src/CommandCenter.tsx, server/founder/src/bridge_reader.rs.

PLAIN-WORDS FIX (his order 4 Dec: engine detail only in Systems; name his to give; gate key BL-29CC1-PLAINFIX)
PF-1 (Live.tsx, Finance.tsx) No endpoint name and no developer word on a feature card; the engine list stays in Systems.
PF-2 (Live.tsx) An unfinished part says: Coming soon. This part is not switched on yet. Nothing is lost.
PF-3 (Finance.tsx) Phase letters (F3, F4) are not shown on a card.
PF-1..3 FILES: founder-web/src/Live.tsx, founder-web/src/Finance.tsx, founder-web/src/plainwords_fix.test.ts.
PF-4 (catalog.ts, Decks.tsx, founder_keys.ts, Brand.tsx) Managed Move-In is removed from the founder side by his word (it lives in the Command Center OS); nothing on the Desk, awam, SQL or Rust is touched.
PF-5 (Decks.tsx) The actions panel no longer shows a phase letter: These actions switch on soon.
PF-4..5 FILES: founder-web/src/catalog.ts, Decks.tsx, founder_keys.ts, founder_keys.test.ts, Brand.tsx, plainwords_fix.test.ts.
