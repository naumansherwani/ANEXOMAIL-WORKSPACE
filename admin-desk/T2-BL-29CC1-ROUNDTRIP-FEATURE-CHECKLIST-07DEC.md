# P2 T2 ROUND TRIP NUMBER (SIDE: ADMIN DESK (RESOLUTION HUB)) FEATURE CHECKLIST (his word 7 Dec 2026: real codes likho, the Rule 52 choice is mine)
WEB SEARCH (written here at once, Rule 52 FOURTEENTH ENTRY): a game connection monitor shows icons only when a limit is met, two levels (orange, red), the player chooses number only, icons only, both or off; chat app users wanted the ms number on hover. OUR CHOICE FROM RULE 52 (his word: my decision): QUIC DATAGRAM ping and pong (RFC 9221, already in the live session) is the measurement; the Rule 52 hybrid kernel check (Ed25519 AND ML-DSA-65) decides when the link is live, so the number shows only on a verified live link; WCAG 4.1.3 for the spoken change; own-settings law for the switch. Demo: demo/T2-ROUND-TRIP-DEMO-07DEC.html (Version 2). Gate ids BL-29CC1-T2RT-1..9. RULE 52 COMBO: S=yes M=N/A L=yes.

T2-1  The Live verified chip draws the number component after its words.
T2-2  The number comes from the datagram ping and pong of the live session (rttMs of the stream snapshot), no new request.
T2-3  Shown only while the link state is live; connecting, stale and offline hide it; no reading hides it; never a fake 0.
T2-4  Two levels: amber from 400 ms, red from 1000 ms; plain tooltips in plain words.
T2-5  The chip tooltip always carries the number, even when the switch hides it.
T2-6  A screen reader hears a change only when the word moves between normal, slower and very slow (role status, focus never moves).
T2-7  Own switch Show speed number in Settings, per device, default on, apart from Animations.
T2-8  The number can be reached by keyboard (focusable, aria-label) and works at 390, 820 and 1200+ with the same code.
T2-9  Unit tests keep levels, hiding rules, tips, mounts and banned words.
