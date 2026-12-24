# P7.1 (P7 wave D): the file engine on Rust, the 11 Lovable files.ts doors

SIDE: AWAM (every package that has ANEXOChat files: chat_access E226). PHASE: P7.1 of the AWAM BLUEPRINT IMPLEMENTATION ORDER.
His word (25 Dec 2026 00:27 PKT): "P7.1 SHURU KERO CODES ... ONE GO MAIN P7.1 KO GREEN KERO. LOOPHOLE AUTO FIX KERO."

Spec: lovable-gold/awam/server/routes/files.ts (frozen, 11 routes; server/routes/files.ts is the same file, kept as the Bun fallback for
packages other than Max until his word retires it). The Rust twins existed in main.rs (seen live on 25 Dec 2026: file.state 200 for the Max
test account) but the endpoint map still said BUN-ONLY, and the old arms had loopholes. P7.1 = map corrected + a hardening module that owns the
ten JSON doors before the old arms.

| No. | Feature | Where in code | Gate id |
|---|---|---|---|
| FILES-1 | Ten file.* doors owned by one Rust module before the old chat arm | server/rust/filex_core.rs PROCS, filex_glue.rs owns | BL-AWAM-FILES-1 |
| FILES-2 | Every id (transfer, file, version, conversation) must be a canonical UUID before SQL (an empty id gave HTTP 500 with the raw PostgreSQL text, seen live 25 Dec) | filex_core.rs uuid_ok, filex_glue.rs checked | BL-AWAM-FILES-2 |
| FILES-3 | A database fault never reaches the screen: one plain sentence, the log keeps only the code | filex_glue.rs db_fail | BL-AWAM-FILES-3 |
| FILES-4 | File name rule: 1..255, no path separator, no control or bidirectional override character (the "invoice\u202Efdp.exe" trick) | filex_core.rs name_ok | BL-AWAM-FILES-4 |
| FILES-5 | chunk_size bounded 1 MiB..16 MiB (it had no upper bound), file size 0..1 TiB, SHA-256 64 lowercase hex, media type RFC 6838 | filex_core.rs chunk_size, bytes_ok, sha256_ok, content_type | BL-AWAM-FILES-5 |
| FILES-6 | file.evidence from a browser only writes the human steps "selected" and "uploading"; scanning, verified, available, downloaded, blocked are engine-only (before, a client could walk its own file through the safety chain) | filex_glue.rs CLIENT_EVIDENCE | BL-AWAM-FILES-6 |
| FILES-7 | Ids of the caller (_user, _workspace) come only from the signed token, never from the input | filex_glue.rs dispatch | BL-AWAM-FILES-7 |
| FILES-8 | Plan refusal names no plan (old text listed Pro, Business, Business Pro and left out Premium and Max) | filex_core.rs words not_in_plan | BL-AWAM-FILES-8 |
| FILES-9 | Installer joins the module on the ONE web line and proves it (fake token answers "Please sign in again.") | docs/cursor-work/server/rust-engine-install.sh filex | BL-AWAM-FILES-9 |
| FILES-10 | No technology or endpoint word on the file screen | src/components/app/chat/FileTransfers.tsx | BL-AWAM-FILES-10 |
| FILES-11 | Endpoint map: the 11 files.ts rows RUST-FIRST with their Rust door | docs/claude/ENDPOINT-PACKAGE-MAP.csv | BL-AWAM-FILES-11 |

Byte roads (POST /file/chunk, GET /file/download) stay in main.rs: they already check x-transfer-id, x-chunk-index and SHA-256 against the
database and stream with backpressure (seen live: 400 without headers, 404 for a made-up version).

Rule 52: answers travel the signed road (/rpc/file. is a signed area in ansign_core.rs, Ed25519 AND ML-DSA-65, checked by the Rust WASM kernel);
WebTransport first, HTTP/3 fallback (E275).
