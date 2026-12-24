# P6-BL-AWAMTR feature checklist: the transport road law (24 Dec 2026)

SIDE: AWAM, every package. Phase P6 (HTTP/3, AES-256, X25519MLKEM768), extended by his 24 Dec 2026 20:08 PKT word: "SQL YEH BANAO KE WEBTRANSPORT PRIMARY HAI FALLBACK HTTPS3 HAI JAHAN PE YANI IN COUNTRIES MAIN BLOCK HAI YEH DONO WAHA PE HTTP2 AYE LEKIN HIGH SECUIRTY SAATH HAMESHA HAMESHA SAATH RAHY GI. SIRF BLOCK COUNTRIES MAIN AYE GA HTTP2 ... FOOTER KI TECHNOLOGY BHI ADD KERO, 800+LINES".

Web search (24 Dec 2026, honest count: 4 searches, 4 pages read): OONI HTTP/3 measurements (Iran filters UDP while HTTPS over TCP still works); USENIX Security 2025, SNI-based QUIC censorship of the Great Firewall (since 7 Apr 2024); APNIC QUIC progress report 2025 (China about 15 percent of users reach QUIC); Lantern corpus (Russia dropped international QUIC from Feb 2022, Iran blocks QUIC). So UDP-blocked networks exist and only TCP (HTTP/2 over TLS 1.3 AES-256) is left there.

Rule 52 technology: every road carries TLS 1.3 AES-256-GCM and X25519MLKEM768 first and the Rust WASM kernel check (Ed25519 AND ML-DSA-65, HMAC, SHA-256 + SHA-512 seal); the law itself is in the database with a SHA-256 AND SHA-512 ledger, forced row level security, ENABLE ALWAYS walls and a DDL guard.

Files of this phase: E275_transport_road_law.sql, CHECK_E275.sql, transport-law.test.ts, rules-gate.py, rules-read.py, AWAM-TRANSPORT-ROAD-LAW-24DEC.md.

P6-1 E275 records WebTransport as the one primary road of the signed-in site (rank 1, UDP).
P6-2 E275 records HTTP/3 as the fallback when WebTransport is missing (rank 2, UDP).
P6-3 E275 records HTTP/2 over TCP only where UDP is blocked, held by a CHECK constraint, the wall and the door.
P6-4 Every allowed road carries TLS 1.3, AES-256-GCM, X25519MLKEM768 first and the kernel check (CHECK constraint).
P6-5 Forbidden for ever: WebSocket, plain HTTP, TLS 1.2 or older, AES-128 only, Bun direct, HTTP/1.1 (rows plus constraint).
P6-6 The surfaces: app (WebTransport, HTTP/3, HTTP/2), landing (HTTP/3, HTTP/2), Desk HTTP/3 only (constraint).
P6-7 The footer technology is in the database word for word (11 lines) and the fallback can never be written there.
P6-8 One pure decision with a property proof over 144 cases (security below the law never gets a road; HTTP/2 only when UDP failed).
P6-9 A SHA-256 AND SHA-512 chained ledger, append-only, checked when written; an install line on the E225 ledger.
P6-10 A door for a future technology (transport_road_add275) so a later E-file adds a road without editing E275.
P6-11 The site test keeps the footer and E275 equal and keeps WebSocket out of the site code.
P6-12 The gate check TRANSPORT ROAD LAW (in GATE FOREVER) and rules-read.py print the law after every compaction.
