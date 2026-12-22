// ============================================================================
// ANEXOMAIL — WebTransport RPC (`/wt/rpc`) ki saaf soch. std-only, unit tests ke saath; I/O wtrpc_glue.rs mein.
// WASM kernel (web-wasm, module rpc@1) ek QUIC session kholta hai; har call ek bidi stream: request {"token","proc","input"} -> wohi dispatcher jo
// `/rpc/<proc>` chalata hai -> jawab {"status":N,"body":<json>}. Alag endpoint/page ka code nahi: ek transport, har proc.
// ============================================================================

pub const MAX_REQUEST: usize = 1 << 20; // 1 MiB
pub const MAX_RESPONSE: usize = 8 << 20; // 8 MiB — kernel bhi yahi rokta hai
pub const MAX_STREAMS_PER_SESSION: usize = 64; // ek saath chalti calls
pub const SESSION_IDLE_SECS: u64 = 15 * 60; // koi stream nahi to session band
pub const SESSION_MAX_SECS: u64 = 60 * 60; // har session ki umar (token badalta rehta hai; reconnect sasta)

pub fn is_rpc_path(path: &str) -> bool {
    path == "/wt/rpc" || path.starts_with("/wt/rpc?")
}

/// Proc ka naam: a-z A-Z 0-9 . _ - ; 1..=96; ".." ya shuru/aakhir mein '.' nahi.
pub fn valid_proc(p: &str) -> bool {
    !p.is_empty()
        && p.len() <= 96
        && p.bytes().all(|b| b.is_ascii_alphanumeric() || matches!(b, b'.' | b'_' | b'-'))
        && !p.contains("..")
        && !p.starts_with('.')
        && !p.ends_with('.')
}

#[derive(Debug, PartialEq, Eq)]
pub struct Request<'a> {
    pub token: String,
    pub proc_name: String,
    /// `input` ka kaccha JSON text (jaisa aaya waisa; dispatcher khud parse karta hai). Na ho to "null".
    pub input_raw: &'a str,
    /// E90 request tag (optional): ticket + ts (epoch secs) + tag (hex HMAC-SHA256). Na ho to None.
    pub ticket: Option<String>,
    pub ts: Option<String>,
    pub tag: Option<String>,
    /// ORG-S3W (13 Dec 2026): the one-call nonce of a verified door (32 lowercase hex). With it the answer comes back SIGNED inside the frame (signed_frame).
    pub nonce: Option<String>,
    /// AW-HTTPSIG (22 Dec 2026): the browser asks for the LITERAL RFC 9421 fields in the signed frame ("h9421":"1"; the Accept-Signature of the WebTransport road).
    pub h9421: bool,
}

/// ANEXO_TAG_MODE: observe (default) = sirf ginti, kabhi block nahi; enforce = WebTransport par bina sahi tag ke 401.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum TagMode {
    Observe,
    Enforce,
}
impl TagMode {
    pub fn parse(s: &str) -> TagMode {
        if s.trim().eq_ignore_ascii_case("enforce") { TagMode::Enforce } else { TagMode::Observe }
    }
}

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum TagState {
    Valid,
    Missing,
    Invalid,
}

pub const TAG_SKEW_SECS: i64 = 120;

/// Tag ke bagair chalne wale procs: ticket khud, report, aur public/login se pehle ke procs (token hi nahi hota unmein).
pub fn tag_exempt(proc_name: &str) -> bool {
    matches!(proc_name, "kernel.ticket" | "kernel.report")
}

pub fn ts_fresh(ts: &str, now: i64) -> bool {
    ts.parse::<i64>().map(|t| (now - t).abs() <= TAG_SKEW_SECS).unwrap_or(false)
}

pub fn tag_shape_ok(tag: &str) -> bool {
    tag.len() == 64 && tag.bytes().all(|b| b.is_ascii_digit() || (b'a'..=b'f').contains(&b))
}

/// Message jo kernel sign karta hai: "<proc>.<ts>.<sha256hex(input_raw)>". Input hash glue karta hai (sha2 crate); yahan sirf jod.
pub fn tag_message(proc_name: &str, ts: &str, input_sha_hex: &str) -> String {
    format!("{proc_name}.{ts}.{input_sha_hex}")
}

/// Faisla: block karna hai ya nahi. Observe mein kabhi block nahi.
pub fn should_block(mode: TagMode, state: TagState, proc_name: &str) -> bool {
    mode == TagMode::Enforce && state != TagState::Valid && !tag_exempt(proc_name)
}

fn skip_ws(b: &[u8], i: &mut usize) {
    while *i < b.len() && matches!(b[*i], b' ' | b'\t' | b'\r' | b'\n') {
        *i += 1;
    }
}

/// i par '"' hai; band hone ke baad ka index. None = adhoori/kharab string.
fn skip_string(b: &[u8], mut i: usize) -> Option<usize> {
    if b.get(i) != Some(&b'"') {
        return None;
    }
    i += 1;
    while i < b.len() {
        match b[i] {
            b'"' => return Some(i + 1),
            b'\\' => i += 2,
            _ => i += 1,
        }
    }
    None
}

/// Ek JSON value ka aakhri index (exclusive). Depth <= 64.
fn skip_value(b: &[u8], i: usize) -> Option<usize> {
    match *b.get(i)? {
        b'"' => skip_string(b, i),
        b'{' | b'[' => {
            let mut depth = 0i32;
            let mut j = i;
            while j < b.len() {
                match b[j] {
                    b'"' => j = skip_string(b, j)? - 1,
                    b'{' | b'[' => {
                        depth += 1;
                        if depth > 64 {
                            return None;
                        }
                    }
                    b'}' | b']' => {
                        depth -= 1;
                        if depth == 0 {
                            return Some(j + 1);
                        }
                    }
                    _ => {}
                }
                j += 1;
            }
            None
        }
        _ => {
            let mut j = i;
            while j < b.len() && !matches!(b[j], b',' | b'}' | b']' | b' ' | b'\t' | b'\r' | b'\n') {
                j += 1;
            }
            (j > i).then_some(j)
        }
    }
}

pub fn unescape(raw: &str) -> Option<String> {
    let inner = raw.strip_prefix('"')?.strip_suffix('"')?;
    let mut out = String::with_capacity(inner.len());
    let mut it = inner.chars();
    while let Some(c) = it.next() {
        if c != '\\' {
            out.push(c);
            continue;
        }
        match it.next()? {
            '"' => out.push('"'),
            '\\' => out.push('\\'),
            '/' => out.push('/'),
            'n' => out.push('\n'),
            't' => out.push('\t'),
            'r' => out.push('\r'),
            'b' | 'f' => {}
            'u' => {
                let hex: String = it.by_ref().take(4).collect();
                if hex.len() != 4 {
                    return None;
                }
                out.push(char::from_u32(u32::from_str_radix(&hex, 16).ok()?).unwrap_or('\u{FFFD}'));
            }
            _ => return None,
        }
    }
    Some(out)
}

/// Request bytes -> {token, proc, input}. Pehla maqsad: bina serde ke, bina kharab input par panic ke.
pub fn parse_request(bytes: &[u8]) -> Result<Request<'_>, &'static str> {
    if bytes.is_empty() {
        return Err("empty_request");
    }
    if bytes.len() > MAX_REQUEST {
        return Err("request_too_large");
    }
    let text = std::str::from_utf8(bytes).map_err(|_| "bad_request")?;
    let b = text.as_bytes();
    let mut i = 0;
    skip_ws(b, &mut i);
    if b.get(i) != Some(&b'{') {
        return Err("bad_request");
    }
    i += 1;
    let (mut token, mut proc_name, mut input_raw): (Option<String>, Option<String>, Option<&str>) = (None, None, None);
    let (mut ticket, mut ts, mut tag): (Option<String>, Option<String>, Option<String>) = (None, None, None);
    let mut nonce: Option<String> = None;
    let mut h9421 = false;
    loop {
        skip_ws(b, &mut i);
        match b.get(i) {
            Some(b'}') => break,
            Some(b',') => {
                i += 1;
                continue;
            }
            Some(b'"') => {}
            _ => return Err("bad_request"),
        }
        let kend = skip_string(b, i).ok_or("bad_request")?;
        let key = unescape(&text[i..kend]).ok_or("bad_request")?;
        i = kend;
        skip_ws(b, &mut i);
        if b.get(i) != Some(&b':') {
            return Err("bad_request");
        }
        i += 1;
        skip_ws(b, &mut i);
        let vend = skip_value(b, i).ok_or("bad_request")?;
        let raw = &text[i..vend];
        match key.as_str() {
            "token" => token = Some(unescape(raw).ok_or("bad_request")?),
            "proc" => proc_name = Some(unescape(raw).ok_or("bad_request")?),
            "input" => input_raw = Some(raw),
            "ticket" => ticket = unescape(raw).filter(|t| t.len() <= 1024),
            "ts" => ts = unescape(raw).filter(|t| t.len() <= 20),
            "tag" => tag = unescape(raw).filter(|t| t.len() <= 128),
            "nonce" => nonce = unescape(raw).filter(|n| nonce_shape_ok(n)),
            "h9421" => h9421 = unescape(raw).as_deref() == Some("1"),
            _ => {}
        }
        i = vend;
    }
    let token = token.filter(|t| !t.is_empty() && t.len() <= 8192).ok_or("token_required")?;
    let proc_name = proc_name.filter(|p| valid_proc(p)).ok_or("bad_proc")?;
    Ok(Request { token, proc_name, input_raw: input_raw.unwrap_or("null"), ticket, ts, tag, nonce, h9421 })
}

/// Dispatcher ko dene wali body: {"input": <raw>}.
pub fn dispatcher_body(input_raw: &str) -> String {
    format!("{{\"input\":{input_raw}}}")
}

/// Jawab frame. `body_is_json` glue ne serde se jaancha; nahi to body ek JSON string ban jata hai.
pub fn compose(status: u16, body: &str, body_is_json: bool) -> String {
    let status = if (100..=599).contains(&status) { status } else { 502 };
    let b = body.trim();
    if b.is_empty() {
        return format!("{{\"status\":{status},\"body\":null}}");
    }
    if body_is_json {
        return format!("{{\"status\":{status},\"body\":{b}}}");
    }
    let mut esc = String::with_capacity(b.len() + 2);
    for c in b.chars() {
        match c {
            '"' => esc.push_str("\\\""),
            '\\' => esc.push_str("\\\\"),
            '\n' => esc.push_str("\\n"),
            '\r' => esc.push_str("\\r"),
            '\t' => esc.push_str("\\t"),
            c if (c as u32) < 0x20 => esc.push_str(&format!("\\u{:04x}", c as u32)),
            c => esc.push(c),
        }
    }
    format!("{{\"status\":{status},\"body\":\"{esc}\"}}")
}

/// ORG-S3W: the nonce of a verified call, the same shape the HTTP header x-ax-nonce has (ansign_core::valid_nonce): exactly 32 lowercase hex characters.
pub fn nonce_shape_ok(n: &str) -> bool {
    n.len() == 32 && n.bytes().all(|b| b.is_ascii_digit() || (b'a'..=b'f').contains(&b))
}

/// ORG-S3W: the frame of a SIGNED answer over WebTransport. The answer bytes travel as base64url (`raw`) so the browser kernel hashes exactly the bytes the server
/// signed; `sig` is the same text as the HTTP header x-ax-sig (Ed25519 AND ML-DSA-65), `mac` the same text as x-ax-mac (HMAC-SHA256 with the session key) or absent.
/// Only characters of the closed alphabets are accepted, so nothing can break out of the JSON text; anything else gives None (the caller sends the plain frame).
pub fn signed_frame(status: u16, raw_b64url: &str, sig: &str, mac: Option<&str>) -> Option<String> {
    let status = if (100..=599).contains(&status) { status } else { 502 };
    let ok = |s: &str, extra: &[u8]| !s.is_empty() && s.bytes().all(|b| b.is_ascii_alphanumeric() || extra.contains(&b));
    if !(raw_b64url.is_empty() || ok(raw_b64url, b"-_")) || !ok(sig, b"-_.") {
        return None;
    }
    match mac {
        Some(m) if ok(m, b".") => Some(format!("{{\"status\":{status},\"signed\":1,\"sig\":\"{sig}\",\"mac\":\"{m}\",\"raw\":\"{raw_b64url}\"}}")),
        Some(_) => None,
        None => Some(format!("{{\"status\":{status},\"signed\":1,\"sig\":\"{sig}\",\"raw\":\"{raw_b64url}\"}}")),
    }
}


/// THE SEAL in the frame (13 Dec 2026): the same frame as signed_frame with one more key, "seal":"v2.<128 hex>", placed before "raw". The seal text must be exactly
/// that shape; anything else gives None (the caller then sends the frame without a seal and the browser refuses it once the engine says it seals).
pub fn signed_frame_sealed(status: u16, raw_b64url: &str, sig: &str, mac: Option<&str>, seal: Option<&str>) -> Option<String> {
    let f = signed_frame(status, raw_b64url, sig, mac)?;
    let Some(s) = seal else { return Some(f) };
    let hex = s.strip_prefix("v2.")?;
    if hex.len() != 128 || !hex.bytes().all(|b| b.is_ascii_digit() || (b'a'..=b'f').contains(&b)) {
        return None;
    }
    let cut = f.rfind(",\"raw\":")?;
    Some(format!("{},\"seal\":\"{s}\"{}", &f[..cut], &f[cut..]))
}

/// AW-HTTPSIG (22 Dec 2026): the three RFC 9421 / RFC 9530 fields inside a signed frame, as the keys "cd" (Content-Digest), "si" (Signature-Input) and "sg"
/// (Signature), placed before "raw". The values are printable ASCII (or a space) with no backslash; the quote, which Signature-Input needs, is escaped.
/// Anything else gives None (the caller sends the frame without them and a browser that asked refuses the answer).
pub fn signed_frame_9421(frame: &str, digest: &str, input: &str, signature: &str) -> Option<String> {
    let ok = |v: &str| !v.is_empty() && v.len() <= 8192 && v.bytes().all(|b| (b.is_ascii_graphic() || b == b' ') && b != b'\\');
    if !ok(digest) || !ok(input) || !ok(signature) || digest.contains('"') || signature.contains('"') {
        return None;
    }
    let cut = frame.rfind(",\"raw\":")?;
    Some(format!("{},\"cd\":\"{digest}\",\"si\":\"{}\",\"sg\":\"{signature}\"{}", &frame[..cut], input.replace('"', "\\\""), &frame[cut..]))
}

pub fn error_frame(status: u16, code: &str) -> String {
    format!("{{\"status\":{status},\"body\":{{\"error\":{{\"code\":\"{code}\",\"message\":\"{code}\"}}}}}}")
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn paths() {
        assert!(is_rpc_path("/wt/rpc") && is_rpc_path("/wt/rpc?x=1"));
        assert!(!is_rpc_path("/wt/events") && !is_rpc_path("/wt/rpcx") && !is_rpc_path("/wt/rpc/") && !is_rpc_path(""));
    }

    #[test]
    fn proc_names() {
        for ok in ["mail.threads", "analytics.responseDebt", "a", "calendar.rooms.book", "x-y_z.1"] {
            assert!(valid_proc(ok), "{ok}");
        }
        for bad in ["", ".a", "a.", "a..b", "a/b", "a b", "../x", "a\"b", &"a".repeat(97)] {
            assert!(!valid_proc(bad), "{bad}");
        }
    }

    #[test]
    fn parses_a_normal_request_and_keeps_input_raw() {
        let r = parse_request(br#"{"token":"abc","proc":"mail.threads","input":{"folder":"inbox","n":[1,2,{"x":"}"}]}}"#).unwrap();
        assert_eq!(r.token, "abc");
        assert_eq!(r.proc_name, "mail.threads");
        assert_eq!(r.input_raw, r#"{"folder":"inbox","n":[1,2,{"x":"}"}]}"#);
        assert_eq!(dispatcher_body(r.input_raw), r#"{"input":{"folder":"inbox","n":[1,2,{"x":"}"}]}}"#);
    }

    #[test]
    fn field_order_whitespace_unknown_keys_and_missing_input() {
        let r = parse_request(b" { \"proc\" : \"whoami\" , \"extra\": [1,2] , \"token\" : \"t\\\"k\" } ").unwrap();
        assert_eq!((r.token.as_str(), r.proc_name.as_str(), r.input_raw), ("t\"k", "whoami", "null"));
        let r = parse_request(br#"{"token":"t","proc":"p","input":null}"#).unwrap();
        assert_eq!(r.input_raw, "null");
        let r = parse_request(br#"{"token":"t","proc":"p","input":"s\"x"}"#).unwrap();
        assert_eq!(r.input_raw, r#""s\"x""#);
        let r = parse_request(br#"{"token":"t","proc":"p","input":12.5e3}"#).unwrap();
        assert_eq!(r.input_raw, "12.5e3");
    }

    #[test]
    fn rejects_garbage_without_panicking() {
        for (bad, why) in [
            (&b""[..], "empty_request"),
            (b"[]", "bad_request"),
            (b"{", "bad_request"),
            (b"{\"token\"", "bad_request"),
            (b"{\"token\":", "bad_request"),
            (b"{\"token\":\"x", "bad_request"),
            (br#"{"proc":"p"}"#, "token_required"),
            (br#"{"token":"","proc":"p"}"#, "token_required"),
            (br#"{"token":"t"}"#, "bad_proc"),
            (br#"{"token":"t","proc":"../etc/passwd"}"#, "bad_proc"),
            (br#"{"token":"t","proc":"a b"}"#, "bad_proc"),
            (&[0xff, 0xfe][..], "bad_request"),
        ] {
            assert_eq!(parse_request(bad).unwrap_err(), why, "{:?}", String::from_utf8_lossy(bad));
        }
        let deep = format!("{{\"token\":\"t\",\"proc\":\"p\",\"input\":{}}}", "[".repeat(100_000));
        assert!(parse_request(deep.as_bytes()).is_err(), "depth bomb is refused");
        let big = vec![b' '; MAX_REQUEST + 1];
        assert_eq!(parse_request(&big).unwrap_err(), "request_too_large");
        let long_token = format!("{{\"token\":\"{}\",\"proc\":\"p\"}}", "a".repeat(9000));
        assert_eq!(parse_request(long_token.as_bytes()).unwrap_err(), "token_required");
    }

    #[test]
    fn unicode_escapes() {
        let esc = format!("{{\"token\":\"{b}u0061b{b}u00e9\",\"proc\":\"p\"}}", b = '\\');
        let r = parse_request(esc.as_bytes()).unwrap();
        assert_eq!(r.token, "abé");
        assert!(parse_request(br#"{"token":"\u00","proc":"p"}"#).is_err());
        assert!(parse_request(br#"{"token":"\q","proc":"p"}"#).is_err());
    }

    #[test]
    fn response_frames() {
        assert_eq!(compose(200, r#"{"ok":true}"#, true), r#"{"status":200,"body":{"ok":true}}"#);
        assert_eq!(compose(200, "", true), r#"{"status":200,"body":null}"#);
        assert_eq!(compose(502, "bad \"gateway\"\n", false), r#"{"status":502,"body":"bad \"gateway\""}"#);
        assert_eq!(compose(0, "{}", true), r#"{"status":502,"body":{}}"#, "nonsense status never leaks");
        assert_eq!(error_frame(413, "request_too_large"), r#"{"status":413,"body":{"error":{"code":"request_too_large","message":"request_too_large"}}}"#);
    }

    #[test]
    fn tag_fields_parse_and_default_to_none() {
        let r = parse_request(br#"{"token":"t","proc":"mail.threads","input":{"a":1},"ticket":"v1.u.1.n.k.t","ts":"1700000000","tag":"ab"}"#).unwrap();
        assert_eq!((r.ticket.as_deref(), r.ts.as_deref(), r.tag.as_deref()), (Some("v1.u.1.n.k.t"), Some("1700000000"), Some("ab")));
        assert_eq!(r.input_raw, r#"{"a":1}"#);
        let r2 = parse_request(br#"{"token":"t","proc":"whoami"}"#).unwrap();
        assert!(r2.ticket.is_none() && r2.ts.is_none() && r2.tag.is_none());
    }

    #[test]
    fn tag_mode_and_block_decision() {
        assert_eq!(TagMode::parse("enforce"), TagMode::Enforce);
        assert_eq!(TagMode::parse(" ENFORCE "), TagMode::Enforce);
        assert_eq!(TagMode::parse(""), TagMode::Observe);
        assert_eq!(TagMode::parse("anything"), TagMode::Observe);
        for st in [TagState::Valid, TagState::Missing, TagState::Invalid] {
            assert!(!should_block(TagMode::Observe, st, "mail.threads"), "observe kabhi block nahi");
        }
        assert!(!should_block(TagMode::Enforce, TagState::Valid, "mail.threads"));
        assert!(should_block(TagMode::Enforce, TagState::Missing, "mail.threads"));
        assert!(should_block(TagMode::Enforce, TagState::Invalid, "mail.threads"));
        assert!(!should_block(TagMode::Enforce, TagState::Missing, "kernel.ticket"), "ticket khud tag ke bina");
    }

    #[test]
    fn ts_window_and_tag_shape_and_message() {
        assert!(ts_fresh("1000", 1000) && ts_fresh("1120", 1000) && ts_fresh("880", 1000));
        assert!(!ts_fresh("1121", 1000) && !ts_fresh("879", 1000) && !ts_fresh("x", 1000) && !ts_fresh("", 1000));
        assert!(tag_shape_ok(&"a".repeat(64)) && !tag_shape_ok(&"A".repeat(64)) && !tag_shape_ok("abc"));
        assert_eq!(tag_message("mail.threads", "17", "ff"), "mail.threads.17.ff");
    }

    #[test]
    fn orgs3w_nonce_is_parsed_only_in_its_exact_shape() {
        let r = parse_request(br#"{"token":"t","proc":"org.overview","nonce":"00112233445566778899aabbccddeeff","input":null}"#).unwrap();
        assert_eq!(r.nonce.as_deref(), Some("00112233445566778899aabbccddeeff"));
        for bad in ["00112233445566778899AABBCCDDEEFF", "0011", "00112233445566778899aabbccddeeff00", "zz112233445566778899aabbccddeeff", ""] {
            let body = format!(r#"{{"token":"t","proc":"org.overview","nonce":"{bad}","input":null}}"#);
            assert!(parse_request(body.as_bytes()).unwrap().nonce.is_none(), "{bad}");
        }
        assert!(parse_request(br#"{"token":"t","proc":"org.overview","input":null}"#).unwrap().nonce.is_none(), "no nonce, no signed frame");
    }

    #[test]
    fn orgs3w_signed_frame_is_well_formed_and_refuses_anything_that_could_break_out() {
        let f = signed_frame(200, "eyJhIjoxfQ", "v1.kid.1700000000.AAA_-.BBB", Some("v1.00ff")).unwrap();
        assert_eq!(f, r#"{"status":200,"signed":1,"sig":"v1.kid.1700000000.AAA_-.BBB","mac":"v1.00ff","raw":"eyJhIjoxfQ"}"#);
        let g = signed_frame(409, "", "v1.k.1.a.b", None).unwrap();
        assert_eq!(g, r#"{"status":409,"signed":1,"sig":"v1.k.1.a.b","raw":""}"#);
        assert!(signed_frame(200, "a\"b", "v1.k.1.a.b", None).is_none(), "a quote in the body text");
        assert!(signed_frame(200, "ab", "v1\",\"status\":500", None).is_none(), "a quote in the signature text");
        assert!(signed_frame(200, "ab", "", None).is_none(), "no signature, no signed frame");
        assert!(signed_frame(200, "ab", "v1.k.1.a.b", Some("v1.\"x")).is_none(), "a quote in the mac text");
        assert!(signed_frame(200, "a+b/", "v1.k.1.a.b", None).is_none(), "standard base64 is not accepted, only base64url");
        assert!(signed_frame(7, "ab", "v1.k.1.a.b", None).unwrap().starts_with("{\"status\":502,"), "a status outside 100..599 is 502");
    }

    #[test]
    fn sealed_frame_adds_exactly_one_key_and_refuses_a_malformed_seal() {
        let seal = format!("v2.{}", "ab".repeat(64));
        let f = signed_frame_sealed(200, "eyJhIjoxfQ", "v1.k.1.a.b", Some("v1.00ff"), Some(&seal)).unwrap();
        assert_eq!(f, format!(r#"{{"status":200,"signed":1,"sig":"v1.k.1.a.b","mac":"v1.00ff","seal":"{seal}","raw":"eyJhIjoxfQ"}}"#));
        assert_eq!(signed_frame_sealed(200, "e30", "v1.k.1.a.b", Some("v1.00"), None), signed_frame(200, "e30", "v1.k.1.a.b", Some("v1.00")), "no seal, the old frame");
        for bad in ["v1.abcd", "v2.abcd", "v2.\",\"status\":500", ""] {
            assert!(signed_frame_sealed(200, "e30", "v1.k.1.a.b", Some("v1.00"), Some(bad)).is_none(), "{bad}");
        }
        assert!(signed_frame_sealed(200, "e30", "", None, Some(&seal)).is_none(), "no signature, no frame");
    }

    #[test]
    fn h9421_ask_is_parsed_only_as_the_exact_one_and_the_frame_keeps_valid_json() {
        assert!(parse_request(br#"{"token":"t","proc":"org.overview","nonce":"00112233445566778899aabbccddeeff","h9421":"1","input":null}"#).unwrap().h9421);
        for body in [r#"{"token":"t","proc":"org.overview","input":null}"#, r#"{"token":"t","proc":"org.overview","h9421":"yes","input":null}"#, r#"{"token":"t","proc":"org.overview","h9421":1,"input":null}"#] {
            assert!(!parse_request(body.as_bytes()).unwrap().h9421, "{body}");
        }
        let f = signed_frame(200, "e30", "v1.k.1.a.b", Some("v1.00")).unwrap();
        let si = "ax=(\"@status\" \"@path\";req);created=1;nonce=\"00\", axpq=(\"@status\")";
        let g = signed_frame_9421(&f, "sha-256=:AA==:, sha-512=:BB==:", si, "ax=:AA+/:, axpq=:BB==:").unwrap();
        assert!(g.ends_with(",\"raw\":\"e30\"}") && g.contains(",\"cd\":\"sha-256=:AA==:, sha-512=:BB==:\",\"si\":\"ax=(\\\"@status\\\" "), "{g}");
        assert!(g.contains("\"sg\":\"ax=:AA+/:, axpq=:BB==:\""));
        for (d, i, s) in [("a\\b", si, "x"), ("a", "b\nc", "x"), ("", si, "x"), ("a\"b", si, "x"), ("a", si, "x\"y")] {
            assert!(signed_frame_9421(&f, d, i, s).is_none(), "{d} {i} {s}");
        }
    }
}
