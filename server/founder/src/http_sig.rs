// ANEXOMAIL FOUNDER http_sig.rs (B13 T4f, 29 Nov 2026): the founder side of LITERAL RFC 9421 HTTP Message Signatures for browser-to-founder calls (Rust, Axum guard).
// Standards read before this code (research list D6-B13-T4F-RFC9421-RESEARCH-LIST-29NOV.md): RFC 9421 (signature base, Structured Field dictionaries, verifier rules), RFC 9530 (Content-Digest), IETF draft-ietf-wimse-http-signature-08 (covered components, nonce >= 64 bit, short expires, replay cache).
// Covered: "@method" "@path" "@query" and, when there is a body, "content-type" "content-digest". NOT @authority: Caddy fronts the founder and may rewrite it (WIMSE reason). Algorithm: hmac-sha256 only, key = HKDF of the session token with its OWN info label (domain separated from the old request MAC key).
// The old x-fo-sig stays and is still required; this signature is verified in ADDITION whenever the headers are present, and refused when bad. All refusals are CLOSED WORDS; nothing secret is ever returned or logged.
use base64::{engine::general_purpose::STANDARD as B64, Engine};
use hkdf::Hkdf;
use hmac::{Hmac, Mac};
use sha2::{Digest, Sha256, Sha512};
use subtle::ConstantTimeEq;

pub const LABEL: &str = "founder";
pub const TAG: &str = "anexo-founder-browser";
pub const ALG: &str = "hmac-sha256";
/// B12 vault (30 Nov 2026): the inner shield of the sealed vault. Every request under VAULT_PREFIX MUST carry hmac-sha512 (own HKDF-SHA512 key, info "http-sig-9421-512"); hmac-sha256 is refused there (sig_unknown_alg).
pub const ALG512: &str = "hmac-sha512";
pub const VAULT_PREFIX: &str = "/founder/v1/vault/";
/// Hub PART 3f profile photo (his 8 Dec 2026 20:53 order, Rule 52 ADVANCE): the photo doors carry pictures, so they get the SAME inner shield as the vault: hmac-sha512 only (own HKDF-SHA512 key); hmac-sha256 is refused there (sig_unknown_alg).
pub const PHOTO_PREFIX: &str = "/founder/v1/photo/";
/// The paths that must be signed with hmac-sha512 and carry the literal RFC 9421 signature (kernel wire.rs has the same rule, same vectors).
pub fn sha512_only(path: &str) -> bool { path.starts_with(VAULT_PREFIX) || path.starts_with(PHOTO_PREFIX) }
pub const MAX_LIFE: i64 = 300;
pub const FUTURE_SKEW: i64 = 30;
const DOMAIN: &str = "anexo-founder-v1";
const COV_BODY: &str = "(\"@method\" \"@path\" \"@query\" \"content-type\" \"content-digest\")";
const COV_NOBODY: &str = "(\"@method\" \"@path\" \"@query\")";

fn hex(b: &[u8]) -> String { b.iter().map(|x| format!("{x:02x}")).collect() }
// t4f_sign_hmac_sha256 (mirror of the kernel): key = HKDF-SHA256(token, salt DOMAIN, info "http-sig-9421")
fn key(token: &str) -> [u8; 32] { let mut k = [0u8; 32]; Hkdf::<Sha256>::new(Some(DOMAIN.as_bytes()), token.as_bytes()).expand(b"http-sig-9421", &mut k).expect("32 bytes"); k }
fn key512(token: &str) -> [u8; 64] { let mut k = [0u8; 64]; Hkdf::<Sha512>::new(Some(DOMAIN.as_bytes()), token.as_bytes()).expand(b"http-sig-9421-512", &mut k).expect("64 bytes"); k }
pub fn keyid(token: &str) -> String { hex(&Sha256::digest(token.as_bytes()))[..16].to_string() }
/// RFC 9530 Content-Digest value (t4f_digest_recompute: the founder recomputes this over the bytes it received).
pub fn content_digest(body: &[u8]) -> String { format!("sha-256=:{}:", B64.encode(Sha256::digest(body))) }
fn params(has_body: bool, created: i64, expires: i64, nonce: &str, token: &str, alg: &str) -> String {
    format!("{};created={created};expires={expires};nonce=\"{nonce}\";tag=\"{TAG}\";alg=\"{alg}\";keyid=\"{}\"", if has_body { COV_BODY } else { COV_NOBODY }, keyid(token))
}
fn base(method: &str, path: &str, ct_digest: Option<(&str, &str)>, params: &str) -> String {
    let mut b = format!("\"@method\": {method}\n\"@path\": {path}\n\"@query\": ?\n");
    if let Some((ct, d)) = ct_digest { b.push_str(&format!("\"content-type\": {ct}\n\"content-digest\": {d}\n")); }
    b.push_str(&format!("\"@signature-params\": {params}")); b
}
fn mac(token: &str, base: &str, alg: &str) -> Vec<u8> {
    if alg == ALG512 { let mut m = <Hmac<Sha512> as Mac>::new_from_slice(&key512(token)).expect("hmac key"); m.update(base.as_bytes()); m.finalize().into_bytes().to_vec() }
    else { let mut m = <Hmac<Sha256> as Mac>::new_from_slice(&key(token)).expect("hmac key"); m.update(base.as_bytes()); m.finalize().into_bytes().to_vec() }
}

// t4f_strict_parse: only the exact shape the kernel builds is accepted; anything else (extra, duplicate, reordered, non-ASCII, quoted wrong) is refused.
struct Parsed { has_body: bool, created: i64, expires: i64, nonce: String, tag: String, alg: String, keyid: String }
fn int(s: &str) -> Option<i64> { if s.is_empty() || s.len() > 12 || !s.bytes().all(|b| b.is_ascii_digit()) { None } else { s.parse().ok() } }
fn quoted<'a>(s: &'a str, name: &str) -> Option<&'a str> { let v = s.strip_prefix(name)?.strip_prefix("=\"")?.strip_suffix('"')?; if v.bytes().all(|b| b.is_ascii_alphanumeric() || b == b'-' || b == b'_') { Some(v) } else { None } }
fn parse_input(h: &str) -> Result<(Parsed, String), &'static str> {
    if !h.is_ascii() || h.len() > 400 { return Err("sig_bad_input"); }
    let p = h.strip_prefix(&format!("{LABEL}=")).ok_or("sig_bad_input")?;
    let (has_body, rest) = if let Some(r) = p.strip_prefix(COV_BODY) { (true, r) } else if let Some(r) = p.strip_prefix(COV_NOBODY) { (false, r) } else { return Err("sig_bad_input") };
    let parts: Vec<&str> = rest.strip_prefix(';').ok_or("sig_bad_input")?.split(';').collect();
    if parts.len() != 6 { return Err("sig_bad_input"); }
    let created = parts[0].strip_prefix("created=").and_then(int).ok_or("sig_bad_input")?;
    let expires = parts[1].strip_prefix("expires=").and_then(int).ok_or("sig_bad_input")?;
    let nonce = quoted(parts[2], "nonce").ok_or("sig_bad_input")?.to_string();
    let tag = quoted(parts[3], "tag").ok_or("sig_bad_input")?.to_string();
    let alg = quoted(parts[4], "alg").ok_or("sig_bad_input")?.to_string();
    let keyid = quoted(parts[5], "keyid").ok_or("sig_bad_input")?.to_string();
    Ok((Parsed { has_body, created, expires, nonce, tag, alg, keyid }, p.to_string()))
}
fn parse_signature(h: &str, want_len: usize) -> Result<Vec<u8>, &'static str> {
    let v = h.strip_prefix(&format!("{LABEL}=:")).and_then(|r| r.strip_suffix(':')).ok_or("sig_bad_signature_header")?;
    let b = B64.decode(v).map_err(|_| "sig_bad_signature_header")?;
    if b.len() != want_len || B64.encode(&b) != v { return Err("sig_bad_signature_header"); }
    Ok(b)
}

/// Verify one request. x_nonce = the x-fo-nonce header (t4f_replay_bound: the signature nonce MUST equal it, and the guard's per-session replay cache accepts that nonce once).
/// Returns a CLOSED WORD on refusal (t4f_closed_words): sig_bad_input, sig_bad_signature_header, sig_unknown_alg, sig_bad_tag, sig_bad_keyid, sig_nonce_mismatch, sig_missing_digest, sig_bad_digest, sig_bad_content_type, sig_future, sig_expired, sig_too_long, sig_mismatch (the guard in signed.rs adds sig_required under the vault prefix).
pub fn verify(token: &str, method: &str, path: &str, content_type: Option<&str>, digest_hdr: Option<&str>, body: &[u8], x_nonce: &str, sig_input: &str, sig: &str, now: i64) -> Result<(), &'static str> {
    let (p, params_str) = parse_input(sig_input)?;
    // t4f_allowed_alg: the allowed set is {hmac-sha256, hmac-sha512}; under the vault prefix ONLY hmac-sha512 (vault_alg_sha512_only); tag and key id are ours only
    if p.alg != ALG && p.alg != ALG512 { return Err("sig_unknown_alg"); }
    if sha512_only(path) && p.alg != ALG512 { return Err("sig_unknown_alg"); }
    let given = parse_signature(sig, if p.alg == ALG512 { 64 } else { 32 })?;
    if p.tag != TAG { return Err("sig_bad_tag"); }
    if p.keyid != keyid(token) { return Err("sig_bad_keyid"); }
    if p.nonce != x_nonce { return Err("sig_nonce_mismatch"); }
    // required components follow the body: a body must carry content-type + content-digest, an empty request must not
    if p.has_body != !body.is_empty() { return Err("sig_bad_input"); }
    // t4f_time_window: created at most 30 s in the future, not past expires, lifetime 1..=300 s
    if p.created > now + FUTURE_SKEW { return Err("sig_future"); }
    if p.expires < p.created || p.expires - p.created > MAX_LIFE || p.expires == p.created { return Err("sig_too_long"); }
    if now > p.expires { return Err("sig_expired"); }
    let ct_digest = if p.has_body {
        let ct = content_type.filter(|c| !c.is_empty() && c.len() <= 100 && c.bytes().all(|b| b.is_ascii_graphic() || b == b' ')).ok_or("sig_bad_content_type")?;
        let d = digest_hdr.ok_or("sig_missing_digest")?;
        let want = content_digest(body);
        if d.len() != want.len() || !bool::from(d.as_bytes().ct_eq(want.as_bytes())) { return Err("sig_bad_digest"); }
        Some((ct, d))
    } else { if digest_hdr.is_some() { return Err("sig_bad_digest"); } None };
    let want = mac(token, &base(method, path, ct_digest, &params_str), &p.alg);
    if bool::from(want.ct_eq(&given)) { Ok(()) } else { Err("sig_mismatch") }
}

/// test helper for the guard tests: the signature headers of an empty (GET) request, built exactly as the kernel builds them.
#[cfg(test)]
pub(crate) fn test_headers_no_body(token: &str, method: &str, path: &str, nonce: &str, created: i64) -> (String, String) {
    let p = params(false, created, created + 120, nonce, token, ALG);
    (format!("{LABEL}={p}"), format!("{LABEL}=:{}:", B64.encode(mac(token, &base(method, path, None, &p), ALG))))
}

#[cfg(test)]
mod tests {
    use super::*;
    const TOK: &str = "abababababababababababababababababababababababababababababababab";
    const NONCE: &str = "00112233445566778899aabbccddeeff";
    // the kernel (web-wasm/src/httpsig.rs) produces exactly this for the same inputs: created 1000, expires 1120, POST /founder/v1/x, application/json, body {"a":1}
    const KERNEL_SIG: &str = "+dC4NtaCk1aJyTpD0D1meg9ka4B9F8z6tErSBQLENjk=";
    fn make(method: &str, path: &str, ct: Option<&str>, body: &[u8], nonce: &str, created: i64, expires: i64, tok: &str) -> (String, String, Option<String>) { make_alg(method, path, ct, body, nonce, created, expires, tok, ALG) }
    fn make_alg(method: &str, path: &str, ct: Option<&str>, body: &[u8], nonce: &str, created: i64, expires: i64, tok: &str, alg: &str) -> (String, String, Option<String>) {
        let has = !body.is_empty(); let p = params(has, created, expires, nonce, tok, alg);
        let d = if has { Some(content_digest(body)) } else { None };
        let b = base(method, path, if has { Some((ct.unwrap(), d.as_deref().unwrap())) } else { None }, &p);
        (format!("{LABEL}={p}"), format!("{LABEL}=:{}:", B64.encode(mac(tok, &b, alg))), d)
    }
    fn ok_req() -> (String, String, Option<String>) { make("POST", "/founder/v1/x", Some("application/json"), b"{\"a\":1}", NONCE, 1000, 1120, TOK) }
    #[test] fn a_good_signed_request_with_a_body_and_without_passes() {
        let (i, s, d) = ok_req(); assert_eq!(verify(TOK, "POST", "/founder/v1/x", Some("application/json"), d.as_deref(), b"{\"a\":1}", NONCE, &i, &s, 1010), Ok(()));
        let (i, s, d) = make("GET", "/founder/v1/y", None, b"", NONCE, 1000, 1120, TOK); assert_eq!(verify(TOK, "GET", "/founder/v1/y", None, d.as_deref(), b"", NONCE, &i, &s, 1010), Ok(()));
    }
    #[test] fn the_kernel_vector_matches_byte_for_byte() {
        let (_, s, _) = ok_req(); assert_eq!(s, format!("{LABEL}=:{KERNEL_SIG}:"));
    }
    #[test] fn every_change_is_refused_with_a_closed_word() {
        let (i, s, d) = ok_req(); let v = |m: &str, p: &str, ct: Option<&str>, dd: Option<&str>, b: &[u8], n: &str, i: &str, s: &str, now: i64| verify(TOK, m, p, ct, dd, b, n, i, s, now);
        let (ct, dd) = (Some("application/json"), d.as_deref());
        assert_eq!(v("POST", "/founder/v1/x", ct, dd, b"{\"a\":2}", NONCE, &i, &s, 1010), Err("sig_bad_digest"));       // body changed, digest kept
        assert_eq!(v("POST", "/founder/v1/x", ct, Some(&content_digest(b"{\"a\":2}")), b"{\"a\":2}", NONCE, &i, &s, 1010), Err("sig_mismatch"));   // body and digest both changed
        assert_eq!(v("PUT", "/founder/v1/x", ct, dd, b"{\"a\":1}", NONCE, &i, &s, 1010), Err("sig_mismatch"));          // method
        assert_eq!(v("POST", "/founder/v1/z", ct, dd, b"{\"a\":1}", NONCE, &i, &s, 1010), Err("sig_mismatch"));         // path
        assert_eq!(v("POST", "/founder/v1/x", Some("text/plain"), dd, b"{\"a\":1}", NONCE, &i, &s, 1010), Err("sig_mismatch")); // content type
        assert_eq!(v("POST", "/founder/v1/x", ct, None, b"{\"a\":1}", NONCE, &i, &s, 1010), Err("sig_missing_digest"));
        assert_eq!(v("POST", "/founder/v1/x", None, dd, b"{\"a\":1}", NONCE, &i, &s, 1010), Err("sig_bad_content_type"));
        assert_eq!(v("POST", "/founder/v1/x", ct, dd, b"{\"a\":1}", "ffeeddccbbaa99887766554433221100", &i, &s, 1010), Err("sig_nonce_mismatch"));
        assert_eq!(v("POST", "/founder/v1/x", ct, dd, b"{\"a\":1}", NONCE, &i, &s, 1121), Err("sig_expired"));
        assert_eq!(v("POST", "/founder/v1/x", ct, dd, b"{\"a\":1}", NONCE, &i, &s, 960), Err("sig_future"));
        assert_eq!(v("POST", "/founder/v1/x", ct, dd, b"{\"a\":1}", NONCE, &i, &s, 970), Ok(()));                        // 30 s in the future is still inside the skew
        assert_eq!(v("POST", "/founder/v1/x", ct, dd, b"", NONCE, &i, &s, 1010), Err("sig_bad_input"));                  // header says body, request has none
        let other = verify(&"cd".repeat(32), "POST", "/founder/v1/x", ct, dd, b"{\"a\":1}", NONCE, &i, &s, 1010); assert_eq!(other, Err("sig_bad_keyid"));
        let (i3, s3, d3) = make("GET", "/founder/v1/y", None, b"", NONCE, 1000, 1120, TOK); assert_eq!(v("GET", "/founder/v1/y", None, Some("sha-256=:AA==:"), b"", NONCE, &i3, &s3, 1010), Err("sig_bad_digest")); assert!(d3.is_none());
    }
    #[test] fn lifetime_and_parameters_are_strict() {
        let (i, s, d) = make("POST", "/founder/v1/x", Some("application/json"), b"x", NONCE, 1000, 1301, TOK); assert_eq!(verify(TOK, "POST", "/founder/v1/x", Some("application/json"), d.as_deref(), b"x", NONCE, &i, &s, 1010), Err("sig_too_long"));
        let (i, s, d) = make("POST", "/founder/v1/x", Some("application/json"), b"x", NONCE, 1000, 1300, TOK); assert_eq!(verify(TOK, "POST", "/founder/v1/x", Some("application/json"), d.as_deref(), b"x", NONCE, &i, &s, 1010), Ok(()));
        let (i, s, d) = make("POST", "/founder/v1/x", Some("application/json"), b"x", NONCE, 1000, 1000, TOK); assert_eq!(verify(TOK, "POST", "/founder/v1/x", Some("application/json"), d.as_deref(), b"x", NONCE, &i, &s, 1000), Err("sig_too_long"));
        let (i, s, d) = make("POST", "/founder/v1/x", Some("application/json"), b"x", NONCE, 1000, 1100, TOK);
        let go = |i: &str, s: &str| verify(TOK, "POST", "/founder/v1/x", Some("application/json"), d.as_deref(), b"x", NONCE, i, s, 1010);
        assert_eq!(go(&i.replace("hmac-sha256", "hmac-sha512"), &s), Err("sig_bad_signature_header"));   // a sha512 header needs a 64-byte signature
        assert_eq!(go(&i.replace("hmac-sha256", "hmac-sha384"), &s), Err("sig_unknown_alg"));
        assert_eq!(go(&i.replace(TAG, "other"), &s), Err("sig_bad_tag"));
        assert_eq!(go(&format!("{i};extra=1"), &s), Err("sig_bad_input"));
        assert_eq!(go(&i.replace("founder=", "sig1="), &s), Err("sig_bad_input"));
        assert_eq!(go(&i.replace(";created=1000;expires=1100", ";expires=1100;created=1000"), &s), Err("sig_bad_input"));      // reordered
        assert_eq!(go(&i.replace("\"content-digest\"", "\"content-digest\" \"@authority\""), &s), Err("sig_bad_input"));          // a component we do not cover
        assert_eq!(go(&format!("{i}\u{00e9}"), &s), Err("sig_bad_input"));                                                     // non-ASCII
        assert_eq!(go(&i, "founder=:AAAA:"), Err("sig_bad_signature_header"));
        assert_eq!(go(&i, &s.replace(":", ";")), Err("sig_bad_signature_header"));
        assert_eq!(go(&i, &format!("sig1={}", &s[5..])), Err("sig_bad_signature_header"));
        assert_eq!(go(&i, &s.replace("founder=:", "founder=: ")), Err("sig_bad_signature_header"));
        assert_eq!(go(&i, &s), Ok(()));
    }
    const KERNEL_SIG512: &str = "ye84Am9RYtZ7zpThoElbcR8Cvr9O1Gx8g7wY+jQ5/Mu11wFJ6pe2EhtLcJlP4Xf+qwOhx1LkZ6/HTl//imZHDw==";
    #[test] fn vault_paths_demand_hmac_sha512_and_it_matches_the_kernel() {
        let vp = "/founder/v1/vault/open";
        let (i, s, d) = make_alg("POST", vp, Some("application/json"), b"{\"a\":1}", NONCE, 1000, 1120, TOK, ALG512);
        assert_eq!(s, format!("{LABEL}=:{KERNEL_SIG512}:"));                                                                       // byte for byte what the kernel builds
        assert_eq!(verify(TOK, "POST", vp, Some("application/json"), d.as_deref(), b"{\"a\":1}", NONCE, &i, &s, 1010), Ok(()));
        assert_eq!(verify(TOK, "POST", vp, Some("application/json"), d.as_deref(), b"{\"a\":2}", NONCE, &i, &s, 1010), Err("sig_bad_digest"));
        let (i2, s2, d2) = make_alg("POST", vp, Some("application/json"), b"{\"a\":1}", NONCE, 1000, 1120, TOK, ALG);               // sha256 on a vault path
        assert_eq!(verify(TOK, "POST", vp, Some("application/json"), d2.as_deref(), b"{\"a\":1}", NONCE, &i2, &s2, 1010), Err("sig_unknown_alg"));
        let (i3, s3, d3) = make_alg("POST", "/founder/v1/other", Some("application/json"), b"{\"a\":1}", NONCE, 1000, 1120, TOK, ALG512);     // sha512 elsewhere is allowed (stronger)
        assert_eq!(verify(TOK, "POST", "/founder/v1/other", Some("application/json"), d3.as_deref(), b"{\"a\":1}", NONCE, &i3, &s3, 1010), Ok(()));
        let (i4, s4, d4) = make_alg("POST", vp, Some("application/json"), b"{\"a\":1}", NONCE, 1000, 1120, TOK, ALG512);              // a sha512 signature moved to another path
        assert_eq!(verify(TOK, "POST", "/founder/v1/vault/put", Some("application/json"), d4.as_deref(), b"{\"a\":1}", NONCE, &i4, &s4, 1010), Err("sig_mismatch"));
        assert_eq!(verify(TOK, "POST", vp, Some("application/json"), d4.as_deref(), b"{\"a\":1}", NONCE, &i4, &format!("{LABEL}=:{}:", B64.encode([7u8; 32])), 1010), Err("sig_bad_signature_header"));
    }
    const PHOTO_SIG512: &str = "N7CZf8ki1eXkU4oR7+BgKQtvxVkBorKavfqe5vmvTOAupZ/XIuDahQIUbeeQTuA5kCDSuKbEgJCogl4JqNSHwQ==";   // the same rule for the founder path /founder/v1/photo/put (founder has no photo doors; the rule is copied with the Desk file)
    #[test] fn photo_paths_demand_hmac_sha512_like_the_vault_and_match_the_kernel() {
        let pp = "/founder/v1/photo/put";
        let (i, s, d) = make_alg("POST", pp, Some("application/json"), b"{\"a\":1}", NONCE, 1000, 1120, TOK, ALG512);
        assert_eq!(s, format!("{LABEL}=:{PHOTO_SIG512}:"));                                                                        // byte for byte what the kernel builds
        assert_eq!(verify(TOK, "POST", pp, Some("application/json"), d.as_deref(), b"{\"a\":1}", NONCE, &i, &s, 1010), Ok(()));
        let (i2, s2, d2) = make_alg("POST", pp, Some("application/json"), b"{\"a\":1}", NONCE, 1000, 1120, TOK, ALG);               // sha256 on a photo path
        assert_eq!(verify(TOK, "POST", pp, Some("application/json"), d2.as_deref(), b"{\"a\":1}", NONCE, &i2, &s2, 1010), Err("sig_unknown_alg"));
        assert!(sha512_only("/founder/v1/photo/get") && sha512_only("/founder/v1/vault/open") && !sha512_only("/founder/v1/photograph") && !sha512_only("/founder/v1/me"));
        assert_eq!(verify(TOK, "POST", "/founder/v1/photo/remove", Some("application/json"), d.as_deref(), b"{\"a\":1}", NONCE, &i, &s, 1010), Err("sig_mismatch"));   // moved to another photo door
    }
    #[test] fn a_refusal_word_never_carries_a_secret() {
        for w in ["sig_bad_input", "sig_bad_signature_header", "sig_unknown_alg", "sig_bad_tag", "sig_bad_keyid", "sig_nonce_mismatch", "sig_missing_digest", "sig_bad_digest", "sig_bad_content_type", "sig_future", "sig_expired", "sig_too_long", "sig_mismatch"] { assert!(w.starts_with("sig_") && !w.contains(TOK)); }
    }
}
