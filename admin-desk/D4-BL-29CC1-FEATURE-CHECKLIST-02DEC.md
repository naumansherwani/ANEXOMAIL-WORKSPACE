# BL-29CC1-D4 (SIDE: ADMIN DESK) FEATURE CHECKLIST: LIVE WIRE (his 2 Dec 2026 00:57 order: every line added to the phase, one by one; strict order D4 -> D5 -> F4)
Source: D4-BL-29CC1-LIVE-WIRE-STRICT-DECISIONS-02DEC.md (web search: zero standing privileges / JIT, NIST SP 800-63-4B AAL3, one-way gateways, tagged synthetic traffic). His "haan" on the panic line is taken from his 00:57 order. Gate ids BL-29CC1-D4-1..21 are added WITH the code; the gate looks INTO THE CODE for each line. RULE 52 HYBRID Ed25519 AND ML-DSA-65 both ways. RULE 52 COMBO: S=yes M=N/A L=yes.

D4-1  Desk setup script writes the network pin (DESK_BRIDGE_PIN) only; it NEVER switches ON. (Founder seeds and FBRIDGE_* env belong to the founder-side phase, not D4.)
D4-2  ON = Desk owner only + fresh hardware-bound (non-syncable) hybrid passkey touch bound to the action (window length + key fingerprint); agents, scripts, SQL and the founder side are refused.
D4-3  ON is a LEASE in SQL; the server clock compares the lease end, an expired window is closed with no action (fail closed); choices 15 min / 1 h / 8 h / 24 h, default 1 h, 24 h maximum.
D4-4  Renewing needs a NEW touch; OFF is one touch at any time (kill switch); both write audit lines on the Desk.
D4-5  While the window is closed every Desk bridge door answers the word off and writes no case (fail closed).
D4-6  Network pin: the door answers only requests from the configured founder address, any other source is dropped before any crypto.
D4-7  Dormancy alert to the owner on the first crossing after more than 24 hours of silence.
D4-8  TEST- company prefix is reserved, labelled test, excluded from counts, alerts and analytics, closed by itself.
D4-9  Blast radius tested: with both founder keys stolen the attacker can only read closed counts or make one escalation case (10 a minute, open window only), every crossing logged on the Desk.
D4-10 Key ceremony, Desk side: a window opens only for a LIVE key the owner registered (fingerprint matched in the lease door); no lease for an unknown or retired key. The founder printout belongs to the founder-side phase.
D4-11 Key age alert: warn at 80 days, critical at 90 days, replace = register new then retire old; the owner may change the numbers.
D4-12 One way only: no Desk source file calls the other side (test over the real sources); the Desk only ANSWERS a signed request, the answer carries everything.
D4-13 Audit lines on the Desk for ON, OFF, renew, key register, key retire (words only).
D4-14 LIVE PROOF in order: window opened by his touch, ONE TEST escalation sent, a case with its SLA appears in the Desk Cases (my live Chrome look), window closed, second call refused with the word off.
D4-15 PANIC, Desk side: the Desk owner panic closes the window at once (fadm_bridge_panic_close). The founder-side sender pause belongs to the founder-side phase, not D4.
D4-16 The Bridge is the Desk's OWN tool too (owner and staff read wire state, crossing log, intake list, verify results); no new channel is added.
D4-17 ONE OS: D4 adds NO screen (UI law, his demo first); the one look inside the Founder screen and the Desk Bridge page are D5 and F4; in D4 the two vaults stay separate (Desk Isolation law) and the wire is the signed one-way door.
D4-18 Rule 52 COMBO line in the contract: S=yes M=N/A L=yes.
D4-19 SQL AD56 (Desk lease, TEST prefix, key age, dormancy) follows the SQL WORLD-CLASS law: schema-first, forced RLS, selftest, CHECK file, sim-twice receipt, fadm_* names, no new folder.
D4-20 Tests: cargo tests for the pin, lease and refusals; sim-twice; blast-radius test; rules-gate 0 fail.
D4-21 Records after every step: blueprint, WORKING-NOW, CLAUDE.md, CURRENT.md, gate ids, ledgers; installs SQL then WEB in ONE reply (Rule 75b).

FILES OF THIS PHASE (named for the gate): sql/AD56.sql, sql/checks/AD56-check.sql, server/src/bridge_lease.rs (+ the pin hook in h3.rs and the routes in main.rs), scripts/bridge-setup.sh, scripts/bridge-proof.sh, docs/cursor-work/server/fbridge-setup.sh, founder side server/founder/src/bridge_reader.rs (pause_sender) with its one call in passkey.rs.
