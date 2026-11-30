# B12 G3v-V1 research list (30 Nov 2026)
ADVANCE-RESEARCH [1q] (written before AD49): 
- Yubico WebAuthn PRF developer guide: random DEK, one KEK per authenticator (HKDF-SHA-256 of the PRF output), AES-GCM wrap, IV + ciphertext stored server side, backup authenticator adds its own wrap.
- NIST SP 800-38D: AES-GCM 96-bit IV, 128-bit tag (so wrapped_dek = 32 + 16 = 48 bytes, secret_iv 12 bytes).
- RFC 5869 HKDF; RFC 9580 / RFC 9980 (the key that is sealed); OWASP Logging (counts only).
- PostgreSQL 16: deferred CONSTRAINT TRIGGER (two passkeys per vault), forced RLS, regex repetition limit is 255 (so lengths are checked with length(), not {n,m}).
- DBSC (W3C draft, Chrome): device-bound session key; RFC 9421 HTTP message signatures with hmac-sha512 for V3.
RULE 52 COMBO: S=yes M=N/A L=yes.
AD49 = fadm_key_vault + fadm_key_vault_wrap + doors key_vault_put/get/state/audit; sim-twice receipt sha 7da46f9337b6.
