# P5 AW-R52-B: the HTTP/3 event stream in place of the 30 second poll (his 24 Dec 2026 21:27 PKT word "SHURU KERO CODES")

SIDE: AWAM, every package (the live hub is keyed by company membership, never by plan). Phase P5. WebTransport stays the primary road (GREEN since 11 Dec).

Rule 52 technology: the live road stays WebTransport first (QUIC, HTTP/3); the fallback is an event stream on the same HTTP/3 road with TLS 1.3 AES-256-GCM and X25519MLKEM768; the Rust engine (Tokio, Axum) carries it; the Rust WASM kernel keeps checking every signed answer (Ed25519 AND ML-DSA-65, HMAC, SHA-256 + SHA-512 seal); no WebSocket, no Bun.

Files of this phase: server/rust/livesse_core.rs, server/rust/livesse_glue.rs, server/rust/events_glue.rs, rust-engine-install.sh, src/lib/live-sse.ts, src/lib/live.ts, src/lib/live-core.ts, src/lib/max-dashboard-pure.ts.

P5-1 Resume decision by Last-Event-ID: replay from the ring, else one resync.
P5-2 SSE frame that a line break can never split.
P5-3 GET /rpc/live.stream on the HTTP/3 road with a Bearer sign-in.
P5-4 The stream joins the same org hub and listener cap as WebTransport.
P5-5 Each hub keeps a random epoch and its last 128 events.
P5-6 The installer joins module livesse inside the ONE web line.
P5-7 The browser resumes with Last-Event-ID.
P5-8 fetch() with the Bearer header; never EventSource, never a token in a URL.
P5-9 Screen words only Live or Updating.
P5-10 WebTransport first, the HTTP/3 stream second, the slow refresh last.
P5-11 Max dashboard chip says Live or Updating.

| Line | Feature | Gate id | State |
|---|---|---|---|
| P5-1 | Resume decision: Last-Event-ID "<epoch>.<seq>"; same epoch with every later event in the ring = replay; anything else = ONE resync frame (never a guess) | BL-AWAM-P5-1 | IN CODE |
| P5-2 | SSE frame (id, event, data, retry) that a line break can never split | BL-AWAM-P5-2 | IN CODE |
| P5-3 | GET /rpc/live.stream on the HTTP/3 road; Authorization Bearer, the org from mail_identity; 25 s comment ping; sign-in checked every 5 min; ends after 50 min (the browser reconnects and misses nothing) | BL-AWAM-P5-3 | IN CODE |
| P5-4 | The stream joins the SAME org hub as WebTransport (events_glue), same 64 listener cap, same frames | BL-AWAM-P5-4 | IN CODE |
| P5-5 | Each hub keeps its last 128 events and a random epoch per birth | BL-AWAM-P5-5 | IN CODE |
| P5-6 | Rust module livesse joined by the installer inside the ONE web line; probe 401 with a made-up token | BL-AWAM-P5-6 | IN CODE |
| P5-7 | Browser sends Last-Event-ID back and continues where it stopped | BL-AWAM-P5-7 | IN CODE |
| P5-8 | fetch() streaming with the Bearer header; no EventSource (it cannot send the header), never a token in a URL; 401/403 waits 60 s, 404 waits 5 min | BL-AWAM-P5-8 | IN CODE |
| P5-9 | Screen words only "Live" or "Updating"; no technology name anywhere on a screen | BL-AWAM-P5-9 | IN CODE |
| P5-10 | Order: WebTransport, then the HTTP/3 stream (after 5 s without WebTransport, stops the moment WebTransport is up), then the slow refresh as the last resort | BL-AWAM-P5-10 | IN CODE |
| P5-11 | Max dashboard chip: "Live" or "Updating" | BL-AWAM-P5-11 | IN CODE |

Web search (24 Dec 2026): https://http.dev/last-event-id (Last-Event-ID resume of an event stream); https://datatracker.ietf.org/doc/draft-ietf-webtrans-http3/ (WebTransport over HTTP/3 stays the primary road). NOT APPLIED, TOLD: EventSource (no Authorization header), WebSocket (banned).
GREEN only after his WEB line and my live look.
