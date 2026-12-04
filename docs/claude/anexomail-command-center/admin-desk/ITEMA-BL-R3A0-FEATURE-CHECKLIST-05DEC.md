# ITEM A (SIDE: ADMIN DESK (RESOLUTION HUB)) - Hub page over HTTP/3 with NO new IP - FEATURE CHECKLIST, 5 Dec 2026

His words (STANDING): no new IPv4 (01:47); write the world's advance code; founder, Hub and awam stay ISOLATED, always, this is a very strict rule (01:59).
Gate key: BL-R3A0-ITEMA. Ids are added to TECH-LAW-GATE.json WITH the code (the gate looks into code, never into this file).

## WEB RESEARCH (written here at once, read from the pages or the source)
1. Chromium net/dns/https_record_rdata.cc parses the HTTPS record port (key 3) but net/base/connection_endpoint_metadata.h has only supported_protocol_alpns, ech_config_list, target_name: the port is dropped. DNS record with port 4400 = dead.
2. chromium-discuss "HTTP/3 over port other than 443" + StackOverflow mirror: Chrome does not take Alt-Svc h3 to an unprivileged port. So the Hub page needs udp 443.
3. seemann.io nftables QUIC load balancing (April 2026): DNAT only, client source address is NOT rewritten, conntrack maps replies back. No SNI. (Used for the mechanism.)
4. RFC 9001 section 5 and A: Initial keys come from the public destination connection id, so any on-path reader can read the first flight; RFC 9369 QUIC v2 has its own salt and labels; RFC 9000 varints.
5. OWN MEASURE (sandbox, real quinn client, X25519MLKEM768): the ClientHello travels in TWO Initial packets of 1200 bytes and the name is NOT known after the first packet. So the first packets must be HELD until the name is known.

## ISOLATION (his 01:59 order, the first and strictest part)
The steering program is a FOURTH domain: its own binary, its own system user, its own folder, its own settings. It contains NO founder code, NO Hub code, NO awam code, imports none, reads none of their keys, tables or files. It knows only a short list: host name -> local port. Founder, Hub and awam do not know it exists and need no change. Nothing is written into any of their folders.

## FEATURES (one numbered line each, every line becomes code)
IA-1  Pure Initial reader: QUIC v1 and v2 Initial packet, header protection removed, AES-128-GCM opened, CRYPTO frames collected by offset (RFC 9001, RFC 9369). Rust, no I/O.
IA-2  Name reader: reassembles CRYPTO pieces from several packets and reads the server name from the ClientHello; says Found, NeedMore or Absent; every length checked, hard cap on bytes kept per flow.
IA-3  Hostile input: any cut, junk or flipped byte gives an error, never a panic, never a guess (test: every cut length, bit flips, empty).
IA-4  Real-packet test: Initials made by a real QUIC client with the post-quantum key share; name found after two packets; founder name and Hub name both read.
IA-5  Hold-then-decide: the first packets of a NEW udp 443 flow are held (nft queue rule on new flows only), the name is read, then every held packet is released with the verdict.
IA-6  Steering by kernel set: a Hub flow is put in an nft set and DNATed to the Hub port on the same address; everything else is left alone and reaches the founder listener unchanged (founder listener, keys and session binding untouched).
IA-7  Real client address kept: the Hub sees the real client address, replies leave from port 443 (proved in sandbox, repeated with the program).
IA-8  Fail open to the founder: if the program is down, slow or confused, flows are accepted untouched (queue bypass), never dropped, never sent to the Hub by guess.
IA-9  Timeout: a held flow is released after 200 ms with no name (falls to the founder as today).
IA-10 Flow memory is bounded and expires (set timeout, max entries) so a flood cannot fill memory.
IA-11 Rate and size guard: only udp 443 first packets of 1200 bytes or more are read (QUIC rule), smaller ones are passed.
IA-12 Config is one short file: names and ports, validated at start, refuses an unknown or empty name, never lists the founder.
IA-13 Least privilege: own user, only CAP_NET_ADMIN, systemd hardening (NoNewPrivileges, ProtectSystem strict, no home, no writable path).
IA-14 Rule 52 hybrid: the steering program carries no data, signs nothing and holds no keys by design; the Hub's own Ed25519 AND ML-DSA-65 answers and the kernel checks are unchanged (stated, tested by the Hub's own tests staying green).
IA-15 Observability (OWASP Logging): one counter line per minute (flows seen, to Hub, passed, held-timeouts, errors); no client address and no name beyond the Hub name is logged.
IA-16 Rollback in one line: remove the nft table and stop the unit; the Hub page is served over h2 exactly as today.
IA-17 Alt-Svc / DNS: after the steering works, the Hub Alt-Svc line becomes h3=":443" and the HTTPS record alpn h3 is added by his hands at Namecheap; both are a separate step with his word.
IA-18 Live proof: my Chrome Network panel shows h3 for the Hub page, founder page still h3, Hub stream and datagram pulse still live.

IA-19 ISOLATION test (his 01:59 order): a test fails the build if the folder names any founder, Hub or awam path, table or key; no founder, Hub or awam file is changed for this phase.
IA-20 Kernel hold rule: only NEW udp 443 flows are queued, with the bypass flag so nothing is dropped when the program is down (quic-steer.nft).
IA-21 Rule 52: the program refuses to start when the signed name list does not verify (Ed25519 AND ML-DSA-65).

## STATE 5 Dec 2026 (his word: the new folder is named RESOLUTION HUB; folder = resolution-hub/, one folder, crate inside)
IN CODE and tested: IA-1..16 and IA-19..21 (gate ids BL-R3A0-ITEMA-1..16, -19, -20, -21). Sandbox proof (two network namespaces, real QUIC client with the post-quantum key share): Hub name reaches the Hub-like backend with the real client address, founder name reaches the founder-like backend, program stopped = Hub name fails open to the founder, nothing dropped. SANDBOX LIMIT: this sandbox kernel has no nft_queue, so the hold step ran as its iptables twin (xt_NFQUEUE, same queue and flags); the nft hold chain is checked on his server first by a dry run. OPEN: IA-17 (Alt-Svc, DNS, his word + his hands), IA-18 (live Chrome look), install on his server (fresh ss, his haan).

## ORDER
1 reader + tests (IA-1..4), 2 held-flow sandbox (IA-5..11), 3 config + hardening (IA-12..16), 4 his fresh ss line (PORT RED LINE), 5 install with rollback, 6 DNS and Alt-Svc step (IA-17), 7 live look (IA-18).
New folder for the program: needs HIS word first (folder law). Name proposed: server/quic-steer.
