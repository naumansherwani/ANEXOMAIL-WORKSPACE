# BL-29CC1-D2 (SIDE: ADMIN DESK) FULL FEATURE CHECKLIST, written 1 Dec 2026 PKT BEFORE any code (his 21:26 order, STANDING: after the web search is complete, the whole feature checklist goes to the gates before a phase starts)

Phase: the Rust door of the bridge. Desk code only. Founder side is F2. RULE 52 HYBRID + COMBO: S=yes M=N/A L=yes.

WEB SEARCH RESULT (1 Dec 2026, written next to the phase row in ALL-PHASES-IN-ORDER-24NOV.md):
1. RFC 9421 (HTTP Message Signatures): the verifier rebuilds the signature base from the received message, checks the covered components, created / expires / nonce / keyid / tag / alg, refuses a signature whose algorithm does not match the key it holds, and refuses anything it cannot parse; a replay is closed by nonce + created. Several signatures may sit in one message (one label each): D2 uses TWO labels (Ed25519 and ML-DSA-65) over the SAME covered components.
2. RFC 9530 Content-Digest: the receiver recomputes SHA-256 over the bytes it got; a body change breaks the signature.
3. IETF LAMPS composite ML-DSA (id-MLDSA65-Ed25519-SHA512): a hybrid signature counts only if BOTH components verify; the label gives domain separation. D2 does exactly this with two RFC 9421 signatures and a Desk-own context string for ML-DSA.
4. FIPS 204 ML-DSA (RustCrypto ml-dsa and fips204 crates on docs.rs): the Desk already carries fips204 0.5 (ml-dsa-65) in admin-desk/server/Cargo.toml, so no new crypto crate is added; ed25519-dalek verify_strict refuses malleable signatures.
5. IETF WIMSE HTTP-signature draft: the signed answer carries the request nonce back (wimse-req-nonce) and covers it, so an answer belongs to exactly one request.
6. OWASP API4 / Logging: cap body size, cap work before the expensive check, write the crossing before the effect (AD53 does), refusals are closed words only.

CHECKLIST (each line has a gate id in docs/claude/TECH-LAW-GATE.json, ids BL-29CC1-D2-1 .. D2-14):
D2-1  one route POST /desk/v1/bridge/glance, HTTP/3 only (no h1, no h2), no WebSocket.
D2-2  body cap 8 KiB, content-type application/json, closed purpose word glance, anything else refused before any crypto.
D2-3  strict RFC 9421 parse: two labels bed (alg ed25519) and bpq (alg ml-dsa-65), identical covered components "@method" "@path" "content-type" "content-digest", params created, expires, nonce, keyid, tag; extra, duplicate or reordered parts refused.
D2-4  RFC 9530 Content-Digest recomputed over the received bytes.
D2-5  window: expires - created at most 60 s, created not older than 60 s, not more than 5 s in the future (same numbers as AD53).
D2-6  nonce at least 128 bit (32 hex), one time: its SHA-256 goes to the SQL door, whose UNIQUE index refuses a second use.
D2-7  HYBRID AND: Ed25519 verify_strict AND ML-DSA-65 verify with the Desk-own context; either one failing = refused sig, the same closed word for both (no oracle).
D2-8  key binding: the request carries both public keys in the signed body; fingerprint = SHA-256(domain || ed25519 pk || ml-dsa-65 pk) must equal the REGISTERED fingerprint of the key id (SQL door fadm_bridge_key_fp, AD54), constant-time compare.
D2-9  Rust pre-limit of 120 verifications a minute BEFORE the expensive ML-DSA check (DoS guard), then AD53 rate limit 30 a minute decides the crossings.
D2-10 the crossing is written by fadm_bridge_counts BEFORE any count is read (audit line first); database unreachable = fail closed.
D2-11 the answer is signed by the DESK (its own Ed25519 + ML-DSA-65 keys, never a founder key), covers "@status" "content-type" "content-digest" "wimse-req-nonce"; the request nonce is echoed.
D2-12 counts only: the body is exactly what fadm_bridge_counts returned; D2 adds no name, subject, mail or restricted case.
D2-13 AD54 (SQL, tested twice): fadm_bridge_key_fp (live key fingerprint, desk_app door) + fadm_bridge_reply (append-only record of the digest of every answer, so the Desk and E210 can be reconciled) + selftest + CHECK.
D2-14 tests: parse, digest, Ed25519-only fails, ML-DSA-only fails, both pass, stale, wrong fingerprint, tampered body, wrong tag, answer signature verifies with both keys; Desk isolation gate 0 fail.
HONEST LIMITS: customers-by-state from the Control Plane census (named in AD53) is NOT in D2; it stays on the open list (CLOSE-THE-GAPS-07NOV.md) for D4. The founder reader that calls this door is F2. Install = SQL line (AD54) THEN web line, both in one reply (Rule 75b).

D2-15 HYBRID IN THE REPLY ROW (his 1 Dec 21:44 order, Rule 52): the reply row keeps BOTH request signature digests (Ed25519 + ML-DSA-65), the composite name id-MLDSA65-Ed25519-SHA512 and ed_ok / pq_ok / echo_ok, all CHECKed true; the door refuses otherwise.
D2-16 RFC 9162 MERKLE over the reply chain: bridge_mth, bridge_path, bridge_inclusion_verify (2.1.3.2), doors fadm_bridge_reply_root and fadm_bridge_reply_proof.
D2-17 SIGNED TREE HEADS: append-only head + hybrid attestation tables (CHECK ed_ok AND pq_ok), doors head_take, head_attest, head_audit (every root recomputed, every head attested).
