# AW-PQC FEATURE CHECKLIST (awam, 22 Dec 2026; his word 09:21: "RFC 9980 ... YEH ABHI KE ABHI CODES LIKHO AUR YEH BUINESS PREMIUM AUR BUSINESS MAX KE LIYE")

New SQL file: docs/cursor-work/sql/E260_pqc_key_directory.sql (+ CHECK_E260.sql, 16 rows). Rust doors inside the installed module server/rust/dnsauth_glue.rs.
The post-quantum OpenPGP (RFC 9980) public key directory of a company mailbox. ONLY Business Premium and Business Max. Basic, Pro, Business and Business Pro are outside.

1. plan rule: Business Premium and Business Max only [docs/cursor-work/sql/E260_pqc_key_directory.sql] (gate BL-AWAM-AUTH-195)
2. the database reads the v6 key packet by packet and refuses a SECRET key packet [docs/cursor-work/sql/E260_pqc_key_directory.sql] (gate BL-AWAM-AUTH-196)
3. RFC 9980 algorithms 30, 31 (ML-DSA+EdDSA) and 35, 36 (ML-KEM+ECDH) with their exact key material lengths [docs/cursor-work/sql/E260_pqc_key_directory.sql] (gate BL-AWAM-AUTH-197)
4. v6 fingerprint recomputed by the database (SHA-256 of 0x9B, length, body) [docs/cursor-work/sql/E260_pqc_key_directory.sql] (gate BL-AWAM-AUTH-198)
5. the key must name the mailbox address in a user id [docs/cursor-work/sql/E260_pqc_key_directory.sql] (gate BL-AWAM-AUTH-199)
6. publish door: owner of the mailbox or a manager, brake, off switch, dry run, rotation with history, ONE E225 line with SHA-256 AND SHA-512 of the key [docs/cursor-work/sql/E260_pqc_key_directory.sql] (gate BL-AWAM-AUTH-200)
7. sender road pqc_key_lookup260: only an active key of an active mailbox of a company that still holds Premium or Max [docs/cursor-work/sql/E260_pqc_key_directory.sql] (gate BL-AWAM-AUTH-201)
8. walls: forced RLS, door-only writes, never removed, wall census, DDL guard [docs/cursor-work/sql/E260_pqc_key_directory.sql] (gate BL-AWAM-AUTH-202)
9. Rust doors mail.pqc.list, publish, revoke, lookup by exact name [server/rust/dnsauth_glue.rs] (gate BL-AWAM-AUTH-203)
10. the publisher is always the signed-in person; key size and base64 checked before the database [server/rust/dnsauth_glue.rs] (gate BL-AWAM-AUTH-204)

HONEST LIMITS: no screen yet (UI law: his demo first); making the key in the browser is the next step; the self signatures of the key are checked for place and version, their
cryptographic check (ML-DSA-65+Ed25519) comes with the key maker; mail is not yet encrypted with these keys (the directory is the first part); a public WKD web address is the Max extra, later.
