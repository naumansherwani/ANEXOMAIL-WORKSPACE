# resolution-hub / quic-steer

His word (5 Dec 2026): this folder is named Resolution Hub. Item A of the Resolution Hub: the Hub page must load over HTTP/3 on udp 443 with NO new IP address.

## ISOLATION (his strictest rule, STANDING)
Founder, Hub and awam are always isolated and never touched. This folder is its own domain: own binary, own system user, own keys, own settings. It contains NO founder, Hub or awam code, key, table, port or path, imports none, and no founder or awam file is ever changed for it. A test (`isolation_no_foreign_code`) fails the build if any file here names one of their paths or tables.

## What it does
New QUIC flows on udp 443 are held by a kernel rule. quic-steer opens the first packets (the Initial keys are public, RFC 9001 and RFC 9369), reads the server name from the ClientHello (it can span two packets, measured with a real post-quantum client), and stamps a mark on flows of the listed names. A kernel rule redirects marked flows to the Hub port on the same address; the client address is kept and the reply leaves from port 443. Every other flow is passed untouched to whoever owns udp 443 today. quic-steer never changes, copies or sends a packet.

## Rule 52
The list of names is a signed file. It is trusted only when BOTH signatures verify: Ed25519 AND ML-DSA-65 (FIPS 204), with quic-steer's OWN keys made by `quic-steer keygen`. A bad or missing signature = the program refuses to start = the kernel rule's bypass flag lets everything pass as today.

## Fail open, never guess
Program stopped, hold time over (200 ms), half a hello, junk, small datagram, too many flows: the packet passes untouched. A flow is steered only when the full name was read and is on the signed list.

## Files
quic-steer.nft (kernel rules), quic-steer.service (hardened unit, not installed), quic-steer-off.sh (one-step rollback), quic-steer.conf.example, sandbox-proof.sh (two network namespaces, real QUIC client), tests/.
Checklist: docs/claude/anexomail-command-center/admin-desk/ITEMA-BL-R3A0-FEATURE-CHECKLIST-05DEC.md
