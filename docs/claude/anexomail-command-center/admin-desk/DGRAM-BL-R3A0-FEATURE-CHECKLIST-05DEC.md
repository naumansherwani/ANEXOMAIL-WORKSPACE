# BL-R3A0-DGRAM (SIDE: ADMIN DESK (RESOLUTION HUB)) feature checklist, 5 Dec 2026, his word: QUIC DATAGRAM (RFC 9221) + WebTransport live events, Rule 52 hybrid, web search items into code

WEB SEARCH (RFC 9221, RFC 9297, W3C WebTransport): a datagram is unreliable, never retransmitted, congestion controlled, must fit one packet; the receiver buffer is bounded and drops the oldest; so a datagram may only carry a HINT, never data the screen shows. Browser: transport.datagrams.readable/writable.

| # | Feature | Where in code |
|---|---|---|
| DG-1 | QUIC DATAGRAM enabled with bounded receive and send buffers on the Desk QUIC endpoint | admin-desk/server/src/h3.rs quic_config: datagram_receive_buffer_size |
| DG-2 | WebTransport session takes datagram sender and reader (RFC 9297 over HTTP/3) | h3.rs webtransport: datagram_sender / datagram_reader |
| DG-3 | Pulse hint of fixed 29 bytes after every signed frame, carries the SHA-256 prefix of that frame | wt.rs pulse() |
| DG-4 | Page compares the pulse digest with the kernel-verified frame (Ed25519 AND ML-DSA-65 stay the only truth); a mismatch closes the link and shows nothing | desk_stream_pure.ts PulseBook, desk_stream.ts |
| DG-5 | A pulse whose signed frame does not arrive in 3 s makes the link overdue and reconnects | PulseBook.overdue |
| DG-6 | Ping and pong over datagram, round-trip time, rate limited to 4 a second (no amplifier), junk dropped | wt.rs PongGate, parse_ping, pong |
| DG-7 | A closed or missing datagram path never ends the signed stream (the stream decides) | h3.rs webtransport select |
| DG-8 | Real QUIC loopback test with X25519MLKEM768 + AES-256-GCM only: pulse digest equals the frame, one ping one pong | wt.rs test a_pulse_datagram_follows_every_signed_frame |
| DG-9 | Tokio: select over stream and datagram reader, paused-time test of the pong gate | wt.rs, h3.rs |
