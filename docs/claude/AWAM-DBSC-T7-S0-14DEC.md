# AWAM T7 = DEVICE BOUND SESSIONS (DBSC), STEP S0 (14 Dec 2026)

Side: AWAM main line. Phase: P7-AUTH AW-SIGNIN (BL-AWAM-AUTH), sub-phase T7 (checklist AUTH-38).
His word (13 Dec 03:30, again 14 Dec 02:26 "NEXT YEH HAI T7"): DBSC yes, by the three proposals:
1. Chrome: the session is bound to the device. Firefox and Safari: a normal session, NEVER blocked.
2. Observe first (record who is bound and who is not, nobody is signed out), lock later only on his word, with a rollback.
3. At the end of the sign-in phase (S2 and S3 are written and installed; his own try O-44 still open).

## What the standard says (W3C DBSC, First Public Working Draft 21 Aug 2025, page read 14 Dec 2026)
- The server answers a sign-in with the header `Secure-Session-Registration: (ES256); path="..."; challenge="..."; authorization="..."`.
- The browser makes a key in secure hardware and POSTs to that path with a proof JWT in `Secure-Session-Response`;
  the JWT carries the public key, the challenge (jti) and a COPY of the `authorization` value.
- The server answers with JSON session instructions (session identifier, refresh URL, scope, the bound cookie).
- Refresh: when the bound cookie is missing the browser POSTs to the refresh URL with `Sec-Secure-Session-Id`
  and a new proof JWT over the cached challenge; 403 + a fresh challenge = try again; the server issues a new cookie.
- Chromium only today. The draft may still change; the build pins the header names it reads and the gate re-checks the draft at each step.

## The awam fact that changes the Hub pattern (read in code, not guessed)
The Hub (admin-desk/server/src/dbsc.rs) finds the session from its own session COOKIE. The awam site has NO session
cookie: the sign-in token lives in the page (src/lib/api.ts, localStorage) and travels as a bearer token or inside the
kernel envelope. The browser's DBSC request carries no bearer token. So the awam design binds through the standard's
own `authorization` parameter:
- At sign-in (auth.login, auth.link.verify, auth.signup, passkey sign-in, auth.refresh) the Rust engine adds the
  registration header whose `authorization` = `v1.<sid>.<exp>.<mac>`, an HMAC-SHA256 over the sign-in session id
  (the E233 sid) and an expiry; it names no token and no address.
- dbsc.start (browser POST) checks: ES256 only (RS256 and none refused), typ dbsc+jwt, the jti challenge (MAC, 60 s,
  one use), the copied authorization (MAC, expiry), the signature against the key inside the proof; then ONE SQL door
  stores the public key for that sid with a ledger line.
- dbsc.refresh (browser POST, Sec-Secure-Session-Id = sid) verifies the proof against the STORED key only (a key inside
  a refresh proof is refused), answers 403 + a fresh challenge when stale, and issues the short-lived bound cookie
  `__Host-anx_dbsc` (Secure, HttpOnly, SameSite=Strict, Path=/).
- OBSERVE mode (default when switched on, env AWAM_DBSC=observe; off = no header, the doors answer 404): every sign-in
  session is recorded as bound or not bound; nothing is refused; Firefox and Safari simply stay "not bound".
- ENFORCE (later, his word only, rollback = env back to observe): a signed-in call of a session that IS bound must also
  carry a valid bound cookie for that sid; a session that never bound (Firefox, Safari) is never asked.
  Honest limit written now: WebTransport calls may not carry the cookie, so enforce applies to the HTTP/3 road first and
  the WebTransport road keeps the four proofs; this is decided at the enforce step, not now.

## Technology (T7)
T7-1 Rust dbscx_core.rs (pure: challenge, authorization value, JWT parse, ES256 verify with ring, cookie MAC) + dbscx_glue.rs (doors, registration header on the sign-in answers).
T7-2 Steel SQL E239: dbsc keys table (one active key per sign-in session), append-only ledger SHA-256 AND SHA-512, refusals counted as data, forced RLS, no client right, ENABLE ALWAYS walls, DDL guard, census bound / not bound per browser family (counts only), selftest with refusals, run twice, reverse test.
T7-3 The account page Devices list shows a plain "Bound to this device" mark for a bound session (no technology word on screen, his BASE-14 rule).
T7-4 Observe ledger look (read only) for him before any enforce word.

## Order
S0 this file -> E239 + Rust doors + header (observe, OFF until his env line) -> his SQL + WEB lines -> my live Chrome look (Chrome registers, refresh works, Firefox untouched) -> GREEN for observe -> enforce only on his word.
