# B12 STEP G3v: THE SEALED VAULT = security@ key locked inside the system, only the founder can open (30 Nov 2026 19:44 PKT)
His word (30 Nov 2026 19:42): he has no time for device steps; everything must stay inside security@anexomail.com, the most advanced way, closed to the whole world, open only to him.
## The design (envelope encryption with passkeys, nobody else can open it, not the server, not Claude, not a hacker)
1. The key is generated INSIDE HIS BROWSER (the Rust WASM kernel), never on a server: rPGP `pgp` 0.21.1 with features `pqc` + `wasm` has KeyType::MlDsa65Ed25519 and KeyType::MlKem768X25519 (RFC 9980), pure Rust. SPIKE DONE 30 Nov 2026 19:44 PKT: it COMPILES for wasm32-unknown-unknown (cargo check, 56 s). Not yet run in a browser.
2. A random 256-bit data key (DEK) wraps the secret key with AES-256-GCM in the browser.
3. For EACH of his passkeys (at least TWO: his two hardware keys; a lost passkey must never lose the mail), the browser asks the authenticator for a WebAuthn PRF value (hmac-secret; salt random per credential, stored with it), runs HKDF-SHA-256 to a key-encryption key (KEK), and wraps the DEK with it (AES-256-GCM, fresh IV). Pattern from the Yubico PRF developer guide.
4. The server stores ONLY ciphertext: the wrapped secret, the wrapped DEKs, IVs, salts, credential ids. It never sees the passphrase, the PRF output, the DEK or the secret key. The server stores the PUBLIC certificate separately (that one goes into the key log by the existing AD45 door).
5. To read mail to security@ or to sign: his browser downloads the wrapped blobs, he touches the passkey, the kernel unwraps in memory, uses the key, and drops it. The plaintext key never leaves his browser tab and is never written to disk.
6. The AD48 guard stays: the KEY LOG still refuses any OpenPGP secret packet and armor; the vault table takes only opaque ciphertext with a closed header (version, algorithm names), and refuses anything that parses as an OpenPGP packet stream.
## Web research (30 Nov 2026)
- Yubico, Developer guide to WebAuthn PRF: PRF gives 32 bytes of input keying material, run it through HKDF; recommended pattern = random DEK, one KEK per authenticator, AES-GCM wrap, store IV + ciphertext on the server, a backup key adds its own wrapped copy; support: Windows Hello has NO PRF, YubiKeys work in Chrome / Edge / Firefox on Windows, iCloud Keychain on macOS 15+ / iOS 18+ Safari, Android Chrome with Google Password Manager; check getClientCapabilities.
- rPGP crates.io `pgp` 0.21.1 features: pqc = ml-kem, ml-dsa, slh-dsa; wasm = getrandom js, web-time; the spike above.
- RFC 9980 (algorithms), RFC 9580 (v6 keys, Argon2 S2K).
## HONEST LIMITS (said to him plainly)
- This is a BUILD of several steps, not a script: V1 SQL, V2 kernel, V3 signed Rust doors, V4 screen, V5 reading mail in the browser (depends on the Mail Desk). Nothing of V1..V5 is built yet; only the compile spike is done.
- Windows Hello alone cannot do PRF; his hardware keys can. He must register both with PRF, so the ceremony needs his two keys in his hands once.
- If BOTH passkeys are lost, the key is lost and mail to security@ can never be read again; a revocation certificate (made in the same ceremony and also wrapped) lets him cancel the key and rotate.
- The fast path stays available: tools key-custody/key-make.sh (his device, about 10 minutes). The vault does not replace it unless he chooses.
- OpenPGP Cards / YubiKey cannot hold ML-DSA keys yet, so the key itself lives wrapped, not inside the token.
## Steps
V1 research + contract + SQL AD49 (fadm_key_vault, append-only, closed header, no OpenPGP packets in the blob, forced RLS, ledger, CHECK, selftest). V2 kernel: keygen + PRF wrap/unwrap + test with a software authenticator. V3 signed doors (RFC 9421) for put / get wrapped blobs. V4 the Create-key ceremony screen (390/820/1200+). V5 decrypt / sign in the browser; Chrome look; his hands: only the passkey touches.

## DEFENCE LAYERS (his 19:49 order, 30 Nov 2026): ONLY THE FOUNDER CAN REACH THE VAULT
1. OUTER SHIELD = DBSC: the Desk session is bound to a key kept in the device (TPM / secure hardware where the device has it). A stolen session cookie fails the DBSC challenge on another computer. Already in the Desk (auth.rs, bind_exception.rs, AD01, AD08).
2. INNER SHIELD = every vault call (put, get) and every WebTransport frame is signed per request (RFC 9421). TODAY http_sig.rs accepts hmac-sha256 ONLY and a test REFUSES hmac-sha512: moving the vault doors to HMAC-SHA-512 is a REAL change (V3), not yet done. Ed25519 (and the ML-DSA hybrid) stays the server-to-browser direction.
3. INNER-INNER = the passkey PRF touch: even with DBSC and the signature, the ciphertext opens only with the PRF value of one of his passkeys, which never leaves the authenticator and never reaches the server.
4. SERVER SIDE (AD49, written): ciphertext only, bound to the active public certificate, two passkeys minimum, append-only, forced RLS, ledger holds counts only.
HONEST LIMITS: DBSC is Chrome-only today and TPM-backed only where the hardware exists (it is NOT 100%; a device without secure hardware falls back to software keys). A signing key held in browser memory does NOT protect against XSS or a memory dump: the Trusted Types + CSP of the Desk and the PRF touch carry that risk. Signing proves the request was not changed; it does not hide it.
AD49 LEVEL 2 (30 Nov 2026): hash chain, DB-computed AAD for AES-GCM, single-use open ticket (key_vault_ticket then key_vault_get(local, ticket)); V3 Rust door must issue the ticket only after a verified fresh passkey touch, V2 kernel must use the AAD.
