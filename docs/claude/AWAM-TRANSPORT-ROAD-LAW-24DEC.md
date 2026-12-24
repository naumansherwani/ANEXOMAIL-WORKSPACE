# AWAM TRANSPORT ROAD LAW (his 24 Dec 2026 20:08 PKT word, STANDING FOREVER)

His words, 24 Dec 2026 20:08 PKT: "SQL YEH BANAO KE WEBTRANSPORT PRIMARY HAI FALLBACK HTTPS3 HAI JAHAN PE YANI IN COUNTRIES MAIN BLOCK HAI YEH DONO WAHA PE HTTP2 AYE LEKIN HIGH SECUIRTY SAATH HAMESHA HAMESHA SAATH RAHY GI. SIRF BLOCK COUNTRIES MAIN AYE GA HTTP2. YAAD RAKHO YEH REPO MAIN GATES KO BHI YAAD DILAO TAAY COMPACT KE BAAD TUMHAY YAAD RAHY HAMESHA."

His words, 24 Dec 2026 20:02 PKT: "FOOTER PE YEH NAHI AYE GA KYUN KE YEH SIRF 3 COUNTRIES HAI AUR YEH IN KO ENGLISH BHI NAHI ATI HAI."

His words, 24 Dec 2026 19:26 PKT: "MERI WEBSITE BUILTIIN WASM KERNEL HAI JIS MAIN HASH RUST TOKIO WEBTRANSPORT CHALTA HAI PURI WEB SITE WEBTRANSPORT PE HAI SIRF LANDING PAGES NAHI HAI. FOOTER KI TECHNOLOGY KE BASED PE."

## The law, one line each

1. WEBTRANSPORT PRIMARY: the signed-in awam site (every package) travels WebTransport first (UDP 3443, the Rust engine, signed frames checked by the Rust WASM kernel).
2. HTTP/3 FALLBACK: when WebTransport does not open, the signed HTTP/3 call (UDP 444 awam front) answers; landing pages start on HTTP/3.
3. HTTP/2 ONLY WHERE UDP IS BLOCKED: only when both 1 and 2 fail (UDP blocked: some countries such as China, Russia, Iran, and strict office firewalls), the browser falls back by itself to HTTP/2 over TCP on the awam edge. Never chosen on purpose anywhere else.
4. HIGH SECURITY ON EVERY ROAD: TLS 1.3, AES-256-GCM only, X25519MLKEM768 offered first (a browser without ML-KEM still gets TLS 1.3 + AES-256 with X25519), the Rust WASM kernel checks every signed answer (Ed25519 AND ML-DSA-65, HMAC, SHA-256 + SHA-512 seal) on all three roads. On HTTP/2 live updates come by the 30 second poll.
5. FORBIDDEN FOR EVER: WebSocket, plain HTTP, TLS 1.2 or older, AES-128 only, the Bun direct road for new work, HTTP/1.1 for new work (his word: only HTTP/2).
6. NEVER ON THE FOOTER: the HTTP/2 fallback is never written on the footer, the pricing page or any screen (his 20:02 word). The footer stays as it is.
7. DESK IS SEPARATE: the Desk (Resolution Hub) stays HTTP/3 only (his 21 Nov 2026 law); never mixed with the awam site.

## Where it lives

- Database: SQL E275 (docs/cursor-work/sql/E275_transport_road_law.sql + CHECK_E275.sql): the roads, the surfaces (app, landing, desk), the footer technology word for word, one pure decision with a property proof over 144 cases, doors with dry run, a SHA-256 AND SHA-512 ledger, walls, forced row level security, a DDL guard.
- Gate: rules-gate.py check TRANSPORT ROAD LAW (in GATE FOREVER): a commit is refused if this file loses a line, E275 loses a road line, or the footer names HTTP/2.
- After compaction: rules-read.py prints this law.
- Test: src/lib/transport-law.test.ts keeps the footer of the site and the footer rows of E275 equal and keeps WebSocket out of the site code.

## A new technology tomorrow

E275 is never edited after it is installed. A new technology comes as a NEW E-file (E276 or the next free number) that calls transport_road_add275 (a new road row, the same fixed security) or transport_road_retire275 (an old road is retired, never deleted). Every change is a ledger line. No door can lower the security.

## Honest state (24 Dec 2026)

- The edge already behaves this way today: the browser tries WebTransport, then HTTP/3 (Alt-Svc h3 on UDP 444), then the TCP road of the awam edge (TLS 1.3 AES-256, X25519MLKEM768 first).
- The awam edge still answers HTTP/1.1 to a very old browser that can not speak HTTP/2; switching that off is an edge change and needs his word. E275 records HTTP/1.1 as not allowed for new work.
