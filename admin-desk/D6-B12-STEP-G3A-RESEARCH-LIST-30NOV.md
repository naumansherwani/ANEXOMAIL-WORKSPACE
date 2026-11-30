# B12 STEP G3a RESEARCH LIST (30 Nov 2026 19:00 PKT): security@ and the "no private key ever" guard
His word (30 Nov 2026 18:55 PKT): first real key = security@anexomail.com, the private key stays ONLY on the founder device, never in the Command Center OS or any server.
1. RFC 9580 section 4 (packet headers): old format (tag in bits 5..2, length type in bits 1..0, 0/1/2 = 1/2/4 length octets, 3 = indeterminate) and new format (tag in bits 5..0, length 1 octet < 192, 2 octets 192..223, 5 octets after 255, 224..254 = partial). Read by desk.openpgp_scan.
2. RFC 9580 section 5 packet tags: 5 Secret-Key, 6 Public-Key, 7 Secret-Subkey, 14 Public-Subkey; the numbers are the same for v6 keys and for the RFC 9980 PQC keys. PROVED with a REAL file: Sequoia sq made an ML-DSA-65+Ed25519 secret key and the scanner refused it as secret_key, the public cert passed (tests/wkd-sq-sim.sh).
3. draft-koch-openpgp-webkey-service: the directory serves a BINARY public certificate, so armored text is refused too.
4. RFC 9116 (security.txt): a security contact address belongs on every serious domain; security@ is it.
5. OWASP Logging: the ledger line of the custody audit holds counts only, never key bytes.
6. PostgreSQL 16: BEFORE INSERT trigger (fires before key_event_guard by name order 00), SECURITY DEFINER with pinned search_path, forced RLS, rolled-back selftest.
Honest limits: headers only, not bodies; bytes that do not parse as OpenPGP pass as before and are only counted as unparsed.
