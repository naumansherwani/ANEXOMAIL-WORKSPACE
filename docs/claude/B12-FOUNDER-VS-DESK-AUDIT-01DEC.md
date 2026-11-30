# B12 AUDIT: Admin Desk vs founder, file by file (his 1 Dec 2026 04:07 order: "sirf audit, ek ek file, ek ek code, live dekho")
Counted from the repo (wc -l) and from the live pages (his three Desk screenshots 04:07; my Chrome on founderworkspace.anexomail.com). Nothing from memory.
Words: HAVE = founder file exists and matches the Desk model; PARTIAL = exists, smaller or different; MISSING = no founder file.

## A. What the Desk Security page shows (his screenshots) vs the founder Security page (live)
| Desk card (live, his photo) | Founder live today | Verdict |
|---|---|---|
| Security health of the Desk: score 75 of 100, 8 checks with weights, 24 h line | NOT on the founder page. Desk code is DeskSecurity.tsx 54 + desk_security_pure.ts 44 lines + server security.rs 72 lines (/desk/v1/security/health). Founder has NO founder version (no door, no card) | MISSING |
| Company keys: "Key log verified 1 of 1", security@anexomail.com published, signed twice (classic + post-quantum) | Card exists (FounderKeyLog, keylog.rs 133 + keylog_pq.rs 77). Live text: "No company key has been published yet" | HAVE, nothing published yet (the founder key is made only after his two passkeys) |
| Security key vault: "Sealed. Version 1, 2 keys can open it", Open with key 1 computer / key 2 phone | Card exists (FounderVault). His photo: 3 steps, "Register key 1 of 2: my phone (QR) / this computer". 0 passkeys on the founder domain | HAVE, NOT USED (his hands) |
| (Desk has no recovery card; its health score only counts open recoveries) | Card "Lost keys: recovery" (E207) is on the live page | founder is AHEAD |
| (Desk vault doors signed RFC 9421) | live kernel 0.24.0 served, sha equal to the repo, content-type application/wasm | HAVE |

## B. Layer by layer, line counts (Desk -> founder)
| Layer | Desk file (lines) | Founder file (lines) | Verdict |
|---|---|---|---|
| SQL Merkle + key log | AD35 925, AD45 380, AD46 108, AD47 191 | E204 850 (AD35 block + AD45..47), E203 606 (vault) | HAVE, installed on his server, CHECK ok |
| SQL passkey touch + vault | AD49 310, AD50 284 | E203 606 | HAVE, installed |
| SQL key log guard | AD48 201 | E205 201 | HAVE, installed |
| SQL publish behind a touch | AD51 124 | E206 137 | HAVE, installed |
| SQL recovery | none | E207 247 | founder only; his sql-run FAILED, error text owed |
| SQL heartbeat | AD03 (service + probe part) | E208 120 | written, scratch ok, NOT run |
| Server vault doors | vault.rs 128 | vault.rs 192 + vault_wa.rs 117 | HAVE |
| Server passkey WebAuthn | passkey.rs 131 | passkey.rs 670 | HAVE (bigger) |
| Server RFC 9421 | http_sig.rs 181 | http_sig.rs 181 | HAVE, same size |
| Server key log doors | (inside wkd.rs / keylog doors) | keylog.rs 133 + keylog_pq.rs 77 | HAVE |
| Server WKD public key route | wkd.rs 278 | none | MISSING (FV-17, needs his Caddy paste) |
| Server security health door | security.rs 72 | none | MISSING |
| Server probes (heartbeat) | probes.rs 143 | probes.rs 88 | PARTIAL (db, signer, h3_edge only; no tls, mail, clamav, ledger probe) |
| Kernel vault crypto | kernel vault.rs 191 | web-wasm vault.rs 301 | HAVE, core identical 11 fns |
| Kernel key log | kernel keylog.rs | web-wasm keylog.rs | HAVE (0.23.0) |
| Kernel RFC 9421 signer | kernel wire.rs | web-wasm httpsig.rs (0.24.0) | HAVE, vectors equal the server |
| Browser vault | DeskVault 55, desk_vault.ts 81, desk_vault_pure 47 | FounderVault 64, vault_api 105, vault_pure 54 | HAVE |
| Browser key log | DeskKeyLog 39, desk_keylog_pure | FounderKeyLog, keylog_api, keylog_pure | HAVE |
| Browser security health | DeskSecurity 54, desk_security_pure 44 | none | MISSING |
| Browser heartbeat (pipeline card, top-bar dot) | DeskCommandBar + DeskPipeline | none | MISSING |

## C. Live proof today (my Chrome, 4:08 and 4:09)
- Founder page loads the new web build index-Camd45Zv (his install ran), kernel 0.24.0 served, sha equal, and the cards Company keys, Security key vault, Lost keys: recovery all render.
- My own browser session answered "Session expired, sign in again" for the vault state, so I could not look at the vault card with a live signed-in door (I cannot sign in for him). The recovery card says "status is not available right now": E207 is not in his database (his sql-run failed).
- Frame (border, radius, padding) computed live: 0.8 px solid, 14 px radius, 14 px padding on both Security boxes: the CSS-file fix WORKS on his server.
- Nothing was deleted: 205 commits, the only deleted files are 2 INSTALL-PENDING.txt, the old kernel 0.21.0 wasm, a Desk README and old hashed dist bundles.

## D. What is missing in total (the real list)
1. Security health of the Desk -> founder version (server security.rs + door, browser card, pure file, tests). 3 files.
2. WKD route (wkd.rs 278 lines) after his Caddy paste. 1 file.
3. Heartbeat: probes for tls, mail, clamav, ledger; browser pipeline card + top-bar dot; kernel-verified frame; HEARTBEAT MATCH gate. 
4. E207 failure reason (his paste), then E208.
5. His hands: two passkeys on the founder domain, make key, publish.

## E. DEEP SQL AUDIT (his 1 Dec 04:13 order: "SQL kyon aaye hain, saray SQL match karo Admin Desk ke Security phase se")
Method: every CREATE FUNCTION / TABLE / TRIGGER / INDEX / POLICY name of Desk AD35, AD45..AD51 extracted from the files, compared with the founder E203..E207 objects (rename rules of docs/cursor-work/server/carbon-copy.py), then the refusal words of the vault doors compared.
| Desk file | Objects | Founder file | Result |
|---|---|---|---|
| AD45, AD46, AD47 (key log, signed head, PQ half) | 25, 5, 15 | E204 (generated by the copy system) | ALL objects present, 0 missing |
| AD48 (no private key in the key log) | 6 | E205 (copy system) | ALL present, 0 missing |
| AD51 (publish behind a touch) | 9 | E206 (copy system) | ALL present, 0 missing |
| AD49 (vault table, wraps, tickets) | 21 | E203, NOT a copy: hand written with founder names (fvault, fvault_wrap, fvault_ticket, fvault_seal, fvault_two, fvault_get, fvault_state, fvault_audit) | all 8 vault doors have a founder twin; the names differ (key_vault_* -> fvault_*) |
| AD50 (passkey challenge + touch gate) | 20 | E203 (fvault_challenge, fvault_touch, fvault_take_touch, fvault_take_challenge, fvault_passkey_*) | all present under founder names |
| AD35 (925 lines) | 70 | E204 holds ONLY the Merkle block (lines 427..522) | the rest of AD35 is DESK-ONLY by design: company identifiers (T4i), ledger checkpoints (T4h), registry shapes, naming law. These are not security vault; the founder has its own audit chain (founder_audit_verify). |
Rule words: Desk-only refusal words are address, restricted, no_such_address, not_restricted, owner, not_owner, desk_app, agent = the Desk's staff and mailbox model; the founder is one owner, so they do not apply. Founder-only: unknown_credential, no_fresh_touch, locked, not_founder, secret_key, armored, bad_cert.
Same rules on both sides (checked in the text): two different passkeys needed (needs_two_credentials, duplicate_credential), 60 s tickets, max 5 tickets, counter_back refusal, append-only forced RLS, magic AXV1, 12 byte IV, 96 hex wrapped key.
Binding of the vault to the public certificate: Desk refuses a vault whose cert is not the ACTIVE published key (no_matching_key; Desk publishes first). Founder runs the other order (seal first, then publish): E206 publish refuses a key log entry with no vault cert, and the orphan audit lists any key log entry without a vault (E206 line 87; Desk AD51 line 78 is the same check). Equivalent binding, opposite order, by design.
Why the SQL files exist: E203 = vault + passkey gate (the Desk twin AD49 + AD50), E204..E206 = key log (AD35 Merkle + AD45..AD48 + AD51), E207 = recovery (NOT in the Desk: his 72 hour time lock order), E208 = heartbeat (Desk twin AD03).
OPEN from this audit (no SQL file at all on the founder side): the Desk security health score (a read door over passkeys, two keys each, device bound keys, open recoveries, break glass) = the Desk's security.rs reads it; the founder has no SQL door for it yet.
