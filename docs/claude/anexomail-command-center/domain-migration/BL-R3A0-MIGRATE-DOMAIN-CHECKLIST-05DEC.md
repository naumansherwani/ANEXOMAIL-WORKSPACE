# BL-R3A0-MIGRATE DOMAIN (SIDE: ADMIN DESK (RESOLUTION HUB), nickname in chat: HUB)

Folder made by his word (5 Dec 2026): "DOMAIN MIGRATION KA FOLDER BAANAO ... ANEXOMAIL COMMAND CENTER KE ANDAR". Phase name by his word: BL-R3A0-MIGRATE DOMAIN (gate key BL-R3A0-MIGRATE).

## His decisions (STANDING, never ask again)
- New host name: commandcenteros.anexomail.com, FULL AND FINAL.
- T3 is inside this phase. DNS = Option 1 (his own Rust DNS, founder-dns), built FUTURISTIC and FUTURE-PROOF (he will not do this twice).
- Nickname in chat: HUB.

## Web search (written at once, read from the pages)
1. web.dev, Related Origin Requests: a passkey is bound to its RP ID; ROR lets other origins use the OLD RP ID only while the old domain keeps serving /.well-known/webauthn forever; Chrome and Safari support it, Firefox does not (Jan 2026); max 5 labels. DECISION: NOT used. A future-proof move gives the Hub its OWN new RP ID (commandcenteros.anexomail.com) and his keys are enrolled again once, through a signed one-time transfer from the old name, so the old name is never needed for sign-in again.
2. Google Search Central, How to move a site: permanent server-side 301/308 redirects straight to the final URL, no chains, keep them at least one year; valid certificate on the new name before go-live; test, then monitor logs. DECISION: the old name answers only 308 (keeps the method of a POST) to the same path on the new name; how long it stays = his word (advice: at least one year). Search steps (sitemap, Change of Address) do not apply: the Hub is private.
3. RFC 9460 (HTTPS record), already used for the founder host on 13 Nov (KP1b): HTTPS 1 . alpn=h3 lets Chrome use HTTP/3 from the very first request.

## Checklist (each line becomes REAL code; gate ids BL-R3A0-MIGRATE-n are added WITH the code)
- MIG-1 One place per program holds the Hub host name (setting with a checked default), so a future name change is one line, not 77.
- MIG-2 Hub Rust host gate serves commandcenteros.anexomail.com; the old name gets ONLY a 308 redirect to the same path on the new name, nothing else.
- MIG-3 Passkey RP ID and expected origin = the new name (passkey.rs).
- MIG-4 Key transfer: while signed in on the old name with a fresh hardware touch, the Chairman gets a signed one-time transfer (10 minutes, single use, bound to his account) to enrol his key on the new name; recorded append-only, hash-chained; no other way exists.
- MIG-5 DBSC session binding on the new name (dbsc.rs); old sessions end.
- MIG-6 WebTransport and datagram pulse URL on the new name (wt.rs, h3.rs, desk_stream.ts).
- MIG-7 Web Key Directory and ledger control plane names (wkd.rs, ledger_cp.rs).
- MIG-8 Hub kernel keylog.rs name, kernel rebuilt, new pin.
- MIG-9 React Hub files (desk_pure.ts, desk_vault_pure.ts) and vite.desk.config.ts.
- MIG-10 The 8 install scripts read the name from one place.
- MIG-11 NEW SQL AD61 (schema-first on AD01, AD02, AD35, AD45, AD50; old files never edited): the stored host name moves append-only with history (as-of), the key-transfer record table (forced RLS, append-only, SHA-256 hash chain, one-time, expiry), selftest, CHECK file.
- MIG-12 quic-steer host list carries the new name (old name kept while the redirect lives), re-signed Ed25519 AND ML-DSA-65.
- MIG-13 Caddy block for the new name, new certificate, Alt-Svc h3=":443".
- MIG-14 Founder bridge setting: the Hub address = the new name (network pin unchanged: same server).
- MIG-15 RFC 9421 bridge signatures: checked that the covered @authority (if covered) uses the new name on both sides.
- MIG-16 T3 FUTURE-PROOF DNS: founder-dns serves MANY zones from a zone folder (one settings file per zone, checked at start, a bad file refuses to start); the Hub zone file holds only the name and the server addresses (no Hub code, key, table or door).
- MIG-17 T3 records for the new name: A, AAAA, HTTPS 1 . alpn=h3 (RFC 9460), SOA, NS, CAA (only the certificate issuer Caddy uses); authoritative only, unknown names REFUSED, never an open resolver.
- MIG-18 His hands at Namecheap: two NS records, host commandcenteros to ns1.anexomail.com and ns2.anexomail.com (as on 13 Nov); rollback = delete the two records.
- MIG-19 Rule 52 hybrid untouched: every Hub answer still signed Ed25519 AND ML-DSA-65, keys unchanged.
- MIG-20 Isolation: founder, Hub and awam never mixed; founder-dns gets only a zone file.
- MIG-21 Tests (Rule 75 WIRED TEST): cargo (Hub, founder-dns, quic-steer), bun desk tests, sim-twice AD61, read-only dig proof on his server, my live Chrome look: first request of a fresh tab is h3 on the new name.
- MIG-22 One-line rollback for each server step.

## Answer to his question: rename the admin-desk folder to resolution-hub?
Advice: NO, not inside this phase. The folder name is never seen by any customer or employee. Renaming it touches about 968 file paths, both fixed install lines, the gates, the mirror script and the server folder the installer reads; doing it together with the domain move would put two big risks in one install. If he wants it, it is a separate phase after this one, on his word (his 4 Dec decision dropped it).

5 Dec 2026 BL-R3A0-MIGRATE DOMAIN (SIDE: ADMIN DESK (RESOLUTION HUB), nickname HUB) HIS RULE (STANDING, in anger): EXISTING CODE NO TOUCH; ONLY THE DOMAIN IS MIGRATED, NOTHING ELSE; gate rules stay the same. Every code change of this phase is limited to the host name (old admindesk.anexomail.com to new commandcenteros.anexomail.com) and what the move strictly needs (308 redirect of the old name, new-name DNS zone, one-time key enrolment on the new name); no other feature, screen or text is changed. HIS ORDER ON ANSWERS (STANDING): short answers, only HIS steps and how to do them, no long story. HIS STEPS, IN ORDER: (1) nothing now, Claude writes and tests the code; (2) run the SQL line; (3) run the WEB line; (4) Namecheap Advanced DNS: two NS records, host commandcenteros, value ns1.anexomail.com and ns2.anexomail.com, TTL 1 min; (5) sign in on the old HUB, press the key transfer button, touch the key, open the link on the new name, touch the key again; (6) tell Claude, Claude looks live in Chrome. NOT GREEN, nothing coded. TECH-LAW CHECKED. RULE 52 COMBO: S=yes M=N/A L=yes.

5 Dec 2026 BL-R3A0-MIGRATE DOMAIN (SIDE: ADMIN DESK (RESOLUTION HUB), nickname HUB): HIS QUESTION: Namecheap NS record TTL Automatic instead of 1 min? ANSWER: YES, Automatic is fine (Namecheap Automatic is about 30 minutes); 1 min only made a rollback faster, nothing else depends on it. The two NS records (host commandcenteros to ns1.anexomail.com and ns2.anexomail.com) are added only at his step 4, after the SQL and WEB lines; nothing breaks if added early (the new name serves nothing yet). No code. NOT GREEN. TECH-LAW CHECKED. RULE 52 COMBO: S=yes M=N/A L=yes.

5 Dec 2026 BL-R3A0-MIGRATE DOMAIN (SIDE: ADMIN DESK (RESOLUTION HUB), nickname HUB): HIS QUESTION: where is the key transfer button on the old HUB? HONEST ANSWER: it does NOT exist yet; it is checklist line MIG-4 and is written in this phase. PLANNED PLACE: inside the Security Vault of the old HUB (sign in, open the Vault with his key touch, then a row Move to the new address with a button Start key transfer); it makes a one-time link (10 minutes) that opens on commandcenteros.anexomail.com where he touches his key once more. His step 5 comes only after the SQL line, WEB line and Namecheap records; Claude tells him the exact clicks at that time. No code. NOT GREEN. TECH-LAW CHECKED. RULE 52 COMBO: S=yes M=N/A L=yes.

5 Dec 2026 BL-R3A0-MIGRATE DOMAIN (SIDE: ADMIN DESK (RESOLUTION HUB), nickname HUB): HIS FACT: the two NS records are ALREADY ADDED at Namecheap by his hands, BEFORE step 4: Type NS, Host commandcenteros, Value ns1.anexomail.com and Type NS, Host commandcenteros, Value ns2.anexomail.com. Step 4 is therefore DONE early; nothing breaks (the new name serves nothing until founder-dns answers the new zone, MIG-16). HIS FACT: the key transfer button is NOT on the old HUB (true: MIG-4 not built; code search for the words Start key transfer finds nothing). HIS PHOTO + ORDER: in the HUB sidebar the group label RESTRICTED VAULT PERIMETER is cut at the scroll bar (not on one line); FIX it and send the install. FIXED (CSS only, founder-web/src/desk/DeskShell.tsx .dsk-grp margin 16px 10px 4px to 16px 0 4px 10px; size, letter-spacing .1em and colour unchanged): sandbox measure in the real rail layout: before 189 px text in 182 px (cut), after 189 px in 192 px (one line). TESTED: bun test src/desk 240 pass 0 fail (new test desk_grp_oneline.test.ts); npm run build:desk ok (bundle desk-CcO08SZy.js). WRITTEN + TESTED, NOT INSTALLED: his ONE Hub web install, then my live look. HIS STEPS LEFT: SQL line, WEB line (both after Claude codes MIG-1..22), then step 5 key transfer, then my live Chrome look. TECH-LAW CHECKED. RULE 52 COMBO: S=yes M=N/A L=yes.
