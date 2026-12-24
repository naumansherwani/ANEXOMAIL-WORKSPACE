# LIVE PORTS OF HIS SERVER — READ BEFORE ANY LISTENER / PORT / CADDY WORK (PORT RED LINE)
Source = HIS fresh paste: `ss -tulnp | head -40` and `ss -tlnp | grep anexomail-rust`, **20 Nov 2026 21:06 PKT** (real clock; re-pasted, same list as 03:30: nothing new listening; anexomail-rust pid 3902845, founder pid 4124221). Printed by ckpt.sh (into WORKING-NOW.md) and by rules-read.py, so a fresh Claude after compaction sees it first.
UPDATE RULE: every time he pastes a new `ss`, replace the table below + the date in the same step (rec.sh), and append one line to docs/claude/SERVER-PORTS-RED-LINE-08NOV.md. Never guess a port: no fresh paste = ask for a read-only command.
Full law + older history: docs/claude/SERVER-PORTS-RED-LINE-08NOV.md. QC1e D4A (company emoji) adds NO port: its procs live inside the existing /rpc/* on TCP 3200.

## HIS FRESH `ss -tulnp | head -60` PASTE 24 Dec 2026 08:34 PKT (read-only, before the MTA-STS Caddy handle; SERVER-FIRST receipt 86): UDP: anexomail-rust *:3443 and 0.0.0.0:3501; anexomail-found *:443; anexomail-awam-edge *:444; caddy *:18443; anexomail-desk *:4400; anexomail-contr 127.0.0.1:4410; founder-dns 62.238.98.98:53 and [2a01:4f9:c014:5df6::1]:53; axon_core 9200, 9300, 60591; systemd-resolve, chronyd, systemd-network. TCP: anexomail-found *:443, 0.0.0.0:8443, 127.0.0.1:3210 and 18025; anexomail-rust 0.0.0.0:3200, 127.0.0.1:3500, 3600, 3601; anexomail-awam-edge 127.0.0.1:18081; caddy *:80 and 127.0.0.1:2019; anexomail-desk 127.0.0.1:4400; anexomail-custo 127.0.0.1:4420; polar 127.0.0.1:3400; bun 3000, 3100, 3300; mail 25, 465, 587, 143, 993; clamd 3310; opendkim 8891; rspamd 11332-11334; postgrey 10023; redis 6379; node 5678 and 5679 (observation only); sshd 22. turnserver 3478/5349 NOT in this list. Nothing new listens. The MTA-STS Caddy handle (caddy-mtasts.sh) adds NO port and NO listener: one handle inside the existing catch-all block.

## HIS FRESH `ss -tulnp | head -60` PASTE 11 Dec 2026 03:5x PKT (read-only, P6): THE LIST IS CUT BY head -60 (13 lines in his chat part + 47 lines in his attachment = 60; the last line is still a TCP line, so the tail of the TCP list is NOT in the paste; absence of a port here proves nothing). UDP seen: turnserver 3478 (x8) and 5349; anexomail-rust *:3443 (WebTransport) and 0.0.0.0:3501 (pid 2378627); anexomail-contr 127.0.0.1:4410; anexomail-desk *:4400; anexomail-found *:443 (founder HTTP/3 + WebTransport, pid 2234140); caddy *:18443 (pid 129597); axon_core 9200 and 9300; founder-dns 62.238.98.98:53 and [2a01:4f9:c014:5df6::1]:53; systemd-resolve 127.0.0.53 and 127.0.0.54 :53; chronyd 323; systemd-network 68. TCP seen: sshd 22; smtpd 25 and 587; dovecot 143 and 993; turnserver 5349; axon_core 9201; rspamd 11332-11334 (loopback); clamd 127.0.0.1:3310; redis 127.0.0.1:6379; anexomail-desk 127.0.0.1:4400; anexomail-custo(mer-relay) 127.0.0.1:4420; anexomail-rust 127.0.0.1:3600 and 3601; anexomail-found 127.0.0.1:3210 and 0.0.0.0:8443; a node process 127.0.0.1:5679 (OBSERVATION ONLY, not touched); founder-dns 62.238.98.98:53; systemd-resolve 127.0.0.54:53. NOT SEEN BECAUSE OF THE CUT (known from the 5 Dec paste, NOT re-proven today): tcp 80, tcp 443, tcp 3200, tcp 3500, tcp 18443, tcp 2019. Nothing new listens. The P6 look (awam-tls-h3-look.sh) now prints the owners of 80, 443, 8443, 3200 and 18443 itself; the next paste of it settles who terminates TLS on awam 443. NO port, listener or Caddy change is made before his word.

## HIS FRESH `ss -tlnp | head -40` PASTE 29 Nov 2026 21:2x PKT (after his web install, build 07b631167): TCP listeners seen = anexomail-desk 127.0.0.1:4400; anexomail-rust 3200/3500/3600/3601; anexomail-found 127.0.0.1:3210 + 18025 + 0.0.0.0:8443; bun 3100/3300; polar 3400; caddy 127.0.0.1:2019; redis 6379; mail ports 25/465/587/143/993; sshd 22. The list was cut by head -40, so TCP 4420 is not in it; the relay on 127.0.0.1:4420 (own unit anexomail-customer-relay, loopback only) is proven by his install line 'relay answers on 127.0.0.1:4420 and refuses a call with no session (401)'. TCP 4420 = CUSTOMER RELAY (Z4c-4), RESERVED, never reuse.


## HIS FRESH `ss -ulnp | head -60` PASTE 22 Nov 2026 21:20 PKT (real clock 20:59 PKT): UDP listeners = turnserver 3478/5349; anexomail-rust 3501 + 3443; founder-dns 53 (62.238.98.98 + IPv6); axon_core 9200/9300; caddy 18443; anexomail-desk *:4400 (pid 536885); anexomail-found *:443; chronyd 323; systemd-resolve 53. NOT in the list: UDP 4410. D5a-3b Control Plane responder = UDP 127.0.0.1:4410 (loopback only, never public), RESERVED by this step.

## 11 Dec 2026 16:3x PKT (his enable-script paste): UDP [::]:444 = anexomail-awam-edge (awam HTTP/3 front, Chrome follows Alt-Svc only to ports below 1024); UDP 4460 free again; never reuse 444.

## AWAM Rust engine = process `anexomail-rust` (pid 3145875 at 20 Nov 03:30)
| Proto | Address:Port | Meaning |
|---|---|---|
| TCP | 0.0.0.0:3200 | HTTP/RPC `/rpc/*` (behind Caddy) |
| TCP | 127.0.0.1:3500 / 3600 / 3601 | internal (local only) |
| UDP | *:3443 | WebTransport |
| UDP | 0.0.0.0:3501 | awam Rust UDP (internal channel) |

## RESERVED BY HIS WORD 21 Nov 2026 07:5x PKT: TCP 127.0.0.1:4400 = ADMIN DESK (own Rust process `anexomail-desk`, loopback only; Caddy has the admindesk block since 21 Nov 07:51 PKT: reverse_proxy 127.0.0.1:4400, validated + reloaded; nothing listens on 4400 yet). His free-port check showed 4400, 4500, 7400, 8400 free. Never use 4400 for anything else.

## ADMIN DESK HTTP/3 (his fresh ss 21 Nov 2026 09:27 PKT, full `ss -ulnp` + ufw udp pasted): UDP 4400 was FREE (no listener, no ufw rule, outside the TURN 49152-65535 range) -> RESERVED for the Desk's own HTTP/3 (`anexomail-desk`, drop-in env DESK_H3_ADDR=[::]:4400, ufw rule by admin-desk/scripts/desk-h3-enable.sh). Seen in that paste: udp 3478/5349 turnserver, 3501+3443 anexomail-rust, 9200/9300 axon_core, 18443 caddy, 443 anexomail-found (founder), 53 founder-dns/systemd-resolve, 323 chronyd, 68 systemd-network. ufw udp rules: 3478, 5349, 49152:65535, 9200 (88.198.208.90), 49152:49500, 9300, 443, 3501, 3443, 18443, 53 (founder-dns).

## ANEXOCHAT UDP = PROVEN by his paste 21 Nov 2026 09:33 PKT: chat + call WebTransport = UDP *:3443 (anexomail-rust pid 3902845); internal UDP 3501 (anexomail-rust); TURN for calls = turnserver UDP 3478 (listening-port) + UDP 5349 (tls-listening-port), relay range min-port 49152 .. max-port 49500 (ufw has 49152:49500 and also 49152:65535). ANEXOCHAT_WT_PORT is not set in /etc/anexomail/*.env (no output: the code default 3443 applies). UDP 4400 (Desk HTTP/3) collides with none of these.

## FOUNDER + other processes in the same list (never touch)
| Proto | Port | Process |
|---|---|---|
| UDP | 443 | anexomail-found (founder HTTP/3 + WebTransport) |
| UDP | 53 | founder-dns (62.238.98.98 and the IPv6 address) |
| UDP | 18443 | caddy (HTTP/3 test/spare listener) |
| UDP/TCP | 3478, 5349 | turnserver |
| UDP | 9200, 9300 | axon_core |
| TCP | 127.0.0.1:6379 | redis-server |
| UDP | 53 (127.0.0.53/.54), 323 (127.0.0.1/::1), 68 | systemd-resolve, chronyd, systemd-network |
Note: the first paste was cut by `head -40` after the TURN lines (TCP 22/25/80/443/8443 ... not shown); those stay as in the red-line file until a full list is pasted.

## QCONNECT (21:06 PKT): PostgreSQL on his server = UNIX SOCKET ONLY (/var/run/postgresql), NO TCP port, NO port from this list is touched. Services seen running: anexomail-awam-edge, anexomail-founder, caddy, founder-dns. OS packages: postgresql candidate 18 (Ubuntu). Disk 22 GB free, RAM 12.9 GB available.

## (22 Nov 2026 00:58 PKT) HIS PASTE 22 Nov 00:47: Caddyfile admindesk block (line 194) = encode zstd gzip + reverse_proxy 127.0.0.1:4400 only; ufw has 4400/udp ALLOW (v4 + v6, comment anexomail-desk http3); current public alt-svc = h3=":18443"; ma=2592000 (Caddy's own). desk-install step 6/6 adds one header line to that block: Alt-Svc h3=":4400".

## HIS ss 22 Nov 2026 04:56 PKT (UDP 443/4400/18443): *:443 anexomail-found pid 138322 (founder), *:4400 anexomail-desk pid 360037 (Desk h3), *:18443 caddy pid 129597. So Caddy does NOT own UDP 443; awam h3 is NOT via Caddy 443. S0: 4 WebTransport tries 04:53 from his Chrome failed; pcap /tmp/h4400.pcap result pending.

## His fresh paste 4 Dec 2026 (livewire-facts.sh, read-only)
tcp 0.0.0.0:3200 anexomail-rust | tcp 0.0.0.0:8443 anexomail-founder | tcp 127.0.0.1:18025 anexomail-founder | tcp 127.0.0.1:18081 anexomail-awam | tcp 127.0.0.1:2019 caddy | tcp 127.0.0.1:3210 anexomail-founder | tcp 127.0.0.1:3500 anexomail-rust | tcp 127.0.0.1:3600 anexomail-rust | tcp 127.0.0.1:3601 anexomail-rust | tcp 127.0.0.1:4400 anexomail-desk | tcp 127.0.0.1:4420 anexomail-customer-door | tcp *:18443 caddy | tcp *:443 anexomail-founder | tcp *:80 caddy | udp 0.0.0.0:3501 anexomail-rust | udp 127.0.0.1:4410 anexomail-control-plane | udp *:18443 caddy | udp *:3443 anexomail-rust | udp *:4400 anexomail-desk | udp *:443 anexomail-founder. Server address eth0 62.238.98.98. Storage Box mounted at /mnt/anexomail-box (attachments, desk-audit, desk-ledger). No port is opened or changed by the live wire: the founder calls the Hub on the EXISTING udp 4400.

## His fresh paste 5 Dec 2026 (quic-steer-facts.sh, read-only)
udp *:443 anexomail-found pid 39137 (founder QUIC only) | tcp *:443 anexomail-found (founder SNI front) | tcp 127.0.0.1:4400 anexomail-desk pid 98587 | tcp 0.0.0.0:3200 anexomail-rust | tcp *:80 caddy | tcp *:18443 caddy. ufw: 443/tcp, 443/udp, 4400/udp (anexomail-desk http3) allowed, v4 and v6. No quic_steer table, no user quic-steer, no /opt/quic-steer, no /etc/quic-steer. Firewall tables: ip filter, ip6 filter, inet f2b-table (iptables 1.8.11 nf_tables). Kernel modules nfnetlink_queue, nft_queue, nft_nat, nft_redir were NOT loaded at that moment (they load when a rule needs them); the DRY RUN nft -c of resolution-hub/quic-steer.nft answered OK (the kernel accepts the rules). cargo 1.99.1 present. The live wire opens NO new port.
