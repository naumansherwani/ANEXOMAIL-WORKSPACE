// ============================================================================
// sessx_core.rs — the rules of the sign-in session doors (P7-AUTH AW-SIGNIN, sub-phase S1, 13 Dec 2026). std only; tested on the server with `rustc --test`.
//
// The doors (sessx_glue.rs):  session.list  (the devices that are really signed in)   session.end  (end one device: the real sign-in session is deleted by SQL E233)
//                             session.signout (S1b: sign out THIS device for real, the same SQL door on the caller's own session)
// What lives here: which procedure names are ours, the id shape, reading the sign-in session id out of an ALREADY VERIFIED access token, the device name of a browser, the error codes.
// Nothing here trusts a token: the engine has verified it (signature, expiry, session alive) before these helpers read its payload.
// ============================================================================

pub fn owns_name(proc: &str) -> bool {
    matches!(proc, "session.list" | "session.end" | "session.signout")
}

/// The canonical text shape of a uuid (8-4-4-4-12 hex). Nothing else reaches the database as an id.
pub fn is_uuid(s: &str) -> bool {
    let b = s.as_bytes();
    if b.len() != 36 {
        return false;
    }
    for (i, c) in b.iter().enumerate() {
        let dash = matches!(i, 8 | 13 | 18 | 23);
        if dash {
            if *c != b'-' {
                return false;
            }
        } else if !c.is_ascii_hexdigit() {
            return false;
        }
    }
    true
}

fn b64url_val(c: u8) -> Option<u8> {
    match c {
        b'A'..=b'Z' => Some(c - b'A'),
        b'a'..=b'z' => Some(c - b'a' + 26),
        b'0'..=b'9' => Some(c - b'0' + 52),
        b'-' | b'+' => Some(62),
        b'_' | b'/' => Some(63),
        _ => None,
    }
}

/// base64url without padding (padding is tolerated). None on any other character. Bounded: a token payload is small.
pub fn b64url_decode(s: &str) -> Option<Vec<u8>> {
    let t = s.trim_end_matches('=');
    if t.len() > 16 * 1024 || t.len() % 4 == 1 {
        return None;
    }
    let mut out = Vec::with_capacity(t.len() * 3 / 4 + 3);
    let mut acc: u32 = 0;
    let mut bits = 0u32;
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

/// The value of a top-level string claim in a JSON payload, read without a JSON library: "name" : "value". Only a value of plain characters is accepted (a uuid has no escapes).
fn string_claim(payload: &str, name: &str) -> Option<String> {
    let key = format!("\"{name}\"");
    let mut from = 0usize;
    while let Some(i) = payload[from..].find(&key) {
        let after = from + i + key.len();
        let rest = payload[after..].trim_start();
        if let Some(r) = rest.strip_prefix(':') {
            let r = r.trim_start();
            if let Some(v) = r.strip_prefix('"') {
                if let Some(end) = v.find('"') {
                    let val = &v[..end];
                    if !val.contains('\\') {
                        return Some(val.to_string());
                    }
                }
            }
            return None;
        }
        from = after;
    }
    None
}

/// The sign-in session id (claim session_id) of an access token the engine has ALREADY verified. Lower case. None when the token has none or it is not a uuid.
pub fn token_sid(token: &str) -> Option<String> {
    let mut parts = token.split('.');
    let _head = parts.next()?;
    let body = parts.next()?;
    parts.next()?;
    if parts.next().is_some() {
        return None;
    }
    let raw = b64url_decode(body)?;
    let text = String::from_utf8(raw).ok()?;
    let sid = string_claim(&text, "session_id")?;
    if is_uuid(&sid) {
        Some(sid.to_ascii_lowercase())
    } else {
        None
    }
}

/// What the browser calls itself, cut and cleaned before anything reads it.
pub fn clean_ua(ua: &str) -> String {
    ua.chars().filter(|c| !c.is_control()).take(300).collect::<String>().trim().to_string()
}

/// A program, not a person's browser (the same list as the old sign-in code). An empty text counts as a program.
pub fn is_server_ua(ua: &str) -> bool {
    let u = ua.trim().to_lowercase();
    if u.is_empty() {
        return true;
    }
    ["bun/", "node/", "node", "undici", "curl/", "wget/", "python-", "go-http-client", "okhttp", "axios/", "deno/", "postmanruntime", "reqwest"].iter().any(|p| u.starts_with(p))
}

/// (browser, device) for the device list. The same decisions as the old sign-in code (describeUserAgent), so a device keeps its name when the door moves to Rust.
/// S1b (13 Dec 2026): the name of a device the list knows only from the auth service's own user agent (a session that began before E233,
/// or on the old road). Returns (browser, device) or None when the row already has a name, the agent is empty, or it is a server program.
pub fn name_from_ua(has_name: bool, ua: Option<&str>) -> Option<(String, String)> {
    if has_name {
        return None;
    }
    let ua = clean_ua(ua.unwrap_or(""));
    if ua.is_empty() || is_server_ua(&ua) {
        return None;
    }
    Some(describe_ua(&ua))
}

pub fn describe_ua(ua: &str) -> (String, String) {
    let raw = clean_ua(ua);
    let u = raw.to_lowercase();
    let browser = if u.contains("edg/") || u.contains("edgios") {
        "Edge".to_string()
    } else if u.contains("opr/") || u.contains("opera") {
        "Opera".to_string()
    } else if u.contains("firefox/") || u.contains("fxios") {
        "Firefox".to_string()
    } else if u.contains("crios") || (u.contains("chrome/") && !u.contains("edg/")) {
        "Chrome".to_string()
    } else if u.contains("safari/") && !u.contains("chrome") && !u.contains("crios") {
        "Safari".to_string()
    } else if !raw.is_empty() && !u.contains("mozilla") {
        raw.chars().take(40).collect()
    } else {
        "Browser".to_string()
    };
    let device = if u.contains("iphone") {
        "iPhone"
    } else if u.contains("ipad") {
        "iPad"
    } else if u.contains("android") {
        "Android"
    } else if u.contains("mac os") || u.contains("macintosh") {
        "Mac"
    } else if u.contains("windows") {
        "Windows"
    } else if u.contains("cros") {
        "Chromebook"
    } else if u.contains("linux") {
        "Linux"
    } else {
        "Computer"
    };
    (browser, device.to_string())
}

/// The HTTP status of a refusal the SQL door answers as data. Anything unknown is a server fault.
pub fn error_status(code: &str) -> u16 {
    match code {
        "bad_request" => 400,
        "session_not_found" => 404,
        "too_many" => 429,
        _ => 500,
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn b64url(bytes: &[u8]) -> String {
        const A: &[u8; 64] = b"ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-_";
        let mut s = String::new();
        for ch in bytes.chunks(3) {
            let n = (ch[0] as u32) << 16 | (*ch.get(1).unwrap_or(&0) as u32) << 8 | *ch.get(2).unwrap_or(&0) as u32;
            s.push(A[(n >> 18) as usize & 63] as char);
            s.push(A[(n >> 12) as usize & 63] as char);
            if ch.len() > 1 {
                s.push(A[(n >> 6) as usize & 63] as char);
            }
            if ch.len() > 2 {
                s.push(A[n as usize & 63] as char);
            }
        }
        s
    }
    fn token(payload: &str) -> String {
        format!("{}.{}.{}", b64url(b"{\"alg\":\"ES256\"}"), b64url(payload.as_bytes()), "sig")
    }

    #[test]
    fn a_device_is_named_from_the_auth_agent_only_when_it_has_no_name() {
        let ff = "Mozilla/5.0 (Macintosh; Intel Mac OS X 10.15; rv:146.0) Gecko/20100101 Firefox/146.0";
        assert_eq!(name_from_ua(false, Some(ff)), Some(("Firefox".to_string(), "Mac".to_string())));
        assert_eq!(name_from_ua(true, Some(ff)), None, "a row that already has a name keeps it");
        assert_eq!(name_from_ua(false, None), None);
        assert_eq!(name_from_ua(false, Some("   ")), None);
        assert_eq!(name_from_ua(false, Some("node-fetch/1.0")), None, "a server program is not a device");
    }

    #[test]
    fn names_are_exact() {
        assert!(owns_name("session.list") && owns_name("session.end") && owns_name("session.signout"));
        for p in ["session", "session.", "session.list ", "session.endAll", "sessions.list", "auth.session", "Session.list"] {
            assert!(!owns_name(p), "{p}");
        }
    }

    #[test]
    fn uuid_shape() {
        assert!(is_uuid("aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaa1"));
        assert!(is_uuid("AAAAAAAA-AAAA-4AAA-8AAA-AAAAAAAAAAA1"));
        for bad in ["", "aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaa", "aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaa1 ", "aaaaaaaaaaaaa4aaa-8aaa-aaaaaaaaaaa1x", "gaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaa1",
                    "aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaa1'; drop table x;--", "aaaaaaaa_aaaa_4aaa_8aaa_aaaaaaaaaaa1"] {
            assert!(!is_uuid(bad), "{bad}");
        }
    }

    #[test]
    fn base64url_round_trip_and_refusals() {
        for sample in [&b""[..], b"a", b"ab", b"abc", b"abcd", b"{\"session_id\":\"x\"}", &[0u8, 255, 254, 1, 2, 3, 4]] {
            assert_eq!(b64url_decode(&b64url(sample)).unwrap(), sample);
        }
        assert!(b64url_decode("a").is_none());
        assert!(b64url_decode("ab!d").is_none());
        assert!(b64url_decode("ab d").is_none());
        assert_eq!(b64url_decode("YWI=").unwrap(), b"ab");
    }

    #[test]
    fn sid_is_read_from_a_token() {
        let sid = "0b0c1d2e-3f40-4a5b-8c6d-7e8f90a1b2c3";
        let t = token(&format!("{{\"sub\":\"u\",\"session_id\":\"{sid}\",\"exp\":1}}"));
        assert_eq!(token_sid(&t).as_deref(), Some(sid));
        let spaced = token(&format!("{{ \"session_id\" :  \"{}\" }}", sid.to_uppercase()));
        assert_eq!(token_sid(&spaced).as_deref(), Some(sid));
    }

    #[test]
    fn sid_refusals() {
        assert!(token_sid("").is_none());
        assert!(token_sid("a.b").is_none());
        assert!(token_sid("a.b.c.d").is_none());
        assert!(token_sid("a.!!!.c").is_none());
        assert!(token_sid(&token("{\"sub\":\"u\"}")).is_none());
        assert!(token_sid(&token("{\"session_id\":\"not-a-uuid\"}")).is_none());
        assert!(token_sid(&token("{\"session_id\":12}")).is_none());
        assert!(token_sid(&token("{\"session_id\":\"0b0c1d2e-3f40-4a5b-8c6d-7e8f90a1b2c3\\u0000\"}")).is_none());
        // the claim name inside another text is not the claim
        let tricky = token("{\"note\":\"my session_id is secret\",\"session_id\":\"0b0c1d2e-3f40-4a5b-8c6d-7e8f90a1b2c3\"}");
        assert_eq!(token_sid(&tricky).as_deref(), Some("0b0c1d2e-3f40-4a5b-8c6d-7e8f90a1b2c3"));
    }

    #[test]
    fn device_names_equal_the_old_code() {
        let chrome_win = "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/143.0.0.0 Safari/537.36";
        assert_eq!(describe_ua(chrome_win), ("Chrome".to_string(), "Windows".to_string()));
        let edge = "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/143.0.0.0 Safari/537.36 Edg/143.0.0.0";
        assert_eq!(describe_ua(edge), ("Edge".to_string(), "Windows".to_string()));
        let safari_iphone = "Mozilla/5.0 (iPhone; CPU iPhone OS 26_1 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/26.1 Mobile/15E148 Safari/604.1";
        assert_eq!(describe_ua(safari_iphone), ("Safari".to_string(), "iPhone".to_string()));
        let firefox_mac = "Mozilla/5.0 (Macintosh; Intel Mac OS X 10.15; rv:146.0) Gecko/20100101 Firefox/146.0";
        assert_eq!(describe_ua(firefox_mac), ("Firefox".to_string(), "Mac".to_string()));
        let android = "Mozilla/5.0 (Linux; Android 16; Pixel 10) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/143.0.0.0 Mobile Safari/537.36";
        assert_eq!(describe_ua(android), ("Chrome".to_string(), "Android".to_string()));
        assert_eq!(describe_ua("Mozilla/5.0 (X11; Linux x86_64)"), ("Browser".to_string(), "Linux".to_string()));
        assert_eq!(describe_ua("MyApp/1.0"), ("MyApp/1.0".to_string(), "Computer".to_string()));
    }

    #[test]
    fn programs_are_not_devices_and_text_is_cleaned() {
        for p in ["", "   ", "Bun/1.2.0", "node", "curl/8.5.0", "python-requests/2.32", "undici", "reqwest/0.12"] {
            assert!(is_server_ua(p), "{p}");
        }
        assert!(!is_server_ua("Mozilla/5.0 (Windows NT 10.0) Chrome/143.0.0.0"));
        assert_eq!(clean_ua(" a\u{7}b\n "), "ab");
        assert_eq!(clean_ua(&"x".repeat(1000)).len(), 300);
        assert_eq!(describe_ua(&format!("{}\u{0}", "Z".repeat(100))).0.len(), 40);
    }

    #[test]
    fn error_codes() {
        assert_eq!(error_status("bad_request"), 400);
        assert_eq!(error_status("session_not_found"), 404);
        assert_eq!(error_status("too_many"), 429);
        assert_eq!(error_status("anything else"), 500);
    }
}
