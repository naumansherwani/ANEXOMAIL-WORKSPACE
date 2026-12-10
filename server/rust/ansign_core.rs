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

/// The doors that are signed today. The first screens to be verified are the dashboard ones (P4 order, A3); more areas are added only when they are wired in the browser too.
const SIGNED_PREFIXES: &[&str] = &["/rpc/dashboard."];

pub fn is_signed_path(path: &str) -> bool {
    SIGNED_PREFIXES.iter().any(|p| path.starts_with(p)) && path.len() <= 128 && path.bytes().all(|b| b.is_ascii_alphanumeric() || matches!(b, b'/' | b'.' | b'-' | b'_'))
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
        assert!(!is_signed_path("/rpc/mail.list"));
        assert!(!is_signed_path("/rpc/dashboard"));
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
}
