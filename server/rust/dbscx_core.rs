// ============================================================================
// dbscx_core.rs — the rules of DEVICE BOUND SESSIONS on the awam site (P7-AUTH AW-SIGNIN, sub-phase T7, 14 Dec 2026).
// The W3C Device Bound Session Credentials way, written from the standard itself (awam's own code; nothing is imported from another lane):
//   * a sign-in answer carries   Secure-Session-Registration: (ES256);path="/rpc/dbsc.start";challenge="...";authorization="..."
//   * the browser makes a key in the device's secure hardware and POSTs a proof (a JWT, typ dbsc+jwt, ES256) that carries the public key,
//     the challenge (jti) and a COPY of the authorization value;
//   * later, when the short-lived cookie is gone, the browser POSTs to /rpc/dbsc.refresh with Sec-Secure-Session-Id and a new proof; 403 + a challenge = try again.
// The awam site has NO session cookie (the token lives in the page), so the sign-in session is named by the standard's own `authorization` value:
// an HMAC over the sign-in session id and an expiry. It names no token and no address.
// This file is pure and std only (no clock, no file, no network, no crate): every function gets the time, and the MAC is handed in by the glue
// (HMAC-SHA256 with the server key, compared in constant time). Tested with `rustc --test`. The proof JWT itself is read in dbscx_glue.rs (it needs a JSON reader).
// ============================================================================

/// The MAC of a text as lower hex (the glue gives HMAC-SHA256 with the server key). None = no key.
pub type MacFn<'a> = &'a dyn Fn(&str) -> Option<String>;
/// (text, mac as hex) -> true only when the MAC is right (the glue compares in constant time).
pub type MacOk<'a> = &'a dyn Fn(&str, &str) -> bool;

pub const REG_PATH: &str = "/rpc/dbsc.start";
pub const REFRESH_PATH: &str = "/rpc/dbsc.refresh";
pub const COOKIE: &str = "__Host-anx_dbsc";
/// The bound cookie lives ten minutes; the browser proves the key again after that.
pub const COOKIE_TTL: i64 = 600;
/// A challenge must be answered within two minutes (the browser may cache one; a stale one gets 403 and a fresh one).
pub const CHALLENGE_TTL: i64 = 120;
/// The authorization value of a sign-in answer must be used within five minutes.
pub const AUTHZ_TTL: i64 = 300;
/// A proof is a small JWT; anything larger is refused before it is parsed.
pub const MAX_PROOF: usize = 8192;

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum Mode {
    /// no header on a sign-in answer, the two doors answer 404
    Off,
    /// sessions are bound and recorded; nobody is ever refused
    Observe,
    /// (later, on his word) a bound session must also show its bound cookie
    Enforce,
}

/// AWAM_DBSC = off (default) | observe | enforce. Anything else is OFF: a typing mistake never switches a lock on.
pub fn mode_of(v: Option<&str>) -> Mode {
    match v.map(|s| s.trim().to_ascii_lowercase()).as_deref() {
        Some("observe") => Mode::Observe,
        Some("enforce") => Mode::Enforce,
        _ => Mode::Off,
    }
}

pub fn hex(b: &[u8]) -> String {
    let mut s = String::with_capacity(b.len() * 2);
    for x in b {
        s.push(char::from_digit((x >> 4) as u32, 16).unwrap_or('0'));
        s.push(char::from_digit((x & 15) as u32, 16).unwrap_or('0'));
    }
    s
}

pub fn is_uuid(s: &str) -> bool {
    let b = s.as_bytes();
    b.len() == 36 && b.iter().enumerate().all(|(i, c)| if matches!(i, 8 | 13 | 18 | 23) { *c == b'-' } else { c.is_ascii_hexdigit() })
}

// ---- the authorization value: a1.<sid>.<exp>.<mac> ------------------------------------------------------------------

pub fn authz_make(mac: MacFn, sid: &str, now: i64) -> Option<String> {
    if !is_uuid(sid) {
        return None;
    }
    let sid = sid.to_ascii_lowercase();
    let exp = now + AUTHZ_TTL;
    let mac = mac(&format!("anexo-awam-dbsc-authz-v1\n{sid}\n{exp}"))?;
    Some(format!("a1.{sid}.{exp}.{mac}"))
}

/// The sign-in session id inside a good, unexpired authorization value. None for anything else.
pub fn authz_check(ok: MacOk, v: &str, now: i64) -> Option<String> {
    if v.len() > 200 {
        return None;
    }
    let p: Vec<&str> = v.split('.').collect();
    if p.len() != 4 || p[0] != "a1" || !is_uuid(p[1]) || p[1] != p[1].to_ascii_lowercase() {
        return None;
    }
    let exp: i64 = p[2].parse().ok()?;
    if exp < now || exp > now + AUTHZ_TTL + 5 {
        return None;
    }
    if !ok(&format!("anexo-awam-dbsc-authz-v1\n{}\n{exp}", p[1]), p[3]) {
        return None;
    }
    Some(p[1].to_string())
}

// ---- the challenge: c1.<step>.<exp>.<nonce>.<mac>, bound to its step (r = registration, f = refresh) and its subject ---

pub fn challenge_make(mac: MacFn, step: char, subject: &str, now: i64, nonce_hex: &str) -> Option<String> {
    if !matches!(step, 'r' | 'f') || !is_uuid(subject) || nonce_hex.len() != 32 || !nonce_hex.bytes().all(|c| matches!(c, b'0'..=b'9' | b'a'..=b'f')) {
        return None;
    }
    let exp = now + CHALLENGE_TTL;
    let mac = mac(&format!("anexo-awam-dbsc-challenge-v1\n{step}\n{}\n{exp}\n{nonce_hex}", subject.to_ascii_lowercase()))?;
    Some(format!("c1.{step}.{exp}.{nonce_hex}.{mac}"))
}

/// True only for a challenge this server made, for THIS step and THIS subject, that has not expired. (One use is the database's rule.)
pub fn challenge_check(ok: MacOk, v: &str, step: char, subject: &str, now: i64) -> bool {
    if v.len() > 200 {
        return false;
    }
    let p: Vec<&str> = v.split('.').collect();
    if p.len() != 5 || p[0] != "c1" || p[1].len() != 1 || p[1].chars().next() != Some(step) {
        return false;
    }
    let Ok(exp) = p[2].parse::<i64>() else { return false };
    if exp < now || exp > now + CHALLENGE_TTL + 5 {
        return false;
    }
    ok(&format!("anexo-awam-dbsc-challenge-v1\n{step}\n{}\n{exp}\n{}", subject.to_ascii_lowercase(), p[3]), p[4])
}

// ---- the bound cookie: k1.<bid>.<exp>.<mac> -------------------------------------------------------------------------

pub fn cookie_make(mac: MacFn, bid: &str, now: i64) -> Option<String> {
    if !is_uuid(bid) {
        return None;
    }
    let bid = bid.to_ascii_lowercase();
    let exp = now + COOKIE_TTL;
    let mac = mac(&format!("anexo-awam-dbsc-cookie-v1\n{bid}\n{exp}"))?;
    Some(format!("k1.{bid}.{exp}.{mac}"))
}

/// The binding id inside a good, unexpired bound cookie.
pub fn cookie_check(ok: MacOk, v: &str, now: i64) -> Option<String> {
    if v.len() > 200 {
        return None;
    }
    let p: Vec<&str> = v.split('.').collect();
    if p.len() != 4 || p[0] != "k1" || !is_uuid(p[1]) {
        return None;
    }
    let exp: i64 = p[2].parse().ok()?;
    if exp < now || exp > now + COOKIE_TTL + 5 {
        return None;
    }
    if !ok(&format!("anexo-awam-dbsc-cookie-v1\n{}\n{exp}", p[1]), p[3]) {
        return None;
    }
    Some(p[1].to_string())
}

pub fn set_cookie(value: &str) -> String {
    format!("{COOKIE}={value}; Max-Age={COOKIE_TTL}; Path=/; Secure; HttpOnly; SameSite=Strict")
}

pub fn clear_cookie() -> String {
    format!("{COOKIE}=; Max-Age=0; Path=/; Secure; HttpOnly; SameSite=Strict")
}

// ---- the headers and the session instructions -----------------------------------------------------------------------

/// Every value this file puts into a structured-field string is made of these characters only, so no escaping is ever needed.
fn sf_safe(s: &str) -> bool {
    !s.is_empty() && s.len() <= 200 && s.bytes().all(|c| c.is_ascii_alphanumeric() || matches!(c, b'.' | b'-' | b'_'))
}

/// ES256 ONLY: RS256 and "none" are never offered.
pub fn registration_header(challenge: &str, authorization: &str) -> Option<String> {
    if !sf_safe(challenge) || !sf_safe(authorization) {
        return None;
    }
    Some(format!("(ES256);path=\"{REG_PATH}\";challenge=\"{challenge}\";authorization=\"{authorization}\""))
}

pub fn challenge_header(challenge: &str, bid: &str) -> Option<String> {
    if !sf_safe(challenge) || !is_uuid(bid) {
        return None;
    }
    Some(format!("\"{challenge}\";id=\"{}\"", bid.to_ascii_lowercase()))
}

/// Sec-Secure-Session-Id is a structured-field string: "uuid" (parameters after it are ignored). A bare uuid is accepted too.
pub fn parse_session_id(h: &str) -> Option<String> {
    let t = h.trim();
    let v = if let Some(r) = t.strip_prefix('"') { &r[..r.find('"')?] } else { t.split(';').next()?.trim() };
    if is_uuid(v) {
        Some(v.to_ascii_lowercase())
    } else {
        None
    }
}

// ---- the pieces of a proof that need no JSON reader ------------------------------------------------------------------

fn b64url_val(c: u8) -> Option<u8> {
    match c {
        b'A'..=b'Z' => Some(c - b'A'),
        b'a'..=b'z' => Some(c - b'a' + 26),
        b'0'..=b'9' => Some(c - b'0' + 52),
        b'-' => Some(62),
        b'_' => Some(63),
        _ => None,
    }
}

pub fn b64url_decode(s: &str) -> Option<Vec<u8>> {
    let t = s.trim_end_matches('=');
    if t.len() > MAX_PROOF || t.len() % 4 == 1 {
        return None;
    }
    let mut out = Vec::with_capacity(t.len() * 3 / 4 + 3);
    let (mut acc, mut bits) = (0u32, 0u32);
    for c in t.bytes() {
        acc = (acc << 6) | b64url_val(c)? as u32;
        bits += 6;
        if bits >= 8 {
            bits -= 8;
            out.push(((acc >> bits) & 0xff) as u8);
        }
    }
    Some(out)
}

pub fn coord_ok(s: &str) -> bool {
    s.len() == 43 && s.bytes().all(|c| b64url_val(c).is_some())
}

/// The uncompressed P-256 point (0x04 || x || y) of a key, for the signature check.
pub fn point_of(x: &str, y: &str) -> Option<Vec<u8>> {
    let (xb, yb) = (b64url_decode(x)?, b64url_decode(y)?);
    if xb.len() != 32 || yb.len() != 32 {
        return None;
    }
    let mut p = Vec::with_capacity(65);
    p.push(4u8);
    p.extend_from_slice(&xb);
    p.extend_from_slice(&yb);
    Some(p)
}

/// The path and the one-call nonce under which the server signs the receipt of a binding (Ed25519 AND ML-DSA-65).
pub fn receipt_path(bid: &str) -> String {
    format!("/dbsc/bind/{bid}")
}
pub fn receipt_nonce(thumb256: &str) -> Option<String> {
    if thumb256.len() == 64 && thumb256.bytes().all(|c| matches!(c, b'0'..=b'9' | b'a'..=b'f')) {
        Some(thumb256[..32].to_string())
    } else {
        None
    }
}

/// HTTP status of a refusal of the binding door. A 4xx other than 403 tells the browser that no session was made.
pub fn register_status(code: &str) -> u16 {
    match code {
        "already_bound" => 409,
        "too_many" => 429,
        "session_not_found" => 401,
        _ => 400,
    }
}

// ── ENFORCE (his 24 Dec 2026 07:39 word: "ENFORCE IT NOW ... CHAIRMAN ORDER"; SQL E273 section 4j) ─────────────────────────────────────────
/// The bound cookie out of a Cookie header (exact name, first one wins); None when it is not there or has a shape no cookie of ours has.
pub fn cookie_from_header(h: &str) -> Option<&str> {
    h.split(';').map(str::trim).find_map(|kv| kv.strip_prefix(COOKIE).and_then(|r| r.strip_prefix('='))).filter(|v| !v.is_empty() && v.len() <= 256 && v.bytes().all(|b| b.is_ascii_alphanumeric() || b == b'.' || b == b'-' || b == b'_'))
}

/// When enforce was switched on (written by dbsc-mode.sh as 2026-12-24T03:10:00Z). Any other shape => None => only sessions that showed their cookie are held.
pub fn enforce_from_ok(v: &str) -> Option<&str> {
    let b = v.as_bytes();
    let digit = |i: usize| b[i].is_ascii_digit();
    if b.len() == 20 && [0, 1, 2, 3, 5, 6, 8, 9, 11, 12, 14, 15, 17, 18].iter().all(|&i| digit(i)) && b[4] == b'-' && b[7] == b'-' && b[10] == b'T' && b[13] == b':' && b[16] == b':' && b[19] == b'Z' {
        Some(v)
    } else {
        None
    }
}

/// What the database said about a refresh of a bound session: Some(why) = refuse. Anything unreadable = allow (nobody is signed out on a guess).
pub fn enforce_refused(verdict: Option<&str>, why: Option<&str>) -> Option<&'static str> {
    match (verdict, why) {
        (Some("refuse"), Some("cookie_of_another_binding")) => Some("cookie_of_another_binding"),
        (Some("refuse"), _) => Some("cookie_missing"),
        _ => None,
    }
}

/// Plain words for the person whose sign-in could not be renewed from this place. No technology word.
pub const ENFORCE_MESSAGE: &str = "For your safety this sign-in works only on the device where it was made. Please sign in again.";

#[cfg(test)]
mod tests {
    use super::*;
    /// A toy MAC for the rule tests (the real one is HMAC-SHA256 in the glue, tested there): a keyed FNV-1a, 16 hex characters.
    fn toy(key: u64, m: &str) -> String {
        let mut h: u64 = 0xcbf29ce484222325 ^ key;
        for b in m.bytes() {
            h ^= b as u64;
            h = h.wrapping_mul(0x100000001b3);
        }
        format!("{h:016x}")
    }
    fn mk(m: &str) -> Option<String> {
        Some(toy(7, m))
    }
    fn ok(m: &str, mac: &str) -> bool {
        toy(7, m) == mac
    }
    fn ok_other(m: &str, mac: &str) -> bool {
        toy(8, m) == mac
    }
    const SID: &str = "11111111-2222-3333-4444-555555555555";
    const BID: &str = "aaaaaaaa-bbbb-cccc-dddd-eeeeeeeeeeee";
    const N: &str = "00112233445566778899aabbccddeeff";

    fn x() -> String {
        "A".repeat(43)
    }

    #[test]
    fn mode_is_off_unless_spelled_exactly() {
        assert_eq!(mode_of(None), Mode::Off);
        assert_eq!(mode_of(Some("")), Mode::Off);
        assert_eq!(mode_of(Some("on")), Mode::Off);
        assert_eq!(mode_of(Some("enforced")), Mode::Off);
        assert_eq!(mode_of(Some(" Observe ")), Mode::Observe);
        assert_eq!(mode_of(Some("enforce")), Mode::Enforce);
    }

    #[test]
    fn authorization_names_the_session_and_nothing_else() {
        let a = authz_make(&mk, SID, 1000).unwrap();
        assert!(a.starts_with("a1.11111111-2222-3333-4444-555555555555.1300."));
        assert!(!a.contains('@'));
        assert_eq!(authz_check(&ok, &a, 1000).as_deref(), Some(SID));
        assert_eq!(authz_check(&ok, &a, 1300).as_deref(), Some(SID));
        assert_eq!(authz_check(&ok, &a, 1301), None, "expired");
        assert_eq!(authz_check(&ok_other, &a, 1000), None, "another server key");
        let other = a.replace("11111111", "11111112");
        assert_eq!(authz_check(&ok, &other, 1000), None, "another session id under the same mac");
        let mut flipped = a.clone();
        flipped.pop();
        flipped.push(if a.ends_with('0') { '1' } else { '0' });
        assert_eq!(authz_check(&ok, &flipped, 1000), None, "one changed character");
        assert_eq!(authz_check(&ok, "a1.x.1.y", 0), None);
        assert_eq!(authz_make(&mk, "not-a-uuid", 0), None);
        // a far-future expiry can not be minted by a caller
        assert_eq!(authz_check(&ok, &a, 10), None);
    }

    #[test]
    fn a_challenge_belongs_to_its_step_and_its_subject() {
        let c = challenge_make(&mk, 'r', SID, 1000, N).unwrap();
        assert!(challenge_check(&ok, &c, 'r', SID, 1000));
        assert!(challenge_check(&ok, &c, 'r', SID, 1120));
        assert!(!challenge_check(&ok, &c, 'r', SID, 1121), "expired");
        assert!(!challenge_check(&ok, &c, 'f', SID, 1000), "a registration challenge is not a refresh challenge");
        assert!(!challenge_check(&ok, &c, 'r', BID, 1000), "another subject");
        assert!(!challenge_check(&ok_other, &c, 'r', SID, 1000));
        let f = challenge_make(&mk, 'f', BID, 1000, N).unwrap();
        assert!(challenge_check(&ok, &f, 'f', BID, 1000) && !challenge_check(&ok, &f, 'r', BID, 1000));
        assert_eq!(challenge_make(&mk, 'x', SID, 0, N), None);
        assert_eq!(challenge_make(&mk, 'r', SID, 0, "short"), None);
        assert_eq!(challenge_make(&mk, 'r', SID, 0, &N.to_ascii_uppercase()), None);
        assert_ne!(c, f);
    }

    #[test]
    fn the_bound_cookie_is_short_lived_and_strict() {
        let v = cookie_make(&mk, BID, 5000).unwrap();
        assert_eq!(cookie_check(&ok, &v, 5000).as_deref(), Some(BID));
        assert_eq!(cookie_check(&ok, &v, 5600).as_deref(), Some(BID));
        assert_eq!(cookie_check(&ok, &v, 5601), None);
        assert_eq!(cookie_check(&ok, &v.replace("aaaaaaaa", "aaaaaaab"), 5000), None);
        let sc = set_cookie(&v);
        assert!(sc.starts_with("__Host-anx_dbsc=k1."));
        for part in ["Max-Age=600", "Path=/", "Secure", "HttpOnly", "SameSite=Strict"] {
            assert!(sc.contains(part), "{part}");
        }
        assert!(!sc.contains("Domain"), "a __Host- cookie has no Domain");
        assert!(clear_cookie().contains("Max-Age=0"));
    }

    #[test]
    fn headers_offer_es256_only_and_need_no_escaping() {
        let c = challenge_make(&mk, 'r', SID, 1, N).unwrap();
        let a = authz_make(&mk, SID, 1).unwrap();
        let h = registration_header(&c, &a).unwrap();
        assert!(h.starts_with("(ES256);path=\"/rpc/dbsc.start\";challenge=\"c1.r."));
        assert!(!h.contains("RS256") && !h.contains("none"));
        assert_eq!(registration_header("has \"quote\"", &a), None);
        assert_eq!(registration_header(&c, ""), None);
        let ch = challenge_header(&c, BID).unwrap();
        assert!(ch.ends_with(";id=\"aaaaaaaa-bbbb-cccc-dddd-eeeeeeeeeeee\""));
        assert_eq!(challenge_header(&c, "x"), None);
        assert_eq!(parse_session_id(&format!("\"{BID}\"")).as_deref(), Some(BID));
        assert_eq!(parse_session_id(&format!("\"{BID}\";a=1")).as_deref(), Some(BID));
        assert_eq!(parse_session_id(BID).as_deref(), Some(BID));
        assert_eq!(parse_session_id("\"not a uuid\""), None);
        assert_eq!(parse_session_id("\"unterminated"), None);
    }

    #[test]
    fn point_receipt_and_status() {
        let p = point_of(&x(), &x()).unwrap();
        assert_eq!((p.len(), p[0]), (65, 4));
        assert_eq!(point_of("AA", &x()), None);
        assert_eq!(receipt_path(BID), "/dbsc/bind/aaaaaaaa-bbbb-cccc-dddd-eeeeeeeeeeee");
        assert_eq!(receipt_nonce(&"ab".repeat(32)).unwrap().len(), 32);
        assert_eq!(receipt_nonce("xyz"), None);
        assert_eq!(register_status("already_bound"), 409);
        assert_eq!(register_status("too_many"), 429);
        assert_eq!(register_status("session_not_found"), 401);
        assert_eq!(register_status("challenge_replayed"), 400);
        assert_ne!(register_status("anything"), 403, "403 means try again; a refusal never asks the browser to loop");
    }
    #[test]
    fn enforce_rules_e273() {
        assert_eq!(cookie_from_header("a=1; __Host-anx_dbsc=k1.abc.123.def; b=2"), Some("k1.abc.123.def"));
        assert_eq!(cookie_from_header("__Host-anx_dbsc=k1.x"), Some("k1.x"));
        assert_eq!(cookie_from_header("x__Host-anx_dbsc=k1.x"), None, "another cookie whose name only ends like ours");
        assert_eq!(cookie_from_header("__Host-anx_dbsc2=k1.x"), None);
        assert_eq!(cookie_from_header("__Host-anx_dbsc="), None);
        assert_eq!(cookie_from_header("__Host-anx_dbsc=a b"), None);
        assert_eq!(cookie_from_header(""), None);
        assert_eq!(enforce_from_ok("2026-12-24T03:10:00Z"), Some("2026-12-24T03:10:00Z"));
        for bad in ["", "2026-12-24", "2026-12-24T03:10:00+05", "2026-12-24 03:10:00Z", "now()", "2026-12-24T03:10:00Z'; drop"] {
            assert_eq!(enforce_from_ok(bad), None, "{bad}");
        }
        assert_eq!(enforce_refused(Some("refuse"), Some("cookie_missing")), Some("cookie_missing"));
        assert_eq!(enforce_refused(Some("refuse"), Some("cookie_of_another_binding")), Some("cookie_of_another_binding"));
        assert_eq!(enforce_refused(Some("allow"), Some("not_bound")), None);
        assert_eq!(enforce_refused(None, None), None, "an unreadable answer signs nobody out");
        assert_eq!(mode_of(Some("enforce")), Mode::Enforce);
        let m = ENFORCE_MESSAGE.to_lowercase();
        assert!(!m.contains("cookie") && !m.contains("dbsc") && !m.contains("token") && !m.contains("session id"));
    }
}
