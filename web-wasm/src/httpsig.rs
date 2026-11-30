// ANEXOMAIL FOUNDER kernel httpsig.rs (FV-15, 1 Dec 2026): the browser side of LITERAL RFC 9421 HTTP Message Signatures for the founder vault doors, made in the ONE kernel.
// Carbon copy of the Desk kernel function wire.rs signature_headers (same covered components, RFC 9530 Content-Digest, nonce bound to x-fo-nonce, 120 s life), founder names.
// Every path under /founder/v1/vault/ is signed with hmac-sha512 (own HKDF-SHA512 key, info "http-sig-9421-512"); other founder paths may use hmac-sha256. The "token" is the per-token request key as 64 hex chars.
// RULE 52 COMBO: S = RFC 9421 + RFC 9530 + IETF WIMSE HTTP-signature draft; M = N/A (no mail path); L = refusals are closed words, nothing secret is returned or logged.
use hkdf::Hkdf;
use hmac::{Hmac, Mac};
use sha2::{Digest, Sha256, Sha512};

pub const DOMAIN: &str = "anexo-founder-v1";
pub const SIG_LABEL: &str = "founder";
pub const SIG_TAG: &str = "anexo-founder-browser";
pub const SIG_LIFE_SECS: i64 = 120;
pub const VAULT_PREFIX: &str = "/founder/v1/vault/";
const COV_BODY: &str = "(\"@method\" \"@path\" \"@query\" \"content-type\" \"content-digest\")";
const COV_NOBODY: &str = "(\"@method\" \"@path\" \"@query\")";
fn hex(b: &[u8]) -> String { b.iter().map(|x| format!("{x:02x}")).collect() }
fn nonce_ok(n: &str) -> bool { n.len() == 32 && n.bytes().all(|b| matches!(b, b'0'..=b'9' | b'a'..=b'f')) }
fn method_ok(m: &str) -> bool { matches!(m, "GET" | "POST" | "PUT" | "PATCH" | "DELETE") }
fn path_ok(p: &str) -> bool { p.starts_with("/founder/v1/") && p.len() <= 200 && p.bytes().all(|b| b.is_ascii_graphic()) && !p.contains('?') }
fn sig_key512(token: &str) -> [u8; 64] { let mut k = [0u8; 64]; Hkdf::<Sha512>::new(Some(DOMAIN.as_bytes()), token.as_bytes()).expand(b"http-sig-9421-512", &mut k).expect("64 bytes"); k }
fn sig_key(token: &str) -> [u8; 32] { let mut k = [0u8; 32]; Hkdf::<Sha256>::new(Some(DOMAIN.as_bytes()), token.as_bytes()).expand(b"http-sig-9421", &mut k).expect("32 bytes"); k }
/// RFC 9530 value sha-256=:base64:
pub fn content_digest(body: &[u8]) -> String { use base64::{engine::general_purpose::STANDARD, Engine}; format!("sha-256=:{}:", STANDARD.encode(Sha256::digest(body))) }
fn sig_keyid(token: &str) -> String { hex(&Sha256::digest(token.as_bytes()))[..16].to_string() }
/// JSON {"content-digest" (only with a body), "signature-input", "signature"} for those three request headers.
pub fn signature_headers(token: &str, method: &str, path: &str, content_type: &str, nonce_hex: &str, created: i64, body: &[u8]) -> Result<String, &'static str> {
    use base64::{engine::general_purpose::STANDARD, Engine};
    if !method_ok(method) { return Err("bad_method"); }
    if !path_ok(path) { return Err("bad_path"); }
    if !nonce_ok(nonce_hex) { return Err("bad_nonce"); }
    if token.len() != 64 || !token.bytes().all(|b| b.is_ascii_hexdigit()) { return Err("no_session"); }
    if created < 1 { return Err("bad_time"); }
    let has_body = !body.is_empty();
    if has_body && (content_type.is_empty() || content_type.len() > 100 || !content_type.bytes().all(|b| b.is_ascii_graphic() || b == b' ')) { return Err("bad_content_type"); }
    let sha512 = path.starts_with(VAULT_PREFIX); let alg = if sha512 { "hmac-sha512" } else { "hmac-sha256" };
    let params = format!("{};created={created};expires={};nonce=\"{nonce_hex}\";tag=\"{SIG_TAG}\";alg=\"{alg}\";keyid=\"{}\"", if has_body { COV_BODY } else { COV_NOBODY }, created + SIG_LIFE_SECS, sig_keyid(token));
    let digest = content_digest(body);
    let mut base = format!("\"@method\": {method}\n\"@path\": {path}\n\"@query\": ?\n");
    if has_body { base.push_str(&format!("\"content-type\": {content_type}\n\"content-digest\": {digest}\n")); }
    base.push_str(&format!("\"@signature-params\": {params}"));
    let tag_bytes: Vec<u8> = if sha512 {
        let mut m = <Hmac<Sha512> as Mac>::new_from_slice(&sig_key512(token)).map_err(|_| "bad_key")?;
        m.update(base.as_bytes()); m.finalize().into_bytes().to_vec()
    } else {
        let mut m = <Hmac<Sha256> as Mac>::new_from_slice(&sig_key(token)).map_err(|_| "bad_key")?;
        m.update(base.as_bytes()); m.finalize().into_bytes().to_vec()
    };
    let sig = format!("{SIG_LABEL}=:{}:", STANDARD.encode(tag_bytes));
    let mut o = serde_json::json!({"signature-input": format!("{SIG_LABEL}={params}"), "signature": sig});
    if has_body { o["content-digest"] = serde_json::Value::String(digest); }
    Ok(o.to_string())
}

#[cfg(test)]
mod tests {
    use super::*;
    const TOK: &str = "abababababababababababababababababababababababababababababababab";
    const NONCE: &str = "00112233445566778899aabbccddeeff";
    // the SERVER (server/founder/src/http_sig.rs) test vectors for the same inputs: created 1000, expires 1120, application/json, body {"a":1}
    const SERVER_SIG256: &str = "+dC4NtaCk1aJyTpD0D1meg9ka4B9F8z6tErSBQLENjk=";
    const SERVER_SIG512: &str = "ye84Am9RYtZ7zpThoElbcR8Cvr9O1Gx8g7wY+jQ5/Mu11wFJ6pe2EhtLcJlP4Xf+qwOhx1LkZ6/HTl//imZHDw==";
    fn sig_of(path: &str) -> String { let o: serde_json::Value = serde_json::from_str(&signature_headers(TOK, "POST", path, "application/json", NONCE, 1000, b"{\"a\":1}").unwrap()).unwrap(); o["signature"].as_str().unwrap().to_string() }
    #[test] fn the_sha256_vector_matches_the_server_byte_for_byte() { assert_eq!(sig_of("/founder/v1/x"), format!("founder=:{SERVER_SIG256}:")); }
    #[test] fn the_vault_vector_is_hmac_sha512_and_matches_the_server() { assert_eq!(sig_of("/founder/v1/vault/open"), format!("founder=:{SERVER_SIG512}:")); }
    #[test] fn inputs_are_validated_with_closed_words() {
        assert_eq!(signature_headers("short", "POST", "/founder/v1/vault/x", "application/json", NONCE, 1000, b"x"), Err("no_session"));
        assert_eq!(signature_headers(TOK, "TRACE", "/founder/v1/vault/x", "application/json", NONCE, 1000, b"x"), Err("bad_method"));
        assert_eq!(signature_headers(TOK, "POST", "/other", "application/json", NONCE, 1000, b"x"), Err("bad_path"));
        assert_eq!(signature_headers(TOK, "POST", "/founder/v1/vault/x?a=1", "application/json", NONCE, 1000, b"x"), Err("bad_path"));
        assert_eq!(signature_headers(TOK, "POST", "/founder/v1/vault/x", "application/json", "zz", 1000, b"x"), Err("bad_nonce"));
        assert_eq!(signature_headers(TOK, "POST", "/founder/v1/vault/x", "application/json", NONCE, 0, b"x"), Err("bad_time"));
        assert_eq!(signature_headers(TOK, "POST", "/founder/v1/vault/x", "", NONCE, 1000, b"x"), Err("bad_content_type"));
        assert!(signature_headers(TOK, "POST", "/founder/v1/vault/x", "application/json", NONCE, 1000, b"").map(|s| !s.contains("content-digest")).unwrap());
    }
}
