# AW-WIMSE FEATURE CHECKLIST (awam, 22 Dec 2026; his word 09:21: "WIMSE ... YEH ABHI KE ABHI CODES LIKHO")

New Rust files: server/rust/wimse_core.rs (byte-equal copy server/rust/polar-payment/wimse_core.rs), server/rust/wimse_glue.rs.
Pinned to IETF draft-ietf-wimse-http-signature-09 (workload to workload) and the Workload Identity Token of draft-ietf-wimse-workload-creds. Drafts: the covered list and tag are our pinned profile.
First real call it protects: the awam engine -> Polar engine checkout call (POST /api/v1/checkout/intent), for every package (a server-to-server call is the same for every package).

1. WIT = JWS compact, alg EdDSA, typ wit+jwt, kid of the issuer key [server/rust/wimse_core.rs] (gate BL-AWAM-AUTH-185)
2. WIT claims iss, sub, iat, exp, jti, cnf.jwk (OKP Ed25519), life at most 1 hour [server/rust/wimse_core.rs] (gate BL-AWAM-AUTH-186)
3. RFC 9421 request signature by the cnf key over @method, @request-target, content-digest, workload-identity-token [server/rust/wimse_core.rs] (gate BL-AWAM-AUTH-187)
4. RFC 9530 Content-Digest checked against the body [server/rust/wimse_core.rs] (gate BL-AWAM-AUTH-188)
5. receiver trusts ONLY its issuer key file and ONLY listed workload names; one-time nonce; 120 s window [server/rust/wimse_core.rs] (gate BL-AWAM-AUTH-189)
6. awam engine keys made once from /dev/urandom, mode 600; issuer public key 644; WIT renewed after 50 minutes [server/rust/wimse_glue.rs] (gate BL-AWAM-AUTH-190)
7. billx sends the four WIMSE headers on the Polar engine call; the pcp HMAC stays [server/rust/billx_glue.rs] (gate BL-AWAM-AUTH-191)
8. Polar engine checks them: ANEXO_WIMSE off / observe (default) / enforce [server/rust/polar-payment/intentcheckout.rs] (gate BL-AWAM-AUTH-192)
9. Polar engine module line added, old lines untouched [server/rust/polar-payment/main.rs] (gate BL-AWAM-AUTH-193)
10. installer carries the two files with billx and requires ansign [docs/cursor-work/server/rust-engine-install.sh] (gate BL-AWAM-AUTH-194)

HONEST LIMITS: the issuer key sits in the same root-only folder as the awam engine key (a separate issuer program is later); observe mode first, enforce only on his word; other server-to-server calls (witness, Hub) still use their own signatures.
