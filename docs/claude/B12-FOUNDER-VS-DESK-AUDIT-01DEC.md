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
