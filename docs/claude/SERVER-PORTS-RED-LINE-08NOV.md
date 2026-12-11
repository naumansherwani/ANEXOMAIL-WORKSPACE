> **FOUNDER TECHNOLOGY LAW (CAPITALS, HIS WORD 11 NOV 2026 03:21): BUILT INTO YOUR BROWSER: A RUST WEBASSEMBLY KERNEL, ONE KERNEL FOR THE WHOLE SITE. BACKEND ENGINE: RUST, TOKIO ASYNC RUNTIME, AXUM. ADVANCE NETWORK LAYER: LIVE WEBTRANSPORT OVER UDP, QUIC NATIVE PIPELINE, HTTP/3 (PRIMARY; H2/H1.1 ONLY FALLBACK), MEDIA OVER QUIC (MOQ, IETF STANDARDS TRACK) WITH SEAMLESS CROSS-PROTOCOL HTTP FALLBACK. WEBSITE: REACT 19, TYPESCRIPT, TANSTACK START & ROUTER, VITE 8, TAILWIND CSS 4, RADIX / SHADCN, FRAMER MOTION, GSAP, THREE.JS WITH 3D CINEMATIC FRONTEND. DATA & FILES: POSTGRESQL WITH ROW-LEVEL SECURITY, HETZNER STORAGE BOX FOR ATTACHMENTS, CLAMAV VIRUS SCANNING. POST-QUANTUM ON TOP: X25519MLKEM768 (ML-KEM-768) HYBRID KEY EXCHANGE ON EVERY TLS/QUIC LISTENER, AES-256-GCM ONLY, THEN POST-QUANTUM SIGNATURES (ML-DSA HYBRID WITH ED25519) AND OPENPGP PQC (RFC 9980) WHERE LISTED. NEVER BUILD OLDER TECHNOLOGY THAN THIS; A LISTED ITEM MISSING FROM THE CODE = OPEN GAP, NEVER GREEN. AUDIT: docs/claude/FOUNDER-TECH-AUDIT-11NOV.md.** <!--TECHLAW-->

# SERVER PORTS RED LINE (founder 8 Nov 2026 13:31 PKT, in anger)

His words (gist): these ports carry parts of his server 1 and server 2 TUNNEL and HANDSHAKE traffic; save them in the repo and keep them on TOP; before anything, look at the server DIRECTLY with a command so the red line is never crossed.

RULE: before ANY new listener, test instance, firewall or Caddy change, Claude first gives him a read-only command that lists the listening ports WITH their process names and the live connections to the other server; a port is used only if it is absent from that fresh list AND from this file; ports are never chosen from memory or from the repo. A listed port is never stopped, rebound or reused by a test.

## Ports in use on server 1 (his ss output, 8 Nov 2026 13:28 PKT)
- TCP: 22 25 80 143 443 465 587 993 2019 (Caddy admin, 127.0.0.1) 3000 3100 3200 3210 3300 3310 3400 3478 3500 3600 3601 5349 5678 5679 6379 8443 (founder TLS terminator) 8445 (SNI front, 127.0.0.1) 8891 9201 10023 11332 11333 11334 (+ local DNS 53).
- UDP: 68 323 443 (Caddy HTTP/3) 3443 (WebTransport) 3478 3501 5349 9200 9300 60192.
- Which of these belong to the server 1 / server 2 tunnel and handshake is NOT yet read from the server (process names missing): his next paste fills this in.

## Proposed spare ports for the Caddy test copy (NOT confirmed, not yet used by anything)
HTTPS 18443, HTTP 18080, admin 127.0.0.1:12019. They stay a proposal until his fresh process-name list confirms them free. Nothing was bound, nothing on the server was changed.

## PROCESS MAP read from his server (8 Nov 2026 15:05 PKT, his ss -ltnup output 13:33)
- Public/mail: sshd 22; postfix master/smtpd 25 465 587; dovecot 143 993; caddy 80 443 (tcp) + 443 (udp, HTTP/3), caddy admin 127.0.0.1:2019; turnserver 3478 + 5349 (tcp+udp); opendkim 127.0.0.1:8891; rspamd 11332-11334 (local); postgrey 10023 (local); clamd 127.0.0.1:3310; redis 127.0.0.1:6379; chronyd udp 323 (local); systemd-resolved 53 (local).
- App: bun 3000, 3100, 3300; anexomail-rust 3200 (tcp), 127.0.0.1:3500 3600 3601, udp 3501, udp 3443 (WebTransport); anexomail-founder 0.0.0.0:8443 (TLS terminator), 127.0.0.1:3210 (founder HTTP), 127.0.0.1:8445 (SNI front); axon_core tcp 9201, udp 9200 + 9300; polar-rust-payments 127.0.0.1:3400; node 5678 (all) and 127.0.0.1:5679 (n8n-style, local).
- Established connections seen: Cloudflare (172.64.149.246:443, 104.18.38.10:443), AWS Singapore 52.74.252.201:5432 (Postgres), ONE outbound connection 62.238.98.98 -> 91.98.240.58 port 23 (probably the server-to-server link; NOT confirmed, never touched), ssh sessions, loopback.
- Ephemeral range (outgoing ports) = 32768-60999.
## RESULT: 18443 (tcp+udp), 12019 (tcp) are in NO list above and below the ephemeral range, so they are FREE. 18080 is free but NOT needed (the test config has no http listener). Nothing of the server 1 / server 2 link listens on them.

- 9 Nov 2026 17:50 PKT 18081/tcp (127.0.0.1 only) = anexomail-awam-edge (K5a spare port, free in his 9 Nov 15:52 ss list, proven on 16:14 by the first build; now owned by the separate awam-edge service). 18443 tcp+udp = Caddy (since 9 Nov 15:15). 18080, 18444 stay free.
- UDP 443 is FREE since the K4 switch (his fresh ss 11 Nov 03:40: udp 4443 founder, 18443 caddy, 3443 anexomail-rust); older lines above that list Caddy on UDP 443 are superseded.

- 20 Nov 2026 03:30 PKT (his fresh paste, ss -tulnp + ss -tlnp grep anexomail-rust): anexomail-rust = TCP 0.0.0.0:3200, 127.0.0.1:3500/3600/3601, UDP 3443 (WebTransport), UDP 3501; founder anexomail-found UDP 443; founder-dns UDP 53; caddy UDP 18443; turnserver 3478/5349; axon_core 9200/9300; redis 127.0.0.1:6379. All match this file. QC1e D4A adds no port. Live copy for Claude: docs/claude/state/PORTS-LIVE.md

- 20 Nov 2026 21:06 PKT: his ss paste again: no new listener. QCONNECT adds PostgreSQL on a UNIX SOCKET only (listen_addresses empty): no TCP port, no listed port touched.

- 21 Nov 2026 07:5x PKT (his pastes): desk-host-check.sh: tcp 443 + udp 443 = anexomail-founder, udp 18443 = caddy, tcp 3200 = anexomail-rust, udp 443 firewall open. His free-port loop (ss -tulnH + grep /etc/caddy): FREE 4400 4500 7400 8400 (3400 3500 4400... taken). HIS DECISION: 4400 = ADMIN DESK (own Rust process, LOOPBACK 127.0.0.1:4400 only, separate from awam and founder); he added the admindesk host to Caddy himself. 4400 is RESERVED; nobody else may use it. The full ss list is not re-pasted yet; PORTS-LIVE.md gets the full table at his next full ss paste.

- 21 Nov 2026 09:27 PKT (his full `ss -ulnp; ufw status | grep -i udp` paste): UDP 4400 FREE -> RESERVED for the Admin Desk's own HTTP/3 (own binary anexomail-desk, own cert copy /etc/anexomail/tls/desk, ufw rule added only by his run of desk-h3-enable.sh). Nobody else may use UDP 4400.

- 21 Nov 2026 09:33 PKT (his paste): AnexoChat UDP proven = 3443 (anexomail-rust WebTransport) + 3501 internal; TURN 3478/5349, relay 49152-49500. Desk HTTP/3 = UDP 4400, no clash.
- 22 Nov 2026 21:20 PKT (his fresh `ss -ulnp | head -60` paste, 20:59 PKT): nothing new listening; anexomail-desk UDP *:4400 confirmed. UDP 4410 is free and absent from this file: RESERVED, loopback 127.0.0.1 only, for the Desk's Control Plane lookup responder (D5a-3b, own Rust binary).

- 29 Nov 2026 21:2x PKT (his web install paste + fresh ss -tlnp | head -40): TCP 127.0.0.1:4420 = anexomail-customer-relay (Z4c-4), loopback only, proven by the 401 line of cr-install.sh. Never reuse. Caddy route /api/consent/* still owed (needs his Caddyfile view).

- 11 Dec 2026 03:5x PKT (his `ss -tulnp | head -60` paste for the P6 look): the list is cut at 60 lines (the last line is still TCP), so TCP 80, 443, 3200, 3500, 18443 are not in it; nothing new listening; anexomail-rust UDP 3443 and 3501, caddy UDP 18443, anexomail-found UDP 443 and TCP 8443, anexomail-desk UDP and TCP 4400, anexomail-custo TCP 4420 all as before; a node process on 127.0.0.1:5679 is seen (not ours to touch, observation only). No port is used or changed by P6 before his fresh paste and his word.

- 11 Dec 2026 16:3x PKT (his enable-script paste + my live Chrome): UDP 444 = anexomail-awam-edge (awam HTTP/3 front, [::]:444, Chrome follows Alt-Svc only to ports below 1024); UDP 4460 was a short test (front ran there, ufw rule removed by the script), free again. systemd drop-in /etc/systemd/system/anexomail-awam-edge.service.d/h3-port.conf gives only that service CAP_NET_BIND_SERVICE. Never reuse 444.
