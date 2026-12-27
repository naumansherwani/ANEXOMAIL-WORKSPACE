// ============================================================================
// wimse2_http.rs — K11.4: the two halves of one signed call, shared by the awam engine (wimse2_glue.rs) and the witness program
// (server/org-witness) by #[path], so the sender and the receiver can never drift. It needs only the signing module and SHA-2; no web code.
// The rules of the texts live in wimse2_core.rs.
// ============================================================================
#![allow(dead_code)]   // the engine uses the receiver half, the witness the sender half; both are tested here
use crate::orghead_sig as sg;
use crate::wimse2_core as w;
use sha2::{Digest, Sha256, Sha512};

pub const CTYPE: &str = "application/json";

pub fn sha256_hex(b: &[u8]) -> String { w::hex(&Sha256::digest(b)) }
pub fn sha512_hex(b: &[u8]) -> String { w::hex(&Sha512::digest(b)) }
pub fn digest_of(body: &[u8]) -> String { w::digest_header(&Sha512::digest(body)) }

/// Random base64url of 18 bytes (144 bits), or None (never a guess).
pub fn nonce() -> Option<String> {
    use std::io::Read;
    let mut b = [0u8; 18];
    std::fs::File::open("/dev/urandom").ok()?.read_exact(&mut b).ok()?;
    Some(w::b64u(&b))
}

pub struct Signed { pub digest: String, pub input: String, pub signature: String, pub nonce: String }

/// Sign one request: two RFC 9421 signatures over the same covered parts, Ed25519 (tag of the draft) and ML-DSA-65 (our tag).
#[allow(clippy::too_many_arguments)]
pub fn sign_request(k: &sg::Keys, wit: &str, method: &str, path: &str, query: Option<&str>, body: &[u8], now: i64, aud: &str, want_signed: bool) -> Option<Signed> {
    let (n1, n2) = (nonce()?, nonce()?);
    let digest = digest_of(body);
    let q = w::query_value(query);
    let p1 = w::req_params(now, &n1, aud, want_signed);   // want_signed: ask the receiver for a signed answer (the witness doors)
    let p2 = w::req_params_pq(now, &n2, aud);
    let s1 = sg::sign_ed(k, w::req_base(method, path, &q, CTYPE, &digest, wit, &p1).as_bytes());
    let s2 = sg::sign_pq(k, w::req_base(method, path, &q, CTYPE, &digest, wit, &p2).as_bytes(), w::PQ_REQ_CTX)?;
    Some(Signed { digest, input: format!("wimse={p1}, pq={p2}"), signature: format!("wimse=:{}:, pq=:{}:", w::b64(&s1), w::b64(&s2)), nonce: n1 })
}

/// What the receiver needs from the request.
pub struct Parts<'a> {
    pub method: &'a str, pub path: &'a str, pub query: Option<&'a str>, pub ctype: &'a str, pub body: &'a [u8],
    pub wit: &'a str, pub digest: Option<&'a str>, pub input: Option<&'a str>, pub signature: Option<&'a str>,
}

/// Verify both signatures of a request against the keys bound to the identity. Returns (nonce of the WIMSE signature, its expiry).
/// The one-time claim of that nonce is the caller's next step.
pub fn verify_request(p: &Parts, ed_pub: &[u8], pq_pub: &[u8], now: i64, aud: &str) -> Result<(String, i64), w::Fail> {
    use w::Fail as F;
    if p.ctype != CTYPE { return Err(F::ContentType); }
    let digest = p.digest.ok_or(F::NoDigest)?;
    if !w::digest_ok_shape(digest) || digest != digest_of(p.body) { return Err(F::DigestWrong); }
    let all = w::parse_inputs(p.input.ok_or(F::NoInput)?).ok_or(F::InputShape)?;
    let a = w::find_by_tag(&all, w::TAG)?;
    let b = w::find_by_tag(&all, w::PQ_TAG)?;
    w::check_req_params(a, w::TAG, now, aud)?;
    w::check_req_params(b, w::PQ_TAG, now, aud)?;
    let sh = p.signature.ok_or(F::NoSig)?;
    let s1 = w::signature_of(sh, &a.label).ok_or(F::NoSig)?;
    let s2 = w::signature_of(sh, &b.label).ok_or(F::PqMissing)?;
    let q = w::query_value(p.query);
    if !sg::verify_ed(ed_pub, w::req_base(p.method, p.path, &q, p.ctype, digest, p.wit, &a.raw).as_bytes(), &s1) { return Err(F::SigBad); }
    if !sg::verify_pq(pq_pub, w::req_base(p.method, p.path, &q, p.ctype, digest, p.wit, &b.raw).as_bytes(), &s2, w::PQ_REQ_CTX) { return Err(F::PqBad); }
    Ok((a.nonce.clone(), a.expires))
}

/// Sign one response (draft-09 signed responses, with wimse-req-nonce), both algorithms.
#[allow(clippy::too_many_arguments)]
pub fn sign_response(k: &sg::Keys, wit: &str, status: u16, method: &str, path: &str, query: Option<&str>, body: &[u8], now: i64, req_nonce: &str) -> Option<Signed> {
    let (n1, n2) = (nonce()?, nonce()?);
    let digest = digest_of(body);
    let q = w::query_value(query);
    let p1 = w::resp_params(now, &n1, req_nonce, w::TAG);
    let p2 = w::resp_params(now, &n2, req_nonce, w::PQ_TAG);
    let s1 = sg::sign_ed(k, w::resp_base(status, method, path, &q, CTYPE, &digest, wit, &p1).as_bytes());
    let s2 = sg::sign_pq(k, w::resp_base(status, method, path, &q, CTYPE, &digest, wit, &p2).as_bytes(), w::PQ_RESP_CTX)?;
    Some(Signed { digest, input: format!("wimse={p1}, pq={p2}"), signature: format!("wimse=:{}:, pq=:{}:", w::b64(&s1), w::b64(&s2)), nonce: n1 })
}

/// The caller's check of a signed response.
#[allow(clippy::too_many_arguments)]
pub fn verify_response(p: &Parts, status: u16, ed_pub: &[u8], pq_pub: &[u8], now: i64, req_nonce: &str) -> Result<(), w::Fail> {
    use w::Fail as F;
    let digest = p.digest.ok_or(F::NoDigest)?;
    if digest != digest_of(p.body) { return Err(F::DigestWrong); }
    let all = w::parse_inputs(p.input.ok_or(F::NoInput)?).ok_or(F::InputShape)?;
    let a = w::find_by_tag(&all, w::TAG)?;
    let b = w::find_by_tag(&all, w::PQ_TAG)?;
    w::check_resp_params(a, w::TAG, now, req_nonce)?;
    w::check_resp_params(b, w::PQ_TAG, now, req_nonce)?;
    let sh = p.signature.ok_or(F::NoSig)?;
    let s1 = w::signature_of(sh, &a.label).ok_or(F::NoSig)?;
    let s2 = w::signature_of(sh, &b.label).ok_or(F::PqMissing)?;
    let q = w::query_value(p.query);
    if !sg::verify_ed(ed_pub, w::resp_base(status, p.method, p.path, &q, p.ctype, digest, p.wit, &a.raw).as_bytes(), &s1) { return Err(F::SigBad); }
    if !sg::verify_pq(pq_pub, w::resp_base(status, p.method, p.path, &q, p.ctype, digest, p.wit, &b.raw).as_bytes(), &s2, w::PQ_RESP_CTX) { return Err(F::PqBad); }
    Ok(())
}

/* ------------------------------------------------------------------ the identity token */

pub struct Claims { pub sub: String, pub jti: String, pub iat: i64, pub exp: i64, pub ed_pub: Vec<u8>, pub pq_sha256: String }

/// Issue a WIT signed by the issuer key (the issuer uses only its Ed25519 half; the receiver also demands the registry record of the token).
pub fn issue_wit(issuer: &sg::Keys, sub: &str, ed_pub: &[u8], pq_sha256: &str, now: i64, jti: &str) -> Option<String> {
    if !w::workload_ok(sub) || !w::nonce_ok(jti) || ed_pub.len() != 32 { return None; }
    let si = w::signing_input(&w::wit_header(&issuer.kid), &w::wit_claims(sub, now, now + w::WIT_LIFE, jti, &w::b64u(ed_pub), pq_sha256));
    Some(format!("{si}.{}", w::b64u(&sg::sign_ed(issuer, si.as_bytes()))))
}

/// Read and check a WIT against the issuer public key: header, issuer signature, claims and time. It does NOT read the registry.
pub fn read_wit(wit: &str, issuer_ed_pub: &[u8], issuer_kid: &str, now: i64) -> Result<Claims, w::Fail> {
    use w::Fail as F;
    if wit.len() > 4096 { return Err(F::TokenShape); }
    let parts: Vec<&str> = wit.split('.').collect();
    if parts.len() != 3 { return Err(F::TokenShape); }
    let header = w::b64u_dec(parts[0]).ok_or(F::TokenShape)?;
    if header != w::wit_header(issuer_kid).as_bytes() { return Err(F::TokenHeader); }
    let sig = w::b64u_dec(parts[2]).ok_or(F::TokenShape)?;
    if !sg::verify_ed(issuer_ed_pub, format!("{}.{}", parts[0], parts[1]).as_bytes(), &sig) { return Err(F::TokenSig); }
    let c: serde_json::Value = serde_json::from_slice(&w::b64u_dec(parts[1]).ok_or(F::TokenShape)?).map_err(|_| F::TokenShape)?;
    let s = |p: &str| c.pointer(p).and_then(|v| v.as_str()).unwrap_or("").to_string();
    if s("/iss") != w::ISSUER || s("/aud") != w::TRUST_DOMAIN { return Err(F::Issuer); }
    let sub = s("/sub");
    if !w::workload_ok(&sub) { return Err(F::Workload); }
    let jti = s("/jti");
    if !w::nonce_ok(&jti) { return Err(F::TokenShape); }
    let (iat, exp) = (c.get("iat").and_then(|v| v.as_i64()).ok_or(F::TokenTime)?, c.get("exp").and_then(|v| v.as_i64()).ok_or(F::TokenTime)?);
    if !w::wit_time_ok(iat, exp, now) { return Err(F::TokenTime); }
    if s("/cnf/jwk/kty") != "OKP" || s("/cnf/jwk/crv") != "Ed25519" || s("/cnf/jwk/alg") != "EdDSA" || s("/cnf/pq/alg") != "ML-DSA-65" { return Err(F::Cnf); }
    let ed_pub = w::b64u_dec(&s("/cnf/jwk/x")).filter(|x| x.len() == 32).ok_or(F::Cnf)?;
    Ok(Claims { sub, jti, iat, exp, ed_pub, pq_sha256: s("/cnf/pq/sha256") })
}

#[cfg(test)]
mod tests {
    use super::*;
    fn keys(n: u8) -> sg::Keys { sg::keys_from_seeds(&[n; 32], &[n.wrapping_add(1); 32]) }
    const PATH: &str = "/rpc/org.witness.feed";

    fn parts<'a>(s: &'a Signed, wit: &'a str, body: &'a [u8]) -> Parts<'a> {
        Parts { method: "POST", path: PATH, query: None, ctype: CTYPE, body, wit, digest: Some(&s.digest), input: Some(&s.input), signature: Some(&s.signature) }
    }

    #[test]
    fn a_signed_call_passes_and_every_change_is_refused() {
        let (iss, wl) = (keys(1), keys(3));
        let now = 1_800_000_000;
        let sub = "wimse://anexomail.com/witness-w-a-anexomail-com";
        let wit = issue_wit(&iss, sub, &wl.ed_pub, &sha256_hex(&wl.pq_pub), now, "j0123456789abcdefghijk").unwrap();
        let c = read_wit(&wit, &iss.ed_pub, &iss.kid, now + 5).unwrap();
        assert_eq!(c.sub, sub); assert_eq!(c.ed_pub, wl.ed_pub.to_vec()); assert_eq!(c.pq_sha256, sha256_hex(&wl.pq_pub));
        let body = b"{\"input\":{\"limit\":20}}";
        let s = sign_request(&wl, &wit, "POST", PATH, None, body, now, w::ENGINE, true).unwrap();
        let ok = verify_request(&parts(&s, &wit, body), &wl.ed_pub, &wl.pq_pub, now + 3, w::ENGINE).unwrap();
        assert_eq!(ok.0, s.nonce);
        // another body, path, method, query, audience, key, a missing post-quantum half
        assert_eq!(verify_request(&parts(&s, &wit, b"{}"), &wl.ed_pub, &wl.pq_pub, now, w::ENGINE), Err(w::Fail::DigestWrong));
        let mut p = parts(&s, &wit, body); p.path = "/rpc/org.witness.cosign";
        assert_eq!(verify_request(&p, &wl.ed_pub, &wl.pq_pub, now, w::ENGINE), Err(w::Fail::SigBad));
        let mut p = parts(&s, &wit, body); p.method = "GET";
        assert_eq!(verify_request(&p, &wl.ed_pub, &wl.pq_pub, now, w::ENGINE), Err(w::Fail::SigBad));
        let mut p = parts(&s, &wit, body); p.query = Some("a=1");
        assert_eq!(verify_request(&p, &wl.ed_pub, &wl.pq_pub, now, w::ENGINE), Err(w::Fail::SigBad));
        assert_eq!(verify_request(&parts(&s, &wit, body), &wl.ed_pub, &wl.pq_pub, now, "wimse://anexomail.com/other"), Err(w::Fail::Audience));
        let other = keys(9);
        assert_eq!(verify_request(&parts(&s, &wit, body), &other.ed_pub, &wl.pq_pub, now, w::ENGINE), Err(w::Fail::SigBad));
        assert_eq!(verify_request(&parts(&s, &wit, body), &wl.ed_pub, &other.pq_pub, now, w::ENGINE), Err(w::Fail::PqBad));
        let only_ed = s.input.split(", pq=").next().unwrap().to_string();
        let mut p = parts(&s, &wit, body); p.input = Some(&only_ed);
        assert_eq!(verify_request(&p, &wl.ed_pub, &wl.pq_pub, now, w::ENGINE), Err(w::Fail::PqMissing));
        assert_eq!(verify_request(&parts(&s, &wit, body), &wl.ed_pub, &wl.pq_pub, now + 600, w::ENGINE), Err(w::Fail::SigTime));
    }

    #[test]
    fn a_token_of_another_issuer_or_time_is_refused() {
        let (iss, wl, evil) = (keys(1), keys(3), keys(7));
        let now = 1_800_000_000;
        let wit = issue_wit(&iss, w::ENGINE, &wl.ed_pub, &sha256_hex(&wl.pq_pub), now, "j0123456789abcdefghijk").unwrap();
        assert_eq!(read_wit(&wit, &evil.ed_pub, &evil.kid, now).err(), Some(w::Fail::TokenHeader));
        assert_eq!(read_wit(&wit, &evil.ed_pub, &iss.kid, now).err(), Some(w::Fail::TokenSig));
        assert_eq!(read_wit(&wit, &iss.ed_pub, &iss.kid, now + w::WIT_LIFE + 1).err(), Some(w::Fail::TokenTime));
        assert_eq!(read_wit("a.b", &iss.ed_pub, &iss.kid, now).err(), Some(w::Fail::TokenShape));
        assert!(issue_wit(&iss, "wimse://evil.com/x", &wl.ed_pub, "00", now, "j0123456789abcdefghijk").is_none());
    }

    #[test]
    fn a_signed_answer_is_bound_to_its_request() {
        let e = keys(5);
        let now = 1_800_000_000;
        let body = b"{\"ok\":true}";
        let s = sign_response(&e, "w.i.t", 200, "POST", PATH, None, body, now, "n0123456789abcdefghijk").unwrap();
        let p = parts(&s, "w.i.t", body);
        assert_eq!(verify_response(&p, 200, &e.ed_pub, &e.pq_pub, now + 1, "n0123456789abcdefghijk"), Ok(()));
        assert_eq!(verify_response(&p, 201, &e.ed_pub, &e.pq_pub, now + 1, "n0123456789abcdefghijk"), Err(w::Fail::SigBad));
        assert_eq!(verify_response(&p, 200, &e.ed_pub, &e.pq_pub, now + 1, "other0123456789abcdefg"), Err(w::Fail::Replay));
    }
}
