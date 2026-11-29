# B13 T4f: literal RFC 9421 headers, browser to Desk (research list for the gate, 29 Nov 2026 16:1x PKT)
His rule: web research goes to the gates FIRST, the gate checklist approves, then code, then his pull command. STATUS: RESEARCH + PLAN ONLY, NO CODE YET.
Sources read today: RFC 9421 (rfc-editor.org/rfc/rfc9421), IETF draft-ietf-wimse-http-signature-08 (Oct 2026, datatracker.ietf.org/doc/html/draft-ietf-wimse-http-signature-08), RFC 9530 Content-Digest.

## Research points (what the standards say, only what was read)
1. RFC 9421: `Signature-Input` and `Signature` are Structured Field dictionaries; each covered component is one quoted line in the signature base, `@signature-params` is always the last line; duplicate components or non-ASCII output = error.
2. RFC 9421 derived components: @method (case kept), @path (empty = "/"), @query (leading "?", just "?" when none), @authority (lowercase, default port dropped), @target-uri.
3. RFC 9421 parameters: created (integer unix time), expires, nonce (random, unique per signature), alg, keyid, tag.
4. RFC 9421 verifier rules: start from an ALLOWED algorithm set, fail when alg is given in two places and differs (algorithm confusion), fail on an unknown key, REQUIRE the components the application needs, check created is recent, reject after expires, enforce nonce uniqueness where the application wants replay safety. The spec does not sign the body: body integrity = cover the Content-Digest header.
5. WIMSE draft-08 (requests): cover @method, @path, @query, Content-Type, Content-Digest (when a body exists), Authorization when present. Required parameters created, expires, nonce, tag. Nonce >= 64 bits (96+ recommended) from a secure RNG; expires "on the order of minutes"; recipients reject signatures outside the window and SHOULD keep a replay cache; cache need not be shared. The draft does NOT cover @authority so a proxy can rewrite it, and it forbids keyid/alg because its key comes from its own token.
6. RFC 9530: Content-Digest is computed over the body and the receiver MUST recompute it.

## Decisions for the Desk (and where they differ from the earlier list line)
- Covered: @method, @path, @query, content-type, content-digest. NOT @target-uri / @authority: Caddy (the frontend) sits in front of the Desk and may rewrite the authority (WIMSE reason). This differs from the 25 Nov list line, which said target-uri: told to the gate here.
- Parameters: created, expires (= created + 120 s, never above 300 s), nonce (128 bit, 16 random bytes from the browser kernel), tag = "anexo-desk-browser", alg = "hmac-sha256" (a registered RFC 9421 algorithm) with the per-session key the kernel already derives (HKDF). keyid is the session id the Desk already knows. The existing HMAC request MAC stays until both ends are proven (his list), then the old MAC is removed in a later step.
- Verifier (Rust Axum): allowed set = {hmac-sha256} only; any other alg, a missing required component, a duplicate component, a wrong tag, created more than 30 s in the future or older than expires, expires - created > 300 s, a nonce shorter than 16 bytes, a repeated nonce (per-session replay cache that lives until expires), a Content-Digest that does not match the recomputed SHA-256 = refused with a closed word, nothing secret in the answer.
- Responses stay signed by the Desk's own Ed25519 key (Rule 52, as today).
- Proof: the RFC 9421 appendix test vectors will be fetched and used when coding; Rust tests for every refusal; a real round trip kernel -> Axum on the scratch server before his install.
RULE 52 COMBO: S=yes (RFC 9421 + WIMSE draft-08), M=N/A, L=yes (OWASP Logging: refusals are logged as closed words, never the signature or key).
ADVANCE TECHNOLOGY TOLD TO THE GATE BEFORE CODE: Rust WASM kernel builds Signature-Input / Signature / Content-Digest (RFC 9421, RFC 9530); Rust Axum verifier with allowed-algorithm set, replay cache and fail-closed refusals.

## T4f feature list (PLANNED, nothing built; count = 12)
Kernel (browser): 1 build Content-Digest sha-256 (RFC 9530) | 2 build Signature-Input with the 5 covered components | 3 128-bit nonce from the secure RNG | 4 created/expires window 120 s | 5 sign with the session key (hmac-sha256) | 6 keep the old MAC header until both ends proven.
Verifier (Desk): 7 parse the two dictionaries strictly | 8 allowed-algorithm set + required components + tag | 9 recompute Content-Digest | 10 time window (skew 30 s, max 300 s) | 11 per-session replay cache until expires | 12 closed refusal words + OWASP log line without secrets.
