# LV-13 HUB KEY COPY CARD: CHECKLIST AND THE BITCOIN BENCHMARK (25 Dec 2026)

SIDE: AWAM database, the card lives in the Hub (Resolution Hub > Security Vault). Phase: P7 K11.1, loophole line LV-13. Road WebTransport primary, HTTP/3 fallback; engine Rust + Tokio + Axum.

## His words (25 Dec 2026 21:52 PKT, copied word for word)
"HUB KA DEMO LV-13 BANAO JO DUNIYA KA SAB SE ADVANCE HO YEH CLAIM NAHI HAI YEH HONA CHAIYE HAIN HUB KE SIDE BAR MAIN SECUIRTY VAULT MAIN JAYE GA PEHLE KA UI BANA HUWA HAI SIRF EK AUR BANYE GA AUR YEH WEBSEARCH SE BANAO MUJHE CRPTYO BITCOIN SE AGAY LEKE JANA TECHNOLOGY SECUITYY YEH GATES KO BATAO AUR EK YEH BHI KERO KE LOOPHOLE AUTOFIX HOGA GATES KO YEH HARD KERO GATES KO BATAO KE BENCHMARK HAI KE CRPTY BITCION SE ANEXOMAIL KO AGAY LEKE JANA HAI"

## The rule the gate holds (check LV13 BITCOIN BENCHMARK)
1. This file keeps his words and every benchmark row listed in docs/claude/state/LV13-BENCH-IDS.json; a row is never dropped (ids only grow).
2. Every row names its source (a page that was opened and read) and a state: LIVE, LV14 or LV13. In this file LIVE means IN CODE NOW (the needle is in its file); on the screen the word Live is decided by the database probe of AD85 at every answer, never typed.
3. A row marked LIVE must have its needle found in its code file NOW. If the code loses it, the commit is refused: the card may never say Live for something the code does not do (his word: "yeh claim nahi hoga yeh sach hoga").
4. No record may call LV-13 GREEN while a row is LV13; LV-13 is GREEN only after the card is code, installed and seen live.
5. The Security Vault keeps its existing boxes untouched; LV-13 adds ONE box (UI law, Hub freeze: the card file is new; any frozen file it touches needs his unfreeze line).

## Benchmark: Anexomail key copy against Bitcoin key custody
| # | What | Bitcoin today | Source | Anexomail key copy | State | Code needle |
|---|---|---|---|---|---|---|
| B-1 | One secret is a single point of failure | A seed phrase in one place moves the funds on any device. | https://cointelegraph.com/explained/uk-bitcoin-theft-seed-phrase-leak | Three places: server key, sealed copy on the Storage Box, lock key in Supabase Vault. No one place opens the key alone. | LIVE | docs/cursor-work/sql/E281_attach_vault_copy.sql :: lock_ref |
| B-2 | Post-quantum signatures | ECDSA and Schnorr only; BIP-360 adds no post-quantum signature. | https://cointelegraph.com/learn/bitcoin-s-quantum-upgrade-path-what-bip-360-changes-and-what-it-does-not | The engine machine proves itself with HMAC-SHA512 and the copy is bound by an HMAC-SHA512 commitment: hash-based, no curve for a quantum computer to break. | LIVE | docs/cursor-work/sql/E281_attach_vault_copy.sql :: hmac( |
| B-3 | Delay and cancel after a key compromise | OP_VAULT (BIP-345) gives a delay and a recovery path, but its status is Closed; not on Bitcoin. | https://bips.dev/345/ | A new engine machine waits 30 minutes and the Hub is told at once; a second machine is refused while the first still proves itself. | LIVE | docs/cursor-work/sql/E281_attach_vault_copy.sql :: hold_minutes |
| B-4 | Wrong-key attack on the copy | Not applicable: a seed restores whatever it encodes. | https://www.rfc-editor.org/rfc/rfc10033.html | HMAC-SHA512 key commitment: a lock key that does not commit to this copy is refused before use. | LIVE | docs/cursor-work/sql/E281_attach_vault_copy.sql :: commit |
| B-5 | Every key event on a tamper-evident record | The chain records coin moves, not who read or copied a key. | https://www.ietf.org/archive/id/draft-ietf-keytrans-architecture-13.html | Every enroll, read, check and test is a line chained by SHA-256 AND SHA-512, checked by the database when written. | LIVE | docs/cursor-work/sql/E281_attach_vault_copy.sql :: prev512 |
| B-6 | Read budget | No limit on how often a seed is used once known. | https://cointelegraph.com/explained/uk-bitcoin-theft-seed-phrase-leak | At most 12 lock key reads in 24 hours; more are refused and open a critical alert. | LIVE | docs/cursor-work/sql/E281_attach_vault_copy.sql :: reads.limit |
| B-7 | Snapshot proof versus continuous proof | Merkle proof of reserves is a point-in-time snapshot. | https://www.cobo.com/post/flaws-of-merkle-tree-proof-of-reserves-and-thoughts-on-improvement | Daily hash check of the copy and a monthly full open test in memory. | LV14 | server/rust/attvault_core.rs :: daily_check |
| B-8 | Backups tested by real recovery | Many seed backups are never test-restored; RFC 10033 asks for practice recovery. | https://www.rfc-editor.org/rfc/rfc10033.html | Monthly open test result recorded; a late test opens an alert. | LV14 | server/rust/attvault_core.rs :: monthly_test |
| B-9 | Owner sees state without holding a secret | The owner must hold the seed to know it is safe. | https://www.ietf.org/archive/id/draft-ietf-keytrans-architecture-13.html | The Hub reads counts and states only, through a read-only door that can never write; the answer carries its SHA-256 and SHA-512. | LIVE | docs/claude/anexomail-command-center/admin-desk/sql/AD84.sql :: provolatile |
| B-10 | Look back at an earlier state | A block explorer shows coins at a block, not key custody. | https://www.github.com/C2SP/C2SP/blob/main/tlog-cosignature.md | AS OF a past time, rebuilt from the append-only ledger and alert times, up to 400 days. | LIVE | docs/claude/anexomail-command-center/admin-desk/sql/AD84.sql :: cp.attach_vault_as_of |
| B-11 | Independent witness of the record | Bitcoin consensus witnesses coin moves only. | https://www.github.com/C2SP/C2SP/blob/main/tlog-cosignature.md | Ledger heads cosigned by the existing Storage Box witness (b) in the Hub card. | LV14 | server/rust/attvault_core.rs :: witness |
| B-12 | Card answer signed, checked by the browser kernel | Not applicable. | https://www.rfc-editor.org/rfc/rfc9591.html | The card checks both signatures (Ed25519 AND ML-DSA-65) and both hashes before it draws; a failed check shows Data unavailable. | LIVE | founder-web/src/desk/DeskKeyCopy.tsx :: const verifyAnswer = deskKeyCopy |
| B-13 | Key made from a checked random source | A 2021 firmware change left Coldcard seeds with about 40 bits of randomness; coins were swept in 2026. | https://www.kucoin.com/blog/coldcard-seed-generation-flaw-bitcoin-security?lang=en_US | The engine makes the vault key from the operating system's random source and refuses to start if that source fails; no silent fallback. | LV14 | server/rust/attvault_core.rs :: getrandom |
| B-14 | Old copy removed only after the new one is proven | A seed backup is replaced by hand; nothing stops deleting the only good copy (cloud vaults add soft delete for this). | https://learn.microsoft.com/en-us/azure/key-vault/general/key-vault-recovery | The old Vault secret is retired only after the new sealed copy is proven by the database itself. | LIVE | docs/cursor-work/sql/E281_attach_vault_copy.sql :: retired_at |
| B-15 | Owner told at once of an unexpected key event | A stolen seed is used silently; the owner learns only when coins move. | https://blog.trailofbits.com/2025/12/12/catching-malicious-package-releases-using-a-transparency-log/ | A new engine machine, a refused proof and every lock key read open a Hub alert at once. | LIVE | docs/cursor-work/sql/E281_attach_vault_copy.sql :: machine.enrolled |
| B-16 | Planned key renewal | A Bitcoin key has no renewal; moving coins to a new key is manual. | https://docs.aws.amazon.com/kms/latest/developerguide//rotate-keys.html | The lock key is renewed every 180 days; the old one stays until the new copy is proven. | LIVE | docs/cursor-work/sql/E281_attach_vault_copy.sql :: rotate_days |
| B-17 | Do not trust only what one screen shows | Bybit lost about 1.5 billion dollars in 2025 because signers trusted a changed web screen. | https://www.nccgroup.com/research/in-depth-technical-analysis-of-the-bybit-hack/ | The card shows the ledger head number; the signed alert mail and witness b carry the same number, so a changed screen is caught on a second channel. | LIVE | founder-web/src/desk/DeskKeyCopy.tsx :: secondChannel(c.checkpoint) |
| B-18 | Ready for the 2035 quantum deadline | Bitcoin signs only with ECDSA and Schnorr, which NIST will not allow after 2035. | https://securityboulevard.com/2026/10/nist-finalizes-timeline-to-phase-out-quantum-vulnerable-cryptography/ | Every card answer signed by Ed25519 AND ML-DSA-65 together (hybrid, as Signal and Apple do), checked by the browser kernel. | LIVE | docs/claude/anexomail-command-center/admin-desk/kernel/src/keycopy.rs :: if !verify_pq(&qk, &msg, &pq) { return no("signature_ml_dsa_65"); } |
| B-19 | Proof that the record only grew | The chain is append-only for coin moves; who read or copied a key is not on it. | https://www.github.com/C2SP/C2SP/blob/main/tlog-cosignature.md | This browser keeps the last ledger head it saw and asks for an RFC 9162 proof that today's ledger starts with it; a shorter or rewritten ledger is refused. | LIVE | docs/claude/anexomail-command-center/admin-desk/kernel/src/keycopy.rs :: Err("record_rewritten") |

## Research, honest count (his 21:59 word: "50 WEBSITES DEKHO")
50 pages opened and read in the LV-13 steps of 25 Dec 21:52 and 21:59 (about 20 searches). Two pages could not be read: github.com/meta/akd (the fetch service's own visit limit, tried twice) and the Kraken proof of reserves post (site error); both are left out of the count.
1 cointelegraph BIP-360; 2 RFC 10033; 3 IETF keytrans architecture 13; 4 C2SP tlog-cosignature; 5 cointelegraph UK seed theft; 6 RFC 9591 FROST; 7 bips.dev BIP-345; 8 Cobo proof of reserves flaws; 9 pq.ethereum.org;
10 Matthew Green on Signal SVR; 11 Meta HSM backup key vault 2026; 12 Apple iCloud Keychain recovery; 13 HashiCorp Vault seal; 14 AWS KMS rotation; 15 Azure Key Vault recovery; 16 NCC Group Bybit analysis; 17 Trezor Shamir backup; 18 WhatsApp key transparency; 19 Apple iMessage PQ3;
20 USENIX OSDI 24 SVR3; 21 Check Point Bybit; 22 Bitkey seedless; 23 KuCoin Coldcard seed flaw; 24 Bitcoin Optech vaults; 25 MIT DCI vault comparison; 26 ethereum.org future-proofing; 27 HashiCorp seal best practices; 28 AWS key rotation guidance; 29 IETF checkpointed local log; 30 cointelegraph proof of reserves alone;
31 Sigstore logging overview; 32 Chrome DBSC; 33 Yubico PRF guide; 34 The Block Chainalysis 2025; 35 Signal SPQR; 36 NIST IR 8547 final timeline; 37 Trail of Bits transparency log monitoring; 38 Cobo Bybit multisig; 39 Trezor multi-share backup;
40 Bitwarden PRF; 41 Google cookie theft and device binding; 42 Quarkslab SPQR review; 43 The Record 2025 theft; 44 CACM Bybit; 45 Schneier on SPQR; 46 Azure soft delete; 47 Trezor SLIP-39 firmware; 48 BankInfoSecurity 2025 concentration; 49 Meta Messenger key transparency; 50 Curvegrid Bybit.
What they changed in the demo: B-13 (randomness, Coldcard), B-14 (old copy kept until the new is proven, Azure purge protection), B-15 (owner told at once, Trail of Bits), B-16 (planned renewal, AWS KMS), B-17 (second channel, Bybit), B-18 (2035 deadline, NIST IR 8547; hybrid like Signal SPQR and Apple PQ3), the Honest limits box (HashiCorp auto-unseal dependency, SVR3 spread across providers).

## Demo
docs/claude/anexomail-command-center/admin-desk/demo/HUB-KEY-COPY-CARD-DEMO-25DEC.html (private artifact, v2 on the Hub's own colours, boxes and sidebar); v1 kept word for word in HUB-KEY-COPY-CARD-DEMO-V1-PRESERVE-25DEC.html. Nothing built in the Hub until his haan (UI law).

## Card lines for the code step (planned, gate ids added WITH the code)
LV13-1 the box inside Security Vault after the existing boxes; LV13-2 status headline from the closed outcome list; LV13-3 the three places with plain reasons; LV13-4 clocks, read budget, hold; LV13-5 the 17 signals with runbooks, on ones first; LV13-6 alert history 30 days; LV13-7 look back (cp.attach_vault_as_of); LV13-8 check both fingerprints in the browser; LV13-9 the benchmark panel read from this file; LV13-10 the answer signed Ed25519 AND ML-DSA-65 and checked by the kernel (B-12); LV13-11 witness b cosignature of the ledger head (B-11); LV13-12 390 / 820 / 1200+; LV13-13 the Honest limits box; LV13-14 the second-channel head number (B-17); LV13-15 benchmark filter.


## 26 Dec 2026: demo v2 APPROVED, real code (his 00:24, 00:32, 00:36 and 00:49 words, copied word for word)
"MERI HAAN HAI V2 APROVED HAI, KOI MASLA YA LOOPHOLE HO TOH AUTOXFIX KERNA HAI YEH RULE GATE KO BATAO, YEH V2 KE SARAY CODES EK EK WORD EK EK DOT EK EK LINE GATES KO DO AUR GATES KO SUPER STARICT KERO RULE 52 MAN ADD KERO JO BHI NEW TECHNOLOGY ADD KERO"
"YEH GATES KO BOLO KE CODES MATCH KERNA LAZMI QANOON HAI. DEMO V2 MATCH KERNA CODES LAZMI HAI."
"SQL AD84 SE NAYA SQL LIKHO JO JODO AUR ESERIES WALA BHI CONNECT HOGA SQL AUR AD85NEW SQL LIKHO 1000+LINES ... YEH MUJHE CODES MAIN CHAIYE HAIN ... FOOTER TECHNOLOGY SE GATES MATCH KERAY GA"
"EK EK CODE JO BOLA THA USE KO LOOPHOLE DEKHO CODES MAIN DEKHO KOI MASLA HAI, GATES SE VERIFICATION KERWAO ... LOOPHOLE AUTOFIX KERO"

Approved demo kept word for word: docs/claude/anexomail-command-center/admin-desk/demo/HUB-KEY-COPY-CARD-DEMO-V2-APPROVED-PRESERVE-26DEC.html (its SHA-256 is in docs/claude/state/LV13-DEMO-V2-LINES.json; the gate refuses a changed file).

### The rule the gate holds (check LV13 DEMO V2 MATCH, in GATE FOREVER)
1. DEMO MATCH IS LAW: every visible line of the approved demo (177 lines in docs/claude/state/LV13-DEMO-V2-LINES.json) must stand in the real code (desk_keycopy_pure.ts, DeskKeyCopy.tsx, AD85.sql) word for word. Ten lines are named exceptions, each with its plain reason (demo-only Preview states, the NEW tag, and three sentences the demo said too early: file mode 0600, witness b and the alert mail before LV-14). An exception without a reason, a line dropped from the list, or a changed demo file refuses the commit.
2. FOOTER MATCH IS LAW: the 15 footer lines the card stands on (docs/claude/state/LV13-FOOTER-CODE.json) must each be (a) in SiteFooter.tsx, (b) a row of cp.key_copy_footer85 in AD85.sql, (c) found as real code in the named file now.
3. NO SAMPLE DATA: the card file may not contain Preview, STATES, Math.random or a typed number of the demo; it draws only the kernel-verified answer.
4. AUTOFIX LAW: a record of this card must carry LOOPHOLES with a count found and fixed; an open one needs HIS WORD NEEDED with a plain reason.
5. LV-13 is GREEN only after his SQL and WEB install pastes and Claude's live look; the line "LV-13 INSTALLED: no" below is changed to yes only with that proof, and no record may call LV-13 GREEN while it says no.

LV-13 INSTALLED: yes
LV-13 LIVE LOOK: FAILED 26 Dec 2026 01:4x PKT (vault opened by his passkey, the card drew only "Data unavailable": answered_at failed the 999,999,999 cap). Fix in code 02:0x; LV-13 LIVE LOOK: PASSED 26 Dec 2026 02:2x PKT (fix installed, bundle desk-Dg90HwQ0.js; the whole card drawn after his passkey unlock; fingerprints match, tamper caught, 19 benchmark rows, look back drawn).
PROOF (26 Dec 2026 01:2x PKT): his Hub SQL paste PROOF key copy card (AD85): cp.key_copy_card in the awam database, CHECK 20 of 20 true; AD84 18 of 18, AD83 10 of 10, every old awam proof true; Control Plane restarted on the fresh read-only login. His Hub WEB paste: build 67868d899, PROOF binary SAME (0c52c95d6abc), PROOF page SAME (desk-C74M4sbT.js), PROOF kernel SAME (wasm e13e24d4a27a). Claude's live look in his own new tab (closed after): /dashboard/security opens, served bundle desk-C74M4sbT.js carries the card (Attachment key copy, /desk/v1/vault/keycopy, record_shrank, record_rewritten, the browser head key), the door refuses an unsigned call (400 unsigned_request), no sideways scroll. HONEST: the inside of the card was not drawn for Claude, because the vault opens only with his passkey touch and Claude never uses a passkey. His word: "YEH HISA GREEN HAI".

### Card lines in code (gate ids BL-HUB-KEYCOPY-n in TECH-LAW-GATE.json)
| # | Line | Where in code |
|---|---|---|
| LV13-1 | One new box after the existing boxes, inside the passkey lock | founder-web/src/desk/DeskCards.tsx (one mount), DeskKeyCopy.tsx |
| LV13-2 | Status headline from the closed outcome list | desk_keycopy_pure.ts WORD, reasonLine |
| LV13-3 | Three places with plain reasons, only what the database knows | desk_keycopy_pure.ts places |
| LV13-4 | Clocks, read budget, hold | desk_keycopy_pure.ts tiles |
| LV13-5 | 17 signals with runbooks, the ones that are on first | desk_keycopy_pure.ts SIGNALS, signalList |
| LV13-6 | Alerts of 30 days | parseCard days, AD84 cp.attach_vault_alerts through AD85 |
| LV13-7 | Look back with the ledger head of that day, PKT | AD85 cp.key_copy_past, LookBack |
| LV13-8 | Both fingerprints worked out in the browser kernel, Change one letter | kernel key_copy_fingerprints, CheckIt |
| LV13-9 | Benchmark B-1..B-19 as database rows with live probes | AD85 cp.key_copy_bench85, cp.key_copy_probe85 |
| LV13-10 | Honest limits | desk_keycopy_pure.ts LIMITS |
| LV13-11 | Answer signed Ed25519 AND ML-DSA-65 over the same bytes | server/src/keycopy.rs seal, kernel/src/keycopy.rs view |
| LV13-12 | Owner only, vault open, HMAC-SHA-512 path | server/src/keycopy.rs read (vault_gate::require_open) |
| LV13-13 | Second channel: number and mark on the server look line | AD85 cp.key_copy_look85, attach-vault-look.sh |
| LV13-14 | Control Plane door, own audience, one use, HTTP/3 | control-plane/src/keycopy.rs |
| LV13-15 | No sample data; a refused answer shows nothing | DeskKeyCopy.tsx, parseCard |
| LV13-16 | NEW: the record may only grow (RFC 9162 consistency proof checked in the browser) | AD85 cp.key_copy_consistency85, kernel grew() |
| LV13-17 | NEW: anchors, the ledger head written at every install and worked out again for ever | AD85 cp.key_copy_anchor_breaks85 |
| LV13-18 | NEW: footer match as data | AD85 cp.key_copy_footer85 |

### Loopholes found while building (all fixed in this step)
1. AD84 alone could not see a ledger written again from line 1 with right hashes (proven on a scratch database: AD84 said ok). Fixed: RFC 9162 growth proof checked by the browser kernel, and install anchors in AD85.
2. The demo showed "Present, file 0600": the database cannot know a file mode. The card says only what the database knows.
3. The demo said the signed alert mail and witness b carry the head number: neither exists before LV-14. The second channel is now the look line on his server (reads the database directly).
4. The demo's Today (live) state showed 1 open alert (copy.missing) while his database answered 0: the real card has no typed state at all.
5. A benchmark row could be typed Live. Fixed: the state is worked out by a probe at every answer; a row that should be live and is not is drawn "Not true now" and counted as drift.
6. The card answer could have been parsed and written again on the way (changing its bytes). Fixed: the database text travels as one string through the Control Plane and the Hub; three layers work out both hashes of the same bytes.
7. Honest limit that stays: a browser that never saw the card before has no older head to compare; the install anchors cover the time since the AD85 install, and the cosigned heads of witness b come with LV-14.


## 26 Dec 2026 02:3x PKT: his word on the card words and the rescale rule
His words (02:30): "BACKNED KA KUCH BH TEXT BANNED HAI TUJHE MALLOM NAHI HAI REMOVE KERO. NO MOCK DATA KA RULE READ KERO. STROAGE BOX KE SAATH CONNECT KERO JAB BHI STORAGE BOX HETZNER RESALE KERNA HO TOH HUB MERA USE KO AUTO ACCEPT KARAY SAMJHAY YEHI HETZNER PE BHI HAI KAL KO MERE PASS USER ZEDIA AYA TOH MAIN STORAGE BOX AUR SERVER KO RESCALE KER SAKTA HOON. TEENO MAIN SQL EK LIKHO OLD SQL SE CONNECT KERO ... DUNIYA KI ADVANCE SQL LIKHO 400+LINES KI ABHI KE ABHI." (02:36) "WEB SEARCH ADD KERO ... GATES KO LIST DO, EK EK WORD GATS KO DO." (02:41) "CODES REVIEW KERO DETAIL MAIN KOI BHI LOOPHOLE MILE AUTOFIX KERO".

| Line | What | Code | Gate id |
|---|---|---|---|
| PL-1 | No backend word on the card screen (vendor, product, table, algorithm, RFC, phase names) | desk_keycopy_pure.ts BACKEND_WORDS, plain(), PLAIN_BENCH | BL-HUB-RESCALE-9 |
| PL-2 | The screen test draws the real card and refuses every backend word | desk_keycopy_screen.test.tsx | BL-HUB-RESCALE-10 |
| PL-3 | No mock alarms: only signals that are on now are listed; the 17 watched things sit under What we watch | DeskKeyCopy.tsx | BL-HUB-RESCALE-11 |
| PL-4 | Benchmark rows in plain words on the screen; the sealed rows and their sources are unchanged | DeskKeyCopy.tsx benchShown | BL-HUB-RESCALE-12 |
| PL-5 | The raw answer text (database words) is no longer shown on the card | DeskKeyCopy.tsx | (test: demo word "See the answer body" refused) |
| RS-1 | A swap of server or backup storage is never a rescale: held apart, critical | AD86 rescale86_rule | BL-HUB-RESCALE-1 |
| RS-2 | A smaller server disk cannot be (the provider only allows equal or larger, R1): held, critical | AD86 | BL-HUB-RESCALE-2 |
| RS-3 | A bigger server or backup storage of the same identity is accepted by itself | AD86 rescale86_kind | BL-HUB-RESCALE-3 |
| RS-4 | After a rescale the Hub shows when the usable space is still the old size (partition grown by hand, R1) | AD86 rescale86_state | BL-HUB-RESCALE-4 |
| RS-5 | Every size line chained by SHA-256 AND SHA-512 and checked as it is written; walls ENABLE ALWAYS | AD86 | BL-HUB-RESCALE-5 |
| RS-6 | Only the engine reports a size, only the Hub reads; identities only as SHA-256, never an IP or a sub-account (R4) | AD86 | BL-HUB-RESCALE-6 |
| RS-7 | CHECK file, 19 rows | AD86-check.sql | BL-HUB-RESCALE-7 |
| RS-8 | The Hub SQL line runs AD86 and prints its proof | awam-sql.sh | BL-HUB-RESCALE-8 |
| RS-9 | The size lines are SENT by the engine half (LV-14); the card line that shows them needs its signed door through the Control Plane | planned with LV-14 | open |

Research read for AD86 (7 pages): docs.hetzner.com/cloud/servers/faq, docs.ansible.com hetzner.hcloud server module, docs.hetzner.com/storage/storage-box/faq/faq, docs.hetzner.com/storage/storage-box/general, csf.tools NIST 800-53 CM, csf.tools CM-3, tenable.com CM-8(3).
