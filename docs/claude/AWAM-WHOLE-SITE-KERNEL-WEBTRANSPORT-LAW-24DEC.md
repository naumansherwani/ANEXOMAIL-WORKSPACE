
# THE WHOLE AWAM WEBSITE RUNS ON THE BUILT-IN WASM KERNEL AND WEBTRANSPORT (his 24 Dec 2026 19:26 PKT word, STANDING)

His words: "EK BAAT YAAD RAKHO MERI WEBSITE BUILTIIN WASM KERNEL HAI JIS MAIN HASH RUST TOKIO WEBTRANSPORT CHALTA HAI PURI WEB SITE WEBTRANSPORT PE HAI SIRF LANDING PAGES NAHI HAI. FOOTER KI TECHNOLOGY KE BASED PE"

## The rule, for every Claude after every compaction
1. The awam website (every page after sign-in, every package) is built on the footer technology: the Rust WebAssembly kernel built into the page, hashes (SHA-256 and SHA-512), the Rust and Tokio engine on the server, and WebTransport (QUIC) as the road.
2. Only the public landing pages (home, plans, about, policy pages, sign-in before a session) are outside this road. They use HTTP/3 with TLS 1.3 AES-256 and X25519MLKEM768.
3. Every new screen, door or feature is written for this road from the first line: the call goes through the kernel road (rpc / rpcOrRest), a verified door is checked by the kernel (Ed25519 AND ML-DSA-65, HMAC, the SHA-256 + SHA-512 seal), and the signed HTTP/3 call is only the fallback when a browser or a network has no WebTransport. Never a plain fetch to a Bun route for new work, never WebSocket.
4. Nothing is called "on WebTransport" or GREEN without proof (his paste or my live Chrome: anexoKernel.stats signedWt above 0, signedHttp 0).

## Honest state on 24 Dec 2026 (read in code, not guessed)
- ON THE ROAD: every area that has a Rust twin; the signed areas dashboard, org, mail, calendar, crm, work, people, analytics, team, security, contacts, workspace, storage, companies, search, file, settings (WT-ALL GREEN 13 Dec, seen live: signed WebTransport answers, signed HTTP 0).
- NOT YET ON THE ROAD (Bun only, they move by the strict order): files 11 and Org export 1 (P7), ANEXOChat 141 (P11, MoQ), old trial 1 (rebuilt last). The Bun change-plan route is fallback only.
- Two screen files still make one direct api() call each: src/lib/signin.ts (the old road only when the Rust sign-in road is not ready) and src/lib/compose.ts. Each is checked and moved when its area comes.
