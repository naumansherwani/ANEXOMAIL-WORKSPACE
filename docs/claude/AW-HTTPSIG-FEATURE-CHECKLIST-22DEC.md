# AW-HTTPSIG FEATURE CHECKLIST (awam, 22 Dec 2026; his word: "Footer RFC 9421 + WIMSE OpenPGP PQC (RFC 9980) YEH JAHAN PE ANA HAI AWAM KA WOH ADD KERO CODES MAIN")

New Rust file: web-wasm/src/answer9421.rs (server vector web-wasm/src/answer9421_vector.txt).

1. covered components: @status, content-type, content-digest, @method;req, @path;req [server/rust/ansign_core.rs] (gate BL-AWAM-AUTH-171)
2. RFC 9530 Content-Digest with SHA-256 AND SHA-512 [server/rust/ansign_core.rs] (gate BL-AWAM-AUTH-172)
3. two members, Ed25519 names its alg, ML-DSA-65 carries none [server/rust/ansign_core.rs] (gate BL-AWAM-AUTH-173)
4. the engine signs both members [server/rust/ansign_glue.rs] (gate BL-AWAM-AUTH-174)
5. a signed digest answer is never compressed on the way [server/rust/ansign_glue.rs] (gate BL-AWAM-AUTH-175)
6. the WebTransport frame carries the three fields [server/rust/wtrpc_core.rs] (gate BL-AWAM-AUTH-176)
7. the WebTransport road signs them when asked [server/rust/wtrpc_glue.rs] (gate BL-AWAM-AUTH-177)
8. the Rust WASM kernel rebuilds and checks everything [web-wasm/src/answer9421.rs] (gate BL-AWAM-AUTH-178)
9. kernel export [web-wasm/src/lib.rs] (gate BL-AWAM-AUTH-179)
10. Business packages only; Basic and Pro outside [src/lib/sig-mode.ts] (gate BL-AWAM-AUTH-180)
11. the browser asks with Accept-Signature [src/lib/answer-verify.ts] (gate BL-AWAM-AUTH-181)
12. asked = required [src/lib/answer-verify.ts] (gate BL-AWAM-AUTH-182)
13. no downgrade inside a page [src/lib/answer-verify.ts] (gate BL-AWAM-AUTH-183)
14. the workspace switches the layer on by package [src/components/app/AppShell.tsx] (gate BL-AWAM-AUTH-184)

NOT BUILT, NOT CLAIMED: WIMSE workload-to-workload signatures between our own programs (needs a Workload Identity Token design); OpenPGP PQC (RFC 9980) mail keys for Premium and Max (needs storage SQL and a screen demo first).
