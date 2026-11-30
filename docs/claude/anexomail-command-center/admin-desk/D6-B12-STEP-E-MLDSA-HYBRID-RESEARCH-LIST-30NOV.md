# B12 step E (BL-48 Key Transparency): the ML-DSA + Ed25519 hybrid signature on the tree head, research list

Web research (30 Nov 2026, WebSearch) and the points that became code:
1. IETF LAMPS draft-ietf-lamps-pq-composite-sigs (many revisions up to 18): the accepted hybrid shape is a composite where BOTH the post-quantum and the classical signature must verify. Built as two independent signatures over the SAME C2SP head body, checked with AND in the kernel (either failing = refuse).
2. FIPS 204 ML-DSA-65: public key 1952 bytes, signature 3309 bytes, a context string for domain separation. Built: context `anexo-desk-keylog-v1` (database, server and kernel carry the same text); exact length CHECKs in AD47.
3. C2SP signed-note / tlog-checkpoint: one body can carry several signatures. Built: the body stays exactly the AD45 body, so every existing monitor of the Ed25519 head keeps working; the post-quantum half is separate.
4. Downgrade protection (lesson of every hybrid rollout): once the browser has pinned the Desk's ML-DSA key, a head without a valid post-quantum half is REFUSED (pq_missing), never shown as fine. An unpinned browser is told plainly "classical only".
5. The signer's own keys are a log too: AD47 keeps an append-only registry of every ML-DSA public key the Desk signed with (id derived by trigger), a half is accepted only for a registered key, so a swapped signing key is visible.
6. WKD over Caddy (draft-koch-openpgp-webkey-service-22, CORS thread of the OpenPGP list): the directory answers must be served as application/octet-stream with Access-Control-Allow-Origin: * (done in wkd.rs); the Caddy route for the mail domain is step F (separate script, his server, read-only look first).

Decisions (mine, no technical question to him): AND-composition of two signatures, not a composite OID; SLH-DSA stays the fallback named in ML-DSA-HYBRID-GAP-PLAN-23NOV.md; the key-add command signs both halves at once; the installer makes pq.seed once like sign.seed.
