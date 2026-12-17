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
        "device_not_trusted" => 403,
        "too_many" => 429,
        _ => 500,
    }
}

// ---------------------------------------------------------------------------------------------------------------------------------------------------
// O-71 TRUSTED DEVICES (his 17 Dec 2026 04:57 word: "THEEK HAI HAAN HAI ... ABHI BANE GA"). Sign-in is NEVER refused (the owner must never lock himself out).
// The limit is on TRUST: the oldest live devices of the account, up to the plan number, are trusted; a device signed in after them is NOT trusted:
//   * it stays signed in for at most UNTRUSTED_SESSION_HOURS (auth.refresh ends it after that; it may sign in again, still untrusted),
//   * it gets no ANEXOChat device vault entry (chat.device.vault answers device_not_trusted),
//   * the Account page says "2 of 2 trusted devices. Remove one to trust this device."
// Removing a trusted device frees its place: the next oldest device becomes trusted by itself. The numbers equal the plan cards (plan-surface.ts trustedDeviceLimit;
// a browser test reads both files): Basic 2, Pro 4, Business 10, Business Pro 50; Business Premium and Business Max have no limit (every device trusted).
// ---------------------------------------------------------------------------------------------------------------------------------------------------
pub const UNTRUSTED_SESSION_HOURS: i64 = 12;

pub fn trusted_device_limit(plan: &str) -> Option<usize> {
    match plan.trim() {
        "basic" => Some(2),
        "pro" => Some(4),
        "business" => Some(10),
        "business_pro" => Some(50),
        _ => None,
    }
}

/// The ids that are trusted: the oldest devices (by the time their sign-in session began; an unknown time counts as the newest; ties by id), up to the limit.
/// No limit = every device is trusted.
pub fn trusted_ids(rows: &[(String, Option<i64>)], limit: Option<usize>) -> Vec<String> {
    let mut v: Vec<&(String, Option<i64>)> = rows.iter().collect();
    v.sort_by(|a, b| a.1.unwrap_or(i64::MAX).cmp(&b.1.unwrap_or(i64::MAX)).then_with(|| a.0.cmp(&b.0)));
    let take = limit.unwrap_or(usize::MAX);
    v.into_iter().take(take).map(|r| r.0.clone()).collect()
}

/// An untrusted session that began UNTRUSTED_SESSION_HOURS ago or more is over. An unknown start time is never treated as over (no one is thrown out on a guess).
pub fn untrusted_session_over(created_ms: Option<i64>, now_ms: i64) -> bool {
    match created_ms {
        Some(c) => now_ms.saturating_sub(c) >= UNTRUSTED_SESSION_HOURS * 3_600_000,
        None => false,
    }
}

/// Review fix (17 Dec 2026): a device not seen for STALE_DAYS holds no trusted place (an old forgotten sign-in must never block the owner's
/// new device). If it comes back it is ranked again by its first sign-in time.
pub const STALE_DAYS: i64 = 30;
pub fn is_stale(last_seen_ms: Option<i64>, now_ms: i64) -> bool {
    match last_seen_ms {
        Some(t) => now_ms.saturating_sub(t) >= STALE_DAYS * 86_400_000,
        None => false,
    }
}

/// Plain words of the refusal (no technology word).
pub const NOT_TRUSTED_MESSAGE: &str =
    "This device is not one of the trusted devices on your plan, so it stays signed in for up to 12 hours. Remove a trusted device to trust this one.";

/// Review fix (17 Dec 2026): an untrusted device must never take over the account. It may not end a TRUSTED device, and it may not change
/// the password (a change signs every other device out, which would make the untrusted device trusted). The owner on a new device still has
/// two ways: do it from a trusted device, or "Forgot password" (the reset link goes to the recovery inbox and signs out everywhere).
pub const NOT_TRUSTED_END_MESSAGE: &str = "This device is not trusted, so it cannot sign out a trusted device. Do it from a trusted device, or use Forgot password to sign out everywhere.";
pub const NOT_TRUSTED_PASSWORD_MESSAGE: &str = "This device is not trusted, so it cannot change the password. Change it from a trusted device, or use Forgot password.";

/// May the caller end the target? Its own session always; an untrusted caller only another untrusted device; a trusted caller any device.
pub fn may_end(caller_trusted: bool, target_trusted: bool, own: bool) -> bool {
    own || caller_trusted || !target_trusted
}

fn days_from_civil(y: i64, m: i64, d: i64) -> i64 {
    let y = if m <= 2 { y - 1 } else { y };
    let era = y.div_euclid(400);
    let yoe = y.rem_euclid(400);
    let mp = if m > 2 { m - 3 } else { m + 9 };
    let doy = (153 * mp + 2) / 5 + d - 1;
    let doe = yoe * 365 + yoe / 4 - yoe / 100 + doy;
    era * 146_097 + doe - 719_468
}

/// `2026-12-17T07:54:03(.123456)?(Z|+00:00|+hh:mm|+hh)?` (a space instead of T too) to unix ms; None for any other shape. (Pattern of b5_core.rs, own copy.)
pub fn parse_iso_ms(s: &str) -> Option<i64> {
    let b = s.as_bytes();
    if b.len() < 19 || !(b[10] == b'T' || b[10] == b' ') || b[4] != b'-' || b[7] != b'-' || b[13] != b':' || b[16] != b':' {
        return None;
    }
    let n = |a: usize, z: usize| -> Option<i64> { s.get(a..z)?.parse::<i64>().ok() };
    let (y, mo, d, h, mi, se) = (n(0, 4)?, n(5, 7)?, n(8, 10)?, n(11, 13)?, n(14, 16)?, n(17, 19)?);
    if !(1..=12).contains(&mo) || !(1..=31).contains(&d) || h > 23 || mi > 59 || se > 60 {
        return None;
    }
    let mut rest = &s[19..];
    let mut ms = 0i64;
    if let Some(r) = rest.strip_prefix('.') {
        let digits: String = r.chars().take_while(|c| c.is_ascii_digit()).collect();
        let frac = format!("{:0<3}", digits);
        ms = frac.get(..3)?.parse().ok()?;
        rest = &r[digits.len()..];
    }
    let mut off_min = 0i64;
    if (rest.len() == 6 && rest.as_bytes()[3] == b':') || rest.len() == 3 {
        let sign = match rest.as_bytes()[0] { b'+' => 1, b'-' => -1, _ => return None };
        let hh = rest.get(1..3)?.parse::<i64>().ok()?;
        let mm = if rest.len() == 6 { rest.get(4..6)?.parse::<i64>().ok()? } else { 0 };
        off_min = sign * (hh * 60 + mm);
    } else if !(rest.is_empty() || rest == "Z") {
        return None;
    }
    Some(((days_from_civil(y, mo, d) * 86_400 + h * 3600 + mi * 60 + se) - off_min * 60) * 1000 + ms)
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn trusted_devices_follow_the_plan_cards_and_the_oldest_win() {
        assert_eq!(trusted_device_limit("basic"), Some(2));
        assert_eq!(trusted_device_limit("pro"), Some(4));
        assert_eq!(trusted_device_limit("business"), Some(10));
        assert_eq!(trusted_device_limit("business_pro"), Some(50));
        assert_eq!(trusted_device_limit("business_premium"), None);
        assert_eq!(trusted_device_limit("business_max"), None);
        let rows = vec![("c".to_string(), Some(300)), ("a".to_string(), Some(100)), ("x".to_string(), None), ("b".to_string(), Some(200))];
        assert_eq!(trusted_ids(&rows, Some(2)), vec!["a".to_string(), "b".to_string()]);
        assert_eq!(trusted_ids(&rows, None).len(), 4);
        assert_eq!(trusted_ids(&rows, Some(0)).len(), 0);
        // ties by id, an unknown time counts as the newest
        let tie = vec![("z".to_string(), Some(5)), ("y".to_string(), Some(5)), ("n".to_string(), None)];
        assert_eq!(trusted_ids(&tie, Some(2)), vec!["y".to_string(), "z".to_string()]);
    }

    #[test]
    fn a_device_not_seen_for_thirty_days_holds_no_trusted_place() {
        let now = 100 * 86_400_000;
        assert!(is_stale(Some(now - 30 * 86_400_000), now));
        assert!(!is_stale(Some(now - 29 * 86_400_000), now));
        assert!(!is_stale(None, now));
    }

    #[test]
    fn an_untrusted_device_cannot_sign_out_a_trusted_one() {
        assert!(may_end(false, true, true));
        assert!(!may_end(false, true, false));
        assert!(may_end(false, false, false));
        assert!(may_end(true, true, false));
        assert!(!NOT_TRUSTED_END_MESSAGE.is_empty() && NOT_TRUSTED_PASSWORD_MESSAGE.contains("Forgot password"));
    }

    #[test]
    fn an_untrusted_session_ends_after_twelve_hours_never_on_a_guess() {
        let start = parse_iso_ms("2026-12-17T00:00:00+00:00").unwrap();
        assert!(!untrusted_session_over(Some(start), start + 11 * 3_600_000));
        assert!(untrusted_session_over(Some(start), start + 12 * 3_600_000));
        assert!(!untrusted_session_over(None, i64::MAX));
        assert_eq!(parse_iso_ms("2026-12-17T05:00:00.123456+05:00"), Some(start + 123));
        assert_eq!(parse_iso_ms("2026-12-17 00:00:00Z"), Some(start));
        assert_eq!(parse_iso_ms("2026-12-17T00:00:00+00"), Some(start));
        assert_eq!(parse_iso_ms("not a time"), None);
        assert!(!NOT_TRUSTED_MESSAGE.to_lowercase().contains("session id"));
    }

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
