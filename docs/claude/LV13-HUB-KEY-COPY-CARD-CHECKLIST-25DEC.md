# LV-13 HUB KEY COPY CARD: CHECKLIST AND THE BITCOIN BENCHMARK (25 Dec 2026)

SIDE: AWAM database, the card lives in the Hub (Resolution Hub > Security Vault). Phase: P7 K11.1, loophole line LV-13. Road WebTransport primary, HTTP/3 fallback; engine Rust + Tokio + Axum.

## His words (25 Dec 2026 21:52 PKT, copied word for word)
"HUB KA DEMO LV-13 BANAO JO DUNIYA KA SAB SE ADVANCE HO YEH CLAIM NAHI HAI YEH HONA CHAIYE HAIN HUB KE SIDE BAR MAIN SECUIRTY VAULT MAIN JAYE GA PEHLE KA UI BANA HUWA HAI SIRF EK AUR BANYE GA AUR YEH WEBSEARCH SE BANAO MUJHE CRPTYO BITCOIN SE AGAY LEKE JANA TECHNOLOGY SECUITYY YEH GATES KO BATAO AUR EK YEH BHI KERO KE LOOPHOLE AUTOFIX HOGA GATES KO YEH HARD KERO GATES KO BATAO KE BENCHMARK HAI KE CRPTY BITCION SE ANEXOMAIL KO AGAY LEKE JANA HAI"

## The rule the gate holds (check LV13 BITCOIN BENCHMARK)
1. This file keeps his words and every benchmark row B-1..B-12; a row is never dropped (ids only grow).
2. Every row names its source (a page that was opened and read) and a state: LIVE, LV14 or LV13.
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
| B-11 | Independent witness of the record | Bitcoin consensus witnesses coin moves only. | https://www.github.com/C2SP/C2SP/blob/main/tlog-cosignature.md | Ledger heads cosigned by the existing Storage Box witness (b) in the Hub card. | LV13 | founder-web/src/desk/DeskKeyCopy.tsx :: witness |
| B-12 | Card answer signed, checked by the browser kernel | Not applicable. | https://www.rfc-editor.org/rfc/rfc9591.html | The card checks both signatures (Ed25519 AND ML-DSA-65) and both hashes before it draws; a failed check shows Data unavailable. | LV13 | founder-web/src/desk/DeskKeyCopy.tsx :: verifyAnswer |

## Research, honest count
He asked for 100 websites. Done in this step: 10 searches (about 100 result links seen) and 9 pages opened and read: Cointelegraph BIP-360, RFC 10033, IETF keytrans architecture 13, C2SP tlog-cosignature, Cointelegraph UK seed theft, RFC 9591 FROST, bips.dev BIP-345, Cobo proof of reserves flaws, pq.ethereum.org. Earlier pages of the same phase (Supabase Vault docs, Supabase KB, AWS key commitment, IETF SAFE draft, Supabase Network Restrictions, Hetzner Storage Box) count toward the benchmark too. Not 100 pages read; the gate does not accept a row without a read source.

## Demo
docs/claude/anexomail-command-center/admin-desk/demo/HUB-KEY-COPY-CARD-DEMO-25DEC.html (private artifact). Nothing built in the Hub until his haan (UI law).

## Card lines for the code step (planned, gate ids added WITH the code)
LV13-1 the box inside Security Vault after the existing boxes; LV13-2 status headline from the closed outcome list; LV13-3 the three places with plain reasons; LV13-4 clocks, read budget, hold; LV13-5 the 17 signals with runbooks, on ones first; LV13-6 alert history 30 days; LV13-7 look back (cp.attach_vault_as_of); LV13-8 check both fingerprints in the browser; LV13-9 the benchmark panel read from this file; LV13-10 the answer signed Ed25519 AND ML-DSA-65 and checked by the kernel (B-12); LV13-11 witness b cosignature of the ledger head (B-11); LV13-12 390 / 820 / 1200+.
