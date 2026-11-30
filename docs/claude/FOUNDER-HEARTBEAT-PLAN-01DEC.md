# FOUNDER HEARTBEAT (phase FH), his 1 Dec 2026 01:39 order: "founder ko heartbeat wala do jaise Admin Desk mein hai"

## What the Desk has (read from the code, DeskCommandBar.tsx + probes.rs)
- The LIVE COMMAND BAR: Live SLA clock, Urgent alerts (whole screen pulses red at P1 >= 1), Systems headline.
- The MAIL AND QUIC PIPELINE heartbeat (DeskPipeline): one row per service with a dot (ok / degraded / outage / unknown / stale): HTTP/3 edge, TLS, database, signer, ledger, mail, ClamAV. The rows come from a probe worker on the server (probes.rs writes a result per service into the database), sent as kernel-verified stream frames (Rule 52), and marked stale when no verified frame arrives for 12 s (server heartbeat every 8 s). A value that is not measured says so; no mock data.

## What the founder gets (founder names, founder tables, founder doors; NOT a mix with the Desk: DESK ISOLATION LAW)
1. SQL (next free E number, advance SQL with ADVANCE-RESEARCH header): fhb_probe (append-only, one row per service per probe, forced RLS) + fhb_status() read door.
2. Rust: a founder probe worker (Tokio interval 8 s: database, signer, audit ledger chain verify, mail path, UDP 443 listener, certificate age; ClamAV when present) + signed door /founder/v1/heartbeat + the existing live stream frame (heartbeat 8 s, stale after 12 s).
3. Kernel: the frame is verified in the founder kernel (existing envelope@1 / live@1); stale rule is the kernel's frame_is_stale.
4. UI: a Pipeline heartbeat card in the founder Systems page and a small heartbeat dot in the top bar (Live / Trusted pills already there), same dot colours and wording as the Desk, one build 390 / 820 / 1200+.
5. Gate: HEARTBEAT MATCH in the carbon-copy map (Desk pipeline vs founder pipeline, same row model and stale rule).
Research (RESEARCH-IN-BLUEPRINT LAW): signed heartbeat frames + staleness (RFC 9421 signed responses), OpenTelemetry health semantics, SRE "four golden signals"; stored as ADVANCE-RESEARCH in the SQL header.
RULE 52 COMBO: S=yes (signed frames) M=N/A L=yes (OWASP logging: probe results are ids and words only).
