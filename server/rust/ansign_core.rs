// ansign_core — P4 AW-R52-A (Rule 52): pure rules of the SIGNED ANSWER of the awam Rust engine. std-only (the installer compiles it with plain rustc --test).
// What it fixes: which doors are signed, the exact bytes that are signed, the header that carries the two signatures, the time window.
// The signing itself (Ed25519 AND ML-DSA-65, FIPS 204) lives in ansign_glue.rs; the browser checks both in the Rust WASM kernel (web-wasm/src/answer.rs).
// Same message on both sides: "anexo-awam-answer-v1\nMETHOD\nPATH\nNONCE\nTS\nsha256hex(body)". The NONCE is chosen by the browser for ONE call, so an answer
// to another call can never be replayed for this one (the same pattern as the Resolution Hub answer, written fresh for awam, nothing imported).

pub const DOMAIN: &str = "anexo-awam-answer-v1";
/// FIPS 204 context of the ML-DSA-65 signature (domain separation): nothing else signed with the same key can pass as an awam answer.
pub const PQ_CTX: &[u8] = b"anexo-awam-answer-v1";
pub const ALG: &str = "ed25519+ml-dsa-65";
pub const HEADER_VERSION: &str = "v1";
/// Browser clock and server clock may differ: the answer time must lie inside this window (seconds), both ways.
pub const SKEW_S: i64 = 120;
/// The request header that carries the one-call nonce; its presence is what asks for a signature.
pub const NONCE_HEADER: &str = "x-ax-nonce";
/// The response header that carries the two signatures.
pub const SIG_HEADER: &str = "x-ax-sig";
/// Path of the public key page (GET): the keys are public by design.
pub const KEYS_PATH: &str = "/rpc/answer-keys";
/// Largest answer that is buffered for signing (bytes); a bigger answer goes out UNSIGNED and the browser refuses it (fail closed).
pub const MAX_BODY: usize = 4 * 1024 * 1024;

/// P4-4 (his word 11 Dec 2026: HMAC is part of the answer check). Besides the two signatures every answer of a signed door that carried a session ticket also carries
/// ONE header x-ax-mac = v1.<hex of HMAC-SHA256>. The key is the E90 session key of that ticket (the same key the browser kernel already uses to tag its requests);
/// the MAC covers the same six lines as the signatures PLUS the whole x-ax-sig header, so the body, the call, the nonce, the time and both signatures are tied to this session.
pub const MAC_DOMAIN: &str = "anexo-awam-answer-mac-v1";
/// The request header that carries the session ticket (E90) of the browser; without it no MAC is made and the verified screens say "Data unavailable".
pub const TICKET_HEADER: &str = "x-ax-ticket";
/// The response header that carries the HMAC.
pub const MAC_HEADER: &str = "x-ax-mac";
pub const MAC_VERSION: &str = "v1";

/// A ticket is the E90 text "v1.<uuid>.<exp>.<nonce>.<kid>.<tag>": six dot parts, letters, digits, dot, hyphen, underscore, at most 400 bytes. The database checks the rest.
pub fn valid_ticket(t: &str) -> bool {
    t.len() >= 20 && t.len() <= 400 && t.split('.').count() == 6 && t.bytes().all(|b| b.is_ascii_alphanumeric() || matches!(b, b'.' | b'-' | b'_'))
}

/// A host name for the ticket check: lowercase letters, digits, dot, hyphen, 1 to 253 bytes.
pub fn valid_host(h: &str) -> bool {
    !h.is_empty() && h.len() <= 253 && h.bytes().all(|b| b.is_ascii_lowercase() || b.is_ascii_digit() || matches!(b, b'.' | b'-'))
}

/// The exact bytes the HMAC covers: the six signed lines, then the whole x-ax-sig header.
pub fn mac_message(method: &str, path: &str, nonce: &str, ts: i64, body_sha256_hex: &str, sig_header: &str) -> String {
    format!("{MAC_DOMAIN}\n{}\n{path}\n{nonce}\n{ts}\n{body_sha256_hex}\n{sig_header}", method.to_ascii_uppercase())
}

/// "v1.<64 lowercase hex>"
pub fn format_mac(mac_hex: &str) -> String {
    format!("{MAC_VERSION}.{mac_hex}")
}

/// The 64 hex characters of a MAC header; anything else (version, length, upper case) is refused.
pub fn parse_mac(h: &str) -> Option<&str> {
    let hex = h.strip_prefix("v1.")?;
    (hex.len() == 64 && hex.bytes().all(|b| b.is_ascii_digit() || (b'a'..=b'f').contains(&b))).then_some(hex)
}

/// The doors that are signed (his word 13 Dec 2026: the whole Business website, WebTransport first with the signed HTTP/3 call as the fallback). The areas are the Rust areas the Business
/// screens use. Doors with no area here (auth, kernel, locale, chat, public booking, public status) are NOT signed; a public door never carries a nonce, so it is never asked to be.
/// The trailing dot is part of the prefix: "/rpc/organisation.x" is NOT an Org door. src/lib/answer-verify.ts VERIFIED_PREFIXES must equal this list (a test keeps both equal).
/// THE SEAL (his word 13 Dec 2026: ADD SHA-256 + SHA-512 to the proofs, keep what is written). A fourth proof beside the two signatures and the HMAC-SHA256:
/// HMAC-SHA512 with the session key over the SHA-256 AND the SHA-512 of the answer bytes, the whole signature text and the whole mac text. RFC 9530 names sha-256 and
/// sha-512 as the two active digest algorithms; here both are bound to the call (door, nonce, time) and to the other proofs, so none of them can be swapped alone.
pub const SEAL_DOMAIN: &str = "anexo-awam-answer-seal-v2";
/// Response header (HTTP/3 road) and frame key (WebTransport road) of the seal: "v2.<128 lowercase hex>".
pub const SEAL_HEADER: &str = "x-ax-seal";
pub const SEAL_VERSION: &str = "v2";
/// What the key page says when the engine seals its answers (the browser then REQUIRES the seal).
pub const SEAL_ALG: &str = "hmac-sha512(sha-256+sha-512)";

/// The exact text the seal covers. The browser kernel rebuilds it from its own two digests of the bytes it received.
pub fn seal_message(method: &str, path: &str, nonce: &str, ts: i64, body_sha256_hex: &str, body_sha512_hex: &str, sig_header: &str, mac_header: &str) -> String {
    format!("{SEAL_DOMAIN}\n{method}\n{path}\n{nonce}\n{ts}\n{body_sha256_hex}\n{body_sha512_hex}\n{sig_header}\n{mac_header}")
}

pub fn format_seal(seal_hex: &str) -> String {
    format!("{SEAL_VERSION}.{seal_hex}")
}

/// "v2.<128 lowercase hex>" gives the hex part; anything else gives None.
pub fn parse_seal(h: &str) -> Option<&str> {
    let hex = h.strip_prefix("v2.")?;
    (hex.len() == 128 && hex.bytes().all(|b| b.is_ascii_digit() || (b'a'..=b'f').contains(&b))).then_some(hex)
}

/// The first signed doors (P4 dashboard, ORG-S1 Org).
const SIGNED_PREFIXES: &[&str] = &["/rpc/dashboard.", "/rpc/org."];
/// WT-ALL (13 Dec 2026): the other Rust areas of the Business screens.
const SIGNED_AREAS: &[&str] = &["/rpc/mail.", "/rpc/calendar.", "/rpc/crm.", "/rpc/work.", "/rpc/people.", "/rpc/analytics.", "/rpc/team.", "/rpc/security.", "/rpc/contacts.", "/rpc/workspace.", "/rpc/storage.", "/rpc/companies.", "/rpc/search.", "/rpc/file.", "/rpc/session.", "/rpc/me."];
/// Wave B1 (13 Dec 2026, AW-FOUNDATION): the settings doors joined the signed areas (security. and crm. already are). Equal to AREA_B1 in src/lib/answer-verify.ts (a test keeps them equal).
const SIGNED_AREAS_B: &[&str] = &["/rpc/settings."];

/// S1b (13 Dec 2026): the two sign-in doors that run BEFORE a session exists. Exact paths only (never a prefix), so auth.session and every
/// other auth.* door stay unsigned. Their answers carry the two signatures over the browser's nonce; the mac and seal need a session key,
/// which a sign-in call cannot have yet (the browser checks both signatures with the kernel and asks for no mac).
/// S2 and S3 (13 Dec 2026, his word: T1 to T6 in one go): every other door that runs before a session exists is signed the same way: sign-up, the review request,
/// forgot and reset password, the sign-in link, and the passkey and recovery-code sign-in (SIGNED_EXACT_S2; the two doors of S1b keep their own list).
pub const SIGNED_EXACT: &[&str] = &["/rpc/auth.login", "/rpc/auth.refresh"];
pub const SIGNED_EXACT_S2: &[&str] = &["/rpc/auth.signup", "/rpc/auth.signup.appeal", "/rpc/auth.forgot", "/rpc/auth.reset", "/rpc/auth.link.send", "/rpc/auth.link.verify", "/rpc/auth.passkey.options", "/rpc/auth.passkey.verify", "/rpc/auth.recovery.redeem"];
/// The passkey doors that need a session (status, list, add, remove, new recovery codes): exact paths, four proofs when the call carries its session ticket.
/// auth.session (the session read of every page load) is NOT here on purpose: it must answer even when a browser has no kernel.
/// S4 (16 Dec 2026): the social / PKCE sign-in callback, signed like every other door before sign-in (exact path).
pub const SIGNED_EXACT_S4: &[&str] = &["/rpc/auth.oauth.callback"];
pub const SIGNED_EXACT_AFTER: &[&str] = &["/rpc/auth.passkey.status", "/rpc/auth.passkey.list", "/rpc/auth.passkey.delete", "/rpc/auth.passkey.register.options", "/rpc/auth.passkey.register.verify", "/rpc/auth.recovery.generate"];

/// F6 "Verified price only" (his 17 Dec 2026 00:38 PKT word): the answer that carries the person's own plan and price is signed
/// (Ed25519 AND ML-DSA-65, HMAC, SHA-256 + SHA-512 seal) so the Billing page shows a price only after the kernel checked it.
/// Exact door only, never a prefix: the checkout and plan-change doors are not touched (billing-sync, his NO TOUCH word).
/// B1 line 26 (21 Dec 2026, his word "PEHLE B1 KER LETE HAIN"): the checkout-done answer billing.settle (settled, state, verifying) also carries the four proofs.
pub const SIGNED_EXACT_PRICE: &[&str] = &["/rpc/billing.subscription", "/rpc/billing.receipts", "/rpc/billing.receipt", "/rpc/billing.settle", "/rpc/billing.rhythm"];
/// M3 (21 Dec 2026): the customer's own Move-In doors (his deal, his answers, his reply to the written plan) carry the four proofs. Exact names only;
/// equal to MOVEIN_VERIFIED in src/lib/answer-verify.ts (a test keeps them equal). The founder Move-In doors and the public ones are NOT in this list.
pub const SIGNED_EXACT_MOVEIN: &[&str] = &["/rpc/movein.deal", "/rpc/movein.answers.set", "/rpc/movein.plan.reply", "/rpc/movein.receipts", "/rpc/movein.receipt"];
pub fn is_signed_path(path: &str) -> bool {
    SIGNED_EXACT_MOVEIN.contains(&path) || SIGNED_EXACT_PRICE.contains(&path) || SIGNED_EXACT.contains(&path) || SIGNED_EXACT_S2.contains(&path) || SIGNED_EXACT_S4.contains(&path) || SIGNED_EXACT_AFTER.contains(&path) || SIGNED_PREFIXES.iter().chain(SIGNED_AREAS.iter()).chain(SIGNED_AREAS_B.iter()).any(|p| path.starts_with(p)) && path.len() <= 128 && path.bytes().all(|b| b.is_ascii_alphanumeric() || matches!(b, b'/' | b'.' | b'-' | b'_'))
}

/// A nonce is exactly 32 lowercase hex characters (16 random bytes from the browser).
pub fn valid_nonce(n: &str) -> bool {
    n.len() == 32 && n.bytes().all(|b| b.is_ascii_digit() || (b'a'..=b'f').contains(&b))
}

/// A key id is exactly 16 lowercase hex characters (first 8 bytes of SHA-256 over the Ed25519 key followed by the ML-DSA-65 key).
pub fn valid_kid(k: &str) -> bool {
    k.len() == 16 && k.bytes().all(|b| b.is_ascii_digit() || (b'a'..=b'f').contains(&b))
}

/// True when `ts` lies inside the window around `now` (both in whole seconds).
pub fn within_window(now: i64, ts: i64) -> bool {
    (now - ts).abs() <= SKEW_S
}

/// The exact bytes that are signed. `body_sha256_hex` is the lowercase hex SHA-256 of the answer body bytes exactly as sent.
pub fn message(method: &str, path: &str, nonce: &str, ts: i64, body_sha256_hex: &str) -> String {
    format!("{DOMAIN}\n{}\n{path}\n{nonce}\n{ts}\n{body_sha256_hex}", method.to_ascii_uppercase())
}

pub fn hex_encode(b: &[u8]) -> String {
    let mut s = String::with_capacity(b.len() * 2);
    for x in b {
        s.push(char::from_digit((x >> 4) as u32, 16).unwrap_or('0'));
        s.push(char::from_digit((x & 15) as u32, 16).unwrap_or('0'));
    }
    s
}

const B64: &[u8; 64] = b"ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-_";

/// base64url without padding.
pub fn b64url_encode(b: &[u8]) -> String {
    let mut out = String::with_capacity(b.len().div_ceil(3) * 4);
    for c in b.chunks(3) {
        let n = (c[0] as u32) << 16 | (*c.get(1).unwrap_or(&0) as u32) << 8 | *c.get(2).unwrap_or(&0) as u32;
        out.push(B64[(n >> 18) as usize & 63] as char);
        out.push(B64[(n >> 12) as usize & 63] as char);
        if c.len() > 1 { out.push(B64[(n >> 6) as usize & 63] as char); }
        if c.len() > 2 { out.push(B64[n as usize & 63] as char); }
    }
    out
}

/// base64url without padding; anything else (padding, wrong alphabet, a dangling character) is refused.
pub fn b64url_decode(s: &str) -> Option<Vec<u8>> {
    let val = |c: u8| B64.iter().position(|x| *x == c).map(|p| p as u32);
    let mut out = Vec::with_capacity(s.len() * 3 / 4);
    let (mut acc, mut bits) = (0u32, 0u32);
    for &c in s.as_bytes() {
        acc = (acc << 6) | val(c)?;
        bits += 6;
        if bits >= 8 {
            bits -= 8;
            out.push((acc >> bits) as u8);
            acc &= (1 << bits) - 1;
        }
    }
    if bits >= 6 { return None; }
    Some(out)
}

/// "v1.<kid>.<ts>.<ed25519 signature b64url>.<ml-dsa-65 signature b64url>"
pub fn format_header(kid: &str, ts: i64, ed_sig: &[u8], pq_sig: &[u8]) -> String {
    format!("{HEADER_VERSION}.{kid}.{ts}.{}.{}", b64url_encode(ed_sig), b64url_encode(pq_sig))
}

/// Splits a header into (kid, ts, ed signature, pq signature). Exactly five parts, version v1, valid kid, whole-number ts, both signatures non-empty.
pub fn parse_header(h: &str) -> Option<(String, i64, Vec<u8>, Vec<u8>)> {
    let p: Vec<&str> = h.split('.').collect();
    if p.len() != 5 || p[0] != HEADER_VERSION || !valid_kid(p[1]) { return None; }
    let ts: i64 = p[2].parse().ok()?;
    let (ed, pq) = (b64url_decode(p[3])?, b64url_decode(p[4])?);
    if ed.is_empty() || pq.is_empty() { return None; }
    Some((p[1].to_string(), ts, ed, pq))
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn dashboard_doors_are_signed_others_are_not() {
        assert!(is_signed_path("/rpc/dashboard.summary"));
        assert!(is_signed_path("/rpc/dashboard.ai-usage"));
        assert!(is_signed_path("/rpc/mail.list"), "mail is a signed area now");
        assert!(!is_signed_path("/rpc/booking.public.book"), "a public door is never signed");
        assert!(!is_signed_path("/rpc/auth.session") && !is_signed_path("/rpc/kernel.ticket") && !is_signed_path("/rpc/locale.bundle"));
        assert!(!is_signed_path("/rpc/mailx.list"), "a look-alike area name is not signed");
        // AW-SIGNIN S1 (13 Dec 2026): the sign-in session doors are signed; the session read of every page load (auth.session) and look-alike names are not
        assert!(is_signed_path("/rpc/session.list") && is_signed_path("/rpc/session.end"));
        assert!(!is_signed_path("/rpc/sessions.list") && !is_signed_path("/rpc/session") && !is_signed_path("/rpc/sessionx.end"));
        assert!(!is_signed_path("/rpc/dashboard"));
        assert!(is_signed_path("/rpc/movein.deal") && is_signed_path("/rpc/movein.answers.set") && is_signed_path("/rpc/movein.plan.reply"), "M3: the customer's Move-In doors are signed");
        assert!(is_signed_path("/rpc/movein.receipts") && is_signed_path("/rpc/movein.receipt") && !is_signed_path("/rpc/movein.receipt.x"), "M4: the receipt doors are signed, exact names only");
        assert!(is_signed_path("/rpc/billing.receipts") && is_signed_path("/rpc/billing.receipt") && !is_signed_path("/rpc/billing.receiptx") && !is_signed_path("/rpc/billing.state"), "payment receipts: signed, exact names only");
        assert!(is_signed_path("/rpc/billing.settle") && !is_signed_path("/rpc/billing.settlex") && !is_signed_path("/rpc/billing.settle/") && !is_signed_path("/rpc/billing.claimGuest"), "B1: the checkout-done answer is signed, exact name only");
        assert!(!is_signed_path("/rpc/movein.capacity") && !is_signed_path("/rpc/movein.request") && !is_signed_path("/rpc/founder.movein.deal") && !is_signed_path("/rpc/movein.dealx") && !is_signed_path("/rpc/movein.answers"), "M3: exact names only; public and founder doors are not in the list");
        assert!(is_signed_path("/rpc/auth.login") && is_signed_path("/rpc/auth.refresh"), "the two sign-in doors are signed (S1b)");
        assert!(!is_signed_path("/rpc/auth.login2") && !is_signed_path("/rpc/auth.loginx") && !is_signed_path("/rpc/auth.refreshes"), "exact paths only");
        assert!(!is_signed_path("/rpc/auth.session") && !is_signed_path("/rpc/auth.mfa") && !is_signed_path("/rpc/auth.signupx"), "the session read and look-alike names stay unsigned");
        // S2 and S3: every door before sign-in and the passkey doors are signed, by exact path
        for p in ["auth.signup", "auth.signup.appeal", "auth.forgot", "auth.reset", "auth.link.send", "auth.link.verify", "auth.oauth.callback", "auth.passkey.options", "auth.passkey.verify", "auth.recovery.redeem",
                  "auth.passkey.status", "auth.passkey.list", "auth.passkey.delete", "auth.passkey.register.options", "auth.passkey.register.verify", "auth.recovery.generate"] {
            assert!(is_signed_path(&format!("/rpc/{p}")), "{p}");
            assert!(!is_signed_path(&format!("/rpc/{p}x")) && !is_signed_path(&format!("/rpc/{p}.x")) || p == "auth.signup", "{p}: exact only");
        }
        assert!(!is_signed_path("/rpc/auth.passkey.") && !is_signed_path("/rpc/auth.passkey.statusx") && !is_signed_path("/rpc/auth.recovery"));
        // the account doors after sign-in (me.*) are a signed area; a look-alike is not
        assert!(is_signed_path("/rpc/me.password.change") && is_signed_path("/rpc/me.recovery.get"));
        assert!(!is_signed_path("/rpc/me") && !is_signed_path("/rpc/mex.password.change") && !is_signed_path("/rpc/meta.x"));
        // wave B1: the settings doors are a signed area; a look-alike is not
        assert!(is_signed_path("/rpc/settings.drift") && is_signed_path("/rpc/settings.schedule") && is_signed_path("/rpc/settings.list"));
        assert!(!is_signed_path("/rpc/settings") && !is_signed_path("/rpc/settingsx.drift") && !is_signed_path("/rpc/setting.drift"));
        // ORG-S1: every Org door is signed, a look-alike name or the bare prefix is not
        assert!(is_signed_path("/rpc/org.overview"));
        assert!(is_signed_path("/rpc/org.members.revoke"));
        assert!(is_signed_path("/rpc/org.breakGlass.grant"));
        assert!(!is_signed_path("/rpc/org"));
        assert!(!is_signed_path("/rpc/organisation.list"));
        assert!(!is_signed_path("/rpc/org.overview?x=1"));
        assert!(!is_signed_path(&format!("/rpc/org.{}", "a".repeat(200))));
        assert!(!is_signed_path("/rpc/dashboard.summary?x=1"));
        assert!(!is_signed_path("/rpc/dashboard.sum mary"));
        assert!(!is_signed_path(&format!("/rpc/dashboard.{}", "a".repeat(200))));
    }

    #[test]
    fn nonce_and_kid_have_one_exact_shape() {
        assert!(valid_nonce("0123456789abcdef0123456789abcdef"));
        assert!(!valid_nonce("0123456789ABCDEF0123456789abcdef"));
        assert!(!valid_nonce("0123456789abcdef0123456789abcde"));
        assert!(!valid_nonce("0123456789abcdef0123456789abcdeg"));
        assert!(valid_kid("0011223344556677"));
        assert!(!valid_kid("00112233445566"));
        assert!(!valid_kid("001122334455667G"));
    }

    #[test]
    fn window_is_two_sided() {
        assert!(within_window(1000, 1000));
        assert!(within_window(1000, 1000 - SKEW_S));
        assert!(within_window(1000, 1000 + SKEW_S));
        assert!(!within_window(1000, 1000 - SKEW_S - 1));
        assert!(!within_window(1000, 1000 + SKEW_S + 1));
    }

    #[test]
    fn message_is_the_fixed_six_lines() {
        let m = message("post", "/rpc/dashboard.summary", "0123456789abcdef0123456789abcdef", 1_700_000_000, "ab");
        assert_eq!(m, "anexo-awam-answer-v1\nPOST\n/rpc/dashboard.summary\n0123456789abcdef0123456789abcdef\n1700000000\nab");
        assert_eq!(m.lines().count(), 6);
    }

    #[test]
    fn base64url_round_trips_and_refuses_padding() {
        for n in 0..40usize {
            let v: Vec<u8> = (0..n).map(|i| (i * 7 + 3) as u8).collect();
            assert_eq!(b64url_decode(&b64url_encode(&v)).unwrap(), v);
        }
        assert!(b64url_decode("AA==").is_none());
        assert!(b64url_decode("A").is_none());
        assert!(b64url_decode("A+/A").is_none());
        assert_eq!(hex_encode(&[0, 15, 255]), "000fff");
    }

    #[test]
    fn header_round_trips_and_refuses_damage() {
        let h = format_header("0011223344556677", 1_700_000_000, &[1, 2, 3], &[4, 5, 6, 7]);
        let (k, ts, e, p) = parse_header(&h).unwrap();
        assert_eq!((k.as_str(), ts, e, p), ("0011223344556677", 1_700_000_000, vec![1, 2, 3], vec![4, 5, 6, 7]));
        assert!(parse_header("v2.0011223344556677.1.AQID.BAUG").is_none());
        assert!(parse_header("v1.0011223344556677.1.AQID").is_none());
        assert!(parse_header("v1.0011223344556677.x.AQID.BAUG").is_none());
        assert!(parse_header("v1.0011223344556677.1..BAUG").is_none());
        assert!(parse_header("v1.short.1.AQID.BAUG").is_none());
    }
    #[test]
    fn mac_rules_have_one_exact_shape() {
        let m = mac_message("post", "/rpc/dashboard.summary", "0123456789abcdef0123456789abcdef", 1_700_000_000, "ab", "v1.k.1.e.p");
        assert_eq!(m.lines().count(), 7);
        assert!(m.starts_with("anexo-awam-answer-mac-v1\nPOST\n/rpc/dashboard.summary\n"));
        assert!(m.ends_with("\nab\nv1.k.1.e.p"), "the whole signature header is covered");
        let hex = "0".repeat(64);
        assert_eq!(parse_mac(&format_mac(&hex)), Some(hex.as_str()));
        assert!(parse_mac("v2.".to_string().as_str()).is_none());
        assert!(parse_mac(&format!("v1.{}", "0".repeat(63))).is_none());
        assert!(parse_mac(&format!("v1.{}", "A".repeat(64))).is_none());
        assert!(parse_mac(&format!("v0.{hex}")).is_none());
    }

    #[test]
    fn ticket_and_host_shapes_are_strict() {
        assert!(valid_ticket("v1.11111111-2222-3333-4444-555555555555.1700000900.00112233aabbccdd.kid1.deadbeef"));
        assert!(!valid_ticket("v1.too.few.parts"));
        assert!(!valid_ticket("v1.11111111-2222-3333-4444-555555555555.1700000900.00112233aabbccdd.kid1.dead beef"));
        assert!(!valid_ticket(&format!("v1.{}.1.2.3.4", "a".repeat(400))));
        assert!(valid_host("anexomail.com") && valid_host("a-b.c1.example.com"));
        assert!(!valid_host("") && !valid_host("Anexomail.com") && !valid_host("a b") && !valid_host("a/b") && !valid_host(&"a".repeat(254)));
    }

    #[test]
    fn seal_text_and_shape() {
        let m = seal_message("POST", "/rpc/org.overview", "00112233445566778899aabbccddeeff", 1_700_000_000, "aa", "bb", "v1.k.1.a.b", "v1.cc");
        assert_eq!(m, "anexo-awam-answer-seal-v2\nPOST\n/rpc/org.overview\n00112233445566778899aabbccddeeff\n1700000000\naa\nbb\nv1.k.1.a.b\nv1.cc");
        let hex = "0f".repeat(64);
        assert_eq!(parse_seal(&format_seal(&hex)), Some(hex.as_str()));
        assert!(parse_seal(&format!("v1.{hex}")).is_none(), "the mac version is not a seal");
        assert!(parse_seal(&format!("v2.{}", "0f".repeat(32))).is_none(), "a SHA-256 sized tag is not a seal");
        assert!(parse_seal(&format!("v2.{}", "0F".repeat(64))).is_none(), "upper case is refused");
        assert!(parse_seal("v2.").is_none() && parse_seal("").is_none());
    }
}
