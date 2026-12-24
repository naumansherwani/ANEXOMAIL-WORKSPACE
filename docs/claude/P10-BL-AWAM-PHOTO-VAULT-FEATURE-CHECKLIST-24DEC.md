# P10-BL-AWAM-PHOTO-VAULT feature checklist (24 Dec 2026)

SIDE: AWAM, every package, every member of a company. Phase P10 (Max look AW4 area). His 24 Dec 2026 07:00 PKT words: "HUB WALA CODE COPY NAHI HUWA HAI PICTURE KE PIXCELS PHAD JATE HAIN ... FACBOOK JITNI BADI PROMINENT LAGY PHOTO. IS MAIN DESIGNATION ADD KERO"; 07:06: "GATES KO CHECK LIST DO ... SQL 800+LINES RULE 52 TECHNOLOGY ADD KERO".

Live cause found 24 Dec 2026 (my own Chrome tab, read only): the account photo was ONE 512 px WebP of only 5,627 characters (about 4 KB, squeezed to fit the old 170,000 character rule), so it broke up when shown large.

Files of this phase: E272_profile_photo_vault.sql, CHECK_E272.sql, photox_core.rs, photox_glue.rs, photo-vault-pure.ts, photo-vault.ts, ProfileHero.tsx, ProfilePhotoDialog.tsx.

P10-1 Vault table in E272_profile_photo_vault.sql: two sizes (720 + 192), SHA-256 AND SHA-512 bound by a CHECK, magic bytes, SHA-256 AND SHA-512 chain, append-only, forced RLS, ENABLE ALWAYS walls (BL-AWAM-AUTH-569).
P10-2 CHECK_E272 of 19 rows: walls, chain, drift EMPTY, integrity, property, audit, no client right, DDL guard, install line (BL-AWAM-AUTH-570).
P10-3 photox_core.rs reads the real size from the bytes (WebP VP8, VP8L, VP8X; JPEG SOF); animated WebP refused; a RIFF length that lies refused (BL-AWAM-AUTH-571).
P10-4 photox_glue.rs scans both sizes with ClamAV at the same time (Tokio join); no answer = nothing saved (BL-AWAM-AUTH-572).
P10-5 The photox module is installed with the engine and probed after install (BL-AWAM-AUTH-573).
P10-6 Two sizes on the device, quality 0.92 down to 0.7 (never 0.6), one format for both (BL-AWAM-AUTH-574).
P10-7 A picture is drawn only after the Rust WASM kernel recomputed SHA-256 AND SHA-512 (BL-AWAM-AUTH-575).
P10-8 Prominent profile photo 176 px (Facebook desktop size), 144 px on a phone (BL-AWAM-AUTH-576).
P10-9 Designation under the photo, set by the person, chained history in SQL (BL-AWAM-AUTH-577).
P10-10 The dialog saves to the vault first; an older engine falls back to the old road (BL-AWAM-AUTH-578).
P10-11 Only self and active colleagues of the same company may see a photo; a stranger gets the same answer as no photo (inside P10-1).
P10-12 Idempotent save by request id; at most 10 changes an hour; refusals as data, one line per person and reason per 10 minutes (inside P10-1).

WEB SEARCH features (24 Dec 2026): Facebook shows the profile picture at 176 x 176 on a computer and 196 x 196 on a phone and asks for at least 320 px (postfa.st Facebook profile sizes), so the big photo is 720 px and shown at 176 px; OWASP File Upload Cheat Sheet: never trust the client type, check the magic bytes, re-encode and strip metadata, server-made names, size limits, malware scan, signed-in uploads only (all applied: P10-1, P10-3, P10-4, P10-6).

RULE 52 advance technology: every door is on the signed me. area (Ed25519 AND ML-DSA-65, HMAC-SHA256, the SHA-256 + SHA-512 seal; WebTransport first, signed HTTP/3 fallback); the Rust WASM kernel recomputes SHA-256 AND SHA-512 of every picture; Rust + Tokio engine; PostgreSQL forced RLS with the E225 SHA-256 AND SHA-512 ledger.

NOT IN CODE YET (honest): a colleague list screen showing everybody's photo with designation (the door me.photo.team exists; no screen calls it yet).
