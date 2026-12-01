# BL-29CC1-F3 (SIDE: FOUNDER) FEATURE CHECKLIST (his 2 Dec 2026 00:17 order "SHURU KERO", universal law 1000%, RULE 52 HYBRID)
Phase: the founder SENDER of an escalation: a founder escalation is queued, sent over the hybrid HTTP/3 bridge (E210 purpose escalate, Desk door of BL-29CC1-D3) and becomes a real Desk case with its SLA. Founder side only: no Desk table, key or route is named here (Desk Isolation law); the Desk path comes from config.

## WEB SEARCH (written at once, told to the gates, 2 Dec 2026)
1. Transactional outbox (oneuptime 22 Jul 2026 and others): write the intent to a durable row BEFORE any network call; delivery is AT-LEAST-ONCE so the receiver must be idempotent; ONE stable event id on every retry; claim rows with a short lease (FOR UPDATE SKIP LOCKED style), never hold a transaction open during the call; retry with exponential backoff WITH jitter and a maximum delay; separate transient errors from invalid events; quarantine a poison row without blocking the others; payload immutable.
2. IETF WIMSE HTTP signature draft 08 (Oct 2026): nonce random with at least 64 bits (96+ recommended), created and expires MUST be present and short, a retry is a NEW signature with a fresh nonce, the client verifies wimse-req-nonce in the answer.
3. Circuit breaker (Microsoft Azure architecture pattern): closed counts failures in a time window, open fails at once for a timeout, half-open lets a trial through; a breaker wraps the retry; retry must stop when the breaker is open; an increasing open timeout is allowed.
4. IETF Idempotency-Key draft 07 (as D3): same key + same payload = same result; same key + other payload = 422.
5. RFC 9421 two labelled signatures over the same components (Ed25519 AND ML-DSA-65), composite rule: valid only if both verify (as F2).

## THE LINES (each found in CODE by the gate, ids BL-29CC1-F3-n, added with the code)
F3-1 DURABLE OUTBOX FIRST: the escalation is written to fbridge_esc_outbox (immutable payload, SHA-256) BEFORE any network call.
F3-2 QUEUE DOOR fbridge_esc_queue: closed fields (request id 16-64 of A-Z a-z 0-9 _ -, company 3-64, reason list, priority urgent|high|normal, note up to 280, money and promise words refused); same request id + same payload = the same row, same id + other payload = conflict.
F3-3 APPEND-ONLY STATE LOG fbridge_esc_event: queued, attempt, waiting, sent, refused, failed, quarantined with closed word, attempt number, case number, duplicate flag, target minutes, due time.
F3-4 CLAIM WITH A LEASE fbridge_esc_claim: one due row at a time, a lease event, other workers skip it.
F3-5 RETRY WITH BACKOFF AND JITTER: exponential, maximum 1 hour, jitter up to 25 percent, maximum 8 real attempts, then quarantined (never blocks the others).
F3-6 TRANSIENT VS PERMANENT: off and key words WAIT (5 minutes, no attempt burnt); timeout, unreachable, rate, stale, failed, db are transient (backoff); bad_input, purpose, conflict are permanent (refused, terminal).
F3-7 STABLE REQUEST ID, FRESH SIGNATURE: every retry carries the same request id and a NEW created, expires, nonce (128 bit) and signatures.
F3-8 HYBRID REQUEST: the escalate request is signed Ed25519 AND ML-DSA-65 (RFC 9421, two labels, same components), body = exactly the 8 closed keys.
F3-9 ANSWER VERIFIED: both Desk signatures + WIMSE nonce echo + closed shape are checked before any case number is believed.
F3-10 INTENT BEFORE OUTCOME (E210, purpose escalate): fbridge_intent before the call, fbridge_outcome after it.
F3-11 CIRCUIT BREAKER in Rust: 3 failures in 30 s open it for 15 s (doubling to 5 minutes), then ONE half-open trial; off/key words never trip it.
F3-12 ONE CALL AT A TIME and at most 10 sends a minute (same as the Desk door).
F3-13 WORKER every 5 s, OFF unless the bridge is configured.
F3-14 FOUNDER DOOR POST /founder/v1/command-center/escalate: founder session + device token, closed body, queues and answers "queued" at once (never waits for the Desk), answer signed.
F3-15 FOUNDER STATUS DOOR POST /founder/v1/command-center/escalations: status list (word, case number, target minutes, due), no note echoed.
F3-16 ISOLATION: the founder source never names a Desk route, table or key; the path comes from FBRIDGE_ESC_PATH.
F3-17 E212 SELFTEST AND CHECK_E212: forced RLS, append-only, doors closed to PUBLIC/anon/authenticated, selftest rolled back.
F3-18 RUST TESTS: backoff bounds, word classes, breaker states, body shape (8 keys), same request id on retry.
F3-19 AUDIT WORDS ONLY: the founder audit line carries closed words (queued/sent/refused/quarantined, priority, case number), never the note.
F3-20 NO SCREEN: no SPA change in F3 (UI law: F4, his demo first).

## FILES NAMED (checklist-names-file rule)
docs/cursor-work/sql/E212_founder_bridge_escalation_outbox.sql, docs/cursor-work/sql/CHECK_E212.sql, server/founder/src/bridge_reader.rs (sender part), server/founder/src/main.rs (two routes + worker).
