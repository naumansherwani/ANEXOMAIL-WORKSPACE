# RULE 52 HMAC LOCK (his order 9 Dec 2026 17:4x PKT: "yeh setup bilkul best hai, isay aise hi lock rakho; Vault aur Photos par SHA-512, baqi fast doors par SHA-256; WASM kernel ke andar yeh system chalay ga; Rule 52 ke top pe likho")

STANDING LAW, TOP OF RULE 52. It changes only with his own words.

1. HMAC-SHA-512 (own HKDF-SHA512 key, info "http-sig-9421-512", 64-byte tag): every door under the Vault prefix (/desk/v1/vault/) and every door under the Photo prefix (/desk/v1/photo/). On these paths hmac-sha256 is REFUSED (sig_unknown_alg).
2. HMAC-SHA-256 (own HKDF-SHA256 key, info "http-sig-9421", 32-byte tag): every other Desk door (RFC 9421 request signature, 120 second life), the DBSC cookie MAC, the request MAC in sign.rs, the founder-dns auth, and the HKDF that opens the vault key. These stay fast on purpose.
3. WHERE IT RUNS: INSIDE THE RUST WASM KERNEL. The kernel (admin-desk/kernel/src/wire.rs) chooses the algorithm by path and signs; the server (admin-desk/server/src/http_sig.rs, sha512_only) checks the same rule. The browser page never chooses, never holds the key, never falls back. One rule, same test vectors, kernel and server.
4. Real signatures are NOT HMAC: Ed25519 AND ML-DSA-65 (composite id-MLDSA65-Ed25519-SHA512, RFC 10073). Hash chains and Merkle heads are plain SHA-256 with no key, so anyone can recompute them.
5. HONEST NOTE: SHA-256 is enough at these doors (128-bit level, a request lives 120 seconds, HMAC is not hit by length extension); SHA-512 is used where the cargo is heavy (secrets, pictures). The reason is the Chairman's design, the kernel and server code carry it, the gate locks it.
6. GATE: TECH-LAW-GATE ids BL-29CC1-D5C-266..269 read the REAL kernel and server code for the exact lines. A change that moves a door between the two sets, or lets the browser choose, fails the commit unless his words are in this file.
