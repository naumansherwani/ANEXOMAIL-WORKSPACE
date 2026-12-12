# AWAM LAW: PARITY PLUS, AND THE FOOTER ROAD (his 13 Dec 2026 00:06 PKT, STANDING)

His words (13 Dec 2026, in capitals): PUT ALL OTHER WORK BEHIND: THE FOOTER PROMISE IS THAT ORG USES WEBTRANSPORT; WHEREVER THE FOOTER AND RULE 52 TECHNOLOGY APPLIES ON MY WEBSITE IT IS IMPLEMENTED NOW; THIS COMES TO ALL BUSINESS PACKAGES; ORG IS ON HTTP/3, JOIN WEBTRANSPORT WITH IT. THE LIVE SIGNED HEAD IS THE ADMIN USER'S MATTER, NOT OURS. THE ROLE BUTTON DEMO IS NEXT, BUT AFTER LOOKING AT 100 WEBSITES OF THE WORLD: WHAT ONLY ANEXOMAIL HAS, AND ALSO EVERYTHING THE COMPETITORS HAVE. NOTE IT IN THE REPO AND FOLLOW IT AS A RULE.

## Rule 1: THE FOOTER ROAD (WebTransport joined with HTTP/3)
- Every verified door (today dashboard.* and org.*, later every migrated Business area) is asked FIRST over the kernel's WebTransport/QUIC session.
- The answer carries the SAME three proofs on both roads: Ed25519 AND ML-DSA-65 signatures and the HMAC-SHA256 with the session key, checked by the Rust WASM kernel before a number is shown.
- The signed HTTP/3 call is the fallback only (a browser or network without WebTransport, the first moments of a page, an older engine). It is never Bun.
- An answer that fails its check on WebTransport is Data unavailable; it is not asked again over another road.
- A migrated area is not GREEN until its doors travel this road (code: server/rust/wtrpc_glue.rs, ansign_glue.rs sign_for_wt, src/lib/answer-verify.ts, src/lib/kernel/boot.ts kernelRpcSigned).

## Rule 2: PARITY PLUS (before any new demo)
- Before a demo of a new button or screen, the research covers the world's products of that kind (his number: 100 websites; the honest count actually read is written, never rounded up).
- The demo must hold (a) EVERYTHING the competitors have for that feature, as a checked list with the source, and (b) what ONLY Anexomail has (proof the customer can check: signed heads, witnesses, receipts, seal chains, who-set-it without an invented name).
- A feature the competitors have and the demo lacks is listed as a gap in the same reply, with its phase; nothing is called ahead of anyone without a page read.
- First use: the ROLE BUTTON demo of ORG-S3 (role door org_member_role_set232, SQL E232).

## Rule 3: WHAT IS OURS AND WHAT IS THE CUSTOMER'S
- A signed and witnessed head appears when a company's own admin does a real admin action. That is the customer's action, not our open work. ORG-S2 is CLOSED GREEN by his word for everything we build (signer, witnesses, Storage Box copy, ledger); nothing is ever faked to show a head.

## Rule 1b: THE WHOLE BUSINESS WEBSITE ON THE FOOTER ROAD (his 13 Dec 2026 00:24 PKT word: PURI WEBSITE, BUSINESS, BUSINESS PRO, BUSINESS PREMIUM AND BUSINESS MAX, WEBTRANSPORT WITH HTTP/3 AS THE FALLBACK, MENTIONED IN THE TABLE IN THE REPO)

| Package | Road of every signed-in call | Fallback | Proofs on the answer (verified areas) | Bun |
|---|---|---|---|---|
| Business | WebTransport / QUIC first | signed HTTP/3 | Ed25519 AND ML-DSA-65 AND HMAC-SHA256 AND the seal (SHA-256 + SHA-512 under HMAC-SHA512), checked by the Rust WASM kernel | only where a Rust twin is still missing |
| Business Pro | WebTransport / QUIC first | signed HTTP/3 | the same four | only where a Rust twin is still missing |
| Business Premium | WebTransport / QUIC first | signed HTTP/3 | the same four | only where a Rust twin is still missing |
| Business Max | WebTransport / QUIC first | signed HTTP/3 | the same four | never (Not available yet instead) |

The engine and the browser code are ONE for every package, so Basic and Pro travel the same road for the same areas; the table names the four Business packages because that is his word.

VERIFIED AREAS (server/rust/ansign_core.rs SIGNED_PREFIXES = src/lib/answer-verify.ts VERIFIED_PREFIXES, a test keeps both equal): dashboard, org, mail, calendar, crm, work, people, analytics, team, security, contacts, workspace, storage, companies, search, file.
NOT VERIFIED, AND WHY (they still go WebTransport first with the plain frame, HTTP/3 as the fallback): sign-in and the kernel ticket (they come before a session key exists), language files, public pages without a sign-in (public booking, RSVP, invitation lookup, public status), billing and account (billing and Polar are parked by his word; they join with P8), ANEXOChat (its own phase), the small leftovers (signx, emoji, migration, move-in, commit, appeal, support, perf) which join when their area is migrated.

SAFETY RULES OF THE ROAD (in code): (1) a write never runs twice: when the door RAN and its answer came without a proof, the browser shows Data unavailable and does NOT ask again over HTTP; only a refusal sent BEFORE the door ran (bad request tag, missing token, request too large or too slow, malformed request) is asked again over the signed HTTP/3 call; (2) the browser uses the WebTransport road only when the engine's key page says wt:1, so an older engine is asked over HTTP/3 only; (3) a call without a signed-in session (a public page) is never sent through the check.

## Rule 1c: THE SEAL (his 13 Dec 2026 00:44 PKT word: KEEP THE CODE INTACT, ONLY ADD SHA-256 + SHA-512 TO THE PROOFS THAT COME WITH THE ANSWER, FOR EVERY BUSINESS PACKAGE)
Every verified answer now carries FOUR proofs, on both roads (WebTransport frame and HTTP/3 headers):
1. Ed25519 signature (the signed text holds the SHA-256 of the answer bytes),
2. ML-DSA-65 signature (post-quantum) over the same text,
3. HMAC-SHA256 with the session key (header x-ax-mac),
4. THE SEAL (header x-ax-seal, frame key seal): HMAC-SHA512 with the session key over the SHA-256 AND the SHA-512 of the answer bytes, the whole signature text and the whole mac text.
The Rust WASM kernel (module sha512@1, kernel 0.29.0) hashes the bytes it received with both algorithms itself and checks the seal in constant time. The first three are unchanged word for word. The browser REQUIRES the seal whenever the engine's key page says it seals; a missing or wrong seal is Data unavailable, never Bun, never a second try.

## Rule 4: THE HARDEST PHASE COMES NEXT (his 13 Dec 2026 00:26 PKT word), CHANGED BY HIS 00:44 WORD
The hardest phase of the awam order is ANEXOChat with MoQ (141 endpoints, live voice and video, Media over QUIC is still an IETF draft: BY HIS WORD THE DRAFT GOES INTO THE CODE ALL THE SAME). His 00:44 word: THE ANEXOCHAT WORK IS LONG AND NEEDS TIME, SO THE SECOND HARDEST WORK IS DONE FIRST. The second hardest is the sign-in area (auth, 23 endpoints: a mistake there locks every user out). ORDER: the seal (done in code 13 Dec) -> ORG-S3 closes (role button demo under Parity Plus) -> the sign-in area -> then the rest; ANEXOChat with MoQ gets its own long slot, by his word on when. HIS WORD ON ANEXOCHAT (00:44, written as he said it): "RUST TWIN BANNED HAIN, ANEXOCHAT KI ADVANCE TECHNOLOGY DUNIYA KI FUTURISTIC HOGI". HOW IT IS READ: ANEXOChat is NOT written as a twin (a copy, door for door) of the Lovable chat code; it is built fresh from the original ANEXOChat blueprint on the futuristic technology (the engine language stays Rust because Bun and Node are banned; MoQ in code). Its checklist and gate ids are written at its start, one line per blueprint feature; MLS and end-to-end chat stay his product decision, asked at that start.
