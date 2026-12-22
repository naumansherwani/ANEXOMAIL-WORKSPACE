//! AW-HTTPSIG (22 Dec 2026, Rule 52, awam kernel): the browser checks the LITERAL RFC 9421 response signature of an awam answer. Module `answer9421@1`.
//! The server (server/rust/ansign_glue.rs sign_9421) sends three standard fields beside the older proofs:
//!   Content-Digest  (RFC 9530): sha-256=:<base64>:, sha-512=:<base64>:
//!   Signature-Input (RFC 9421): ax=<params>, axpq=<params>     two members: Ed25519 AND ML-DSA-65
//!   Signature       (RFC 9421): ax=:<base64>:, axpq=:<base64>:
//! Covered components: "@status" "content-type" "content-digest" "@method";req "@path";req (the response-binding shape of draft-ietf-wimse-http-signature-09).
//! This module RECOMPUTES everything it can: both digests from the bytes that arrived, the key id from the keys given, both parameter lists from the one value it
//! reads (created), and both signature bases. The fields the server sent must then be EQUAL to the recomputed text, so no parser of a foreign text decides anything.
//! BOTH members must verify; one alone is never enough. Pure functions only: no network, no DOM.
use base64::{engine::general_purpose::STANDARD, Engine};
use ed25519_dalek::{Signature, VerifyingKey};
use sha2::{Digest, Sha256, Sha512};

pub const OK: u32 = 0;
pub const MALFORMED: u32 = 1; // a key or a field is not in its fixed shape
pub const BAD_NONCE: u32 = 2; // the nonce the caller sent is not 32 lowercase hex characters
pub const BAD_INPUT: u32 = 3; // Signature-Input is not the text this call must have (other components, other nonce, other key id, other tag, other lifetime)
pub const STALE: u32 = 4; // created is outside the window
pub const BAD_SIG: u32 = 5; // the Ed25519 member does not verify
pub const BAD_DIGEST: u32 = 6; // Content-Digest is not the SHA-256 AND SHA-512 of the bytes that arrived
pub const PQ_KEY: u32 = 7; // the ML-DSA-65 key given is not a valid FIPS 204 key
pub const BAD_PQ_SIG: u32 = 8; // the ML-DSA-65 member does not verify
pub const MISSING: u32 = 9; // one of the three fields is absent

pub const COVERED: &str = "(\"@status\" \"content-type\" \"content-digest\" \"@method\";req \"@path\";req)";
pub const TAG_ED: &str = "anexo-awam-answer";
pub const TAG_PQ: &str = "anexo-awam-answer-pq";
pub const LIFE_S: i64 = 120;
pub const CT: &str = "application/json";
pub const PQ_CTX: &[u8] = b"anexo-awam-answer-9421-v1";

fn nonce_ok(n: &str) -> bool { n.len() == 32 && n.bytes().all(|b| b.is_ascii_digit() || (b'a'..=b'f').contains(&b)) }
fn path_ok(p: &str) -> bool { p.starts_with("/rpc/") && p.len() <= 200 && p.bytes().all(|b| b.is_ascii_graphic() && b != b'"' && b != b'\\' && b != b'?') }

/// RFC 9530 value with both digests of `body`.
pub fn content_digest(body: &[u8]) -> String {
    format!("sha-256=:{}:, sha-512=:{}:", STANDARD.encode(Sha256::digest(body)), STANDARD.encode(Sha512::digest(body)))
}

/// The parameters one member must have for this call.
pub fn params(pq: bool, created: i64, nonce: &str, kid: &str) -> String {
    let head = format!("{COVERED};created={created};expires={};nonce=\"{nonce}\";keyid=\"{kid}\"", created + LIFE_S);
    if pq { format!("{head};tag=\"{TAG_PQ}\"") } else { format!("{head};alg=\"ed25519\";tag=\"{TAG_ED}\"") }
}

/// The RFC 9421 signature base of one member.
pub fn base(status: u32, digest: &str, path: &str, params: &str) -> String {
    format!("\"@status\": {status}\n\"content-type\": {CT}\n\"content-digest\": {digest}\n\"@method\";req: POST\n\"@path\";req: {path}\n\"@signature-params\": {params}")
}

/// `created` as the server wrote it: digits only, right after the covered list of the first member. None for anything else.
fn created_of(input: &str) -> Option<i64> {
    let rest = input.strip_prefix("ax=")?.strip_prefix(COVERED)?.strip_prefix(";created=")?;
    let end = rest.find(';')?;
    let d = &rest[..end];
    if d.is_empty() || d.len() > 12 || !d.bytes().all(|b| b.is_ascii_digit()) || (d.len() > 1 && d.starts_with('0')) { return None; }
    d.parse().ok()
}

/// The two byte sequences of the Signature field: exactly `ax=:<base64>:, axpq=:<base64>:`, 64 and 3309 bytes.
fn members(sig: &str) -> Option<([u8; 64], Vec<u8>)> {
    let (a, b) = sig.split_once(", axpq=:")?;
    let ed = STANDARD.decode(a.strip_prefix("ax=:")?.strip_suffix(':')?).ok()?;
    let pq = STANDARD.decode(b.strip_suffix(':')?).ok()?;
    if pq.len() != 3309 { return None; }
    Some((<[u8; 64]>::try_from(ed.as_slice()).ok()?, pq))
}

/// Checks one answer. `status` is the status that arrived, `path` the door that was called, `nonce` the one-call nonce the browser chose.
/// Returns OK or the first reason it refuses. Both members are always checked and both must pass.
#[allow(clippy::too_many_arguments)]
pub fn verify(ed_pub: &[u8], pq_pub: &[u8], status: u32, path: &str, nonce: &str, now_s: i64, skew_s: i64, body: &[u8], digest: &str, input: &str, signature: &str) -> u32 {
    use fips204::ml_dsa_65 as m;
    use fips204::traits::{SerDes, Verifier};
    if digest.is_empty() || input.is_empty() || signature.is_empty() { return MISSING; }
    if !nonce_ok(nonce) { return BAD_NONCE; }
    if !(100..=599).contains(&status) || !path_ok(path) { return MALFORMED; }
    let (Ok(ed_pub_a), Ok(pq_pub_a)) = (<[u8; 32]>::try_from(ed_pub), <[u8; m::PK_LEN]>::try_from(pq_pub)) else { return MALFORMED };
    // 1. the digest of the bytes that arrived (SHA-256 AND SHA-512)
    if digest != content_digest(body) { return BAD_DIGEST; }
    // 2. the only value read from the server's text is `created`; everything else is rebuilt and must be equal
    let Some(created) = created_of(input) else { return BAD_INPUT };
    let kid = crate::answer::kid(ed_pub, pq_pub);
    let (ed_params, pq_params) = (params(false, created, nonce, &kid), params(true, created, nonce, &kid));
    if input != format!("ax={ed_params}, axpq={pq_params}") { return BAD_INPUT; }
    if (now_s - created).abs() > skew_s || now_s > created + LIFE_S + skew_s { return STALE; }
    // 3. both members
    let Some((ed_sig, pq_sig)) = members(signature) else { return MALFORMED };
    let Ok(vk) = VerifyingKey::from_bytes(&ed_pub_a) else { return MALFORMED };
    let Ok(pk) = m::PublicKey::try_from_bytes(pq_pub_a) else { return PQ_KEY };
    let ed_ok = vk.verify_strict(base(status, digest, path, &ed_params).as_bytes(), &Signature::from_bytes(&ed_sig)).is_ok();
    let pq_ok = <[u8; m::SIG_LEN]>::try_from(pq_sig.as_slice()).is_ok_and(|s| pk.verify(base(status, digest, path, &pq_params).as_bytes(), &s, PQ_CTX));
    if !ed_ok { return BAD_SIG; }
    if !pq_ok { return BAD_PQ_SIG; }
    OK
}

#[cfg(test)]
mod tests {
    use super::*;

    /// Made by the SERVER code (server/rust/ansign_glue.rs, test print_9421_vector_for_the_kernel): a different implementation must verify what the server signed.
    fn vector() -> std::collections::HashMap<String, String> {
        include_str!("answer9421_vector.txt").lines().filter_map(|l| l.split_once('=').map(|(k, v)| (k.to_string(), v.to_string()))).collect()
    }
    fn b64url(s: &str) -> Vec<u8> { base64::engine::general_purpose::URL_SAFE_NO_PAD.decode(s).unwrap() }
    const NOW: i64 = 1_700_000_010;

    fn run(f: impl Fn(&mut std::collections::HashMap<String, String>), status: u32, now: i64) -> u32 {
        let mut v = vector();
        f(&mut v);
        verify(&b64url(&v["VECTOR_ED_PUB"]), &b64url(&v["VECTOR_PQ_PUB"]), status, &v["VECTOR_PATH"], &v["VECTOR_NONCE"], now, 120, v["VECTOR_BODY"].as_bytes(), &v["VECTOR_DIGEST"], &v["VECTOR_INPUT"], &v["VECTOR_SIGNATURE"])
    }

    #[test]
    fn the_server_vector_verifies() {
        assert_eq!(run(|_| {}, 200, NOW), OK);
    }

    #[test]
    fn every_change_is_refused() {
        assert_eq!(run(|v| { v.insert("VECTOR_BODY".into(), "{\"result\":{\"data\":{\"ok\":true,\"org\":2}}}".into()); }, 200, NOW), BAD_DIGEST, "a changed number");
        assert_eq!(run(|_| {}, 409, NOW), BAD_SIG, "another status");
        assert_eq!(run(|v| { v.insert("VECTOR_PATH".into(), "/rpc/org.overview".into()); }, 200, NOW), BAD_SIG, "another door");
        assert_eq!(run(|v| { v.insert("VECTOR_NONCE".into(), "ffeeddccbbaa99887766554433221100".into()); }, 200, NOW), BAD_INPUT, "another call");
        assert_eq!(run(|v| { v.insert("VECTOR_NONCE".into(), "nope".into()); }, 200, NOW), BAD_NONCE);
        assert_eq!(run(|_| {}, 200, NOW + 400), STALE, "an old answer");
        assert_eq!(run(|_| {}, 200, NOW - 400), STALE, "an answer from the future");
        for k in ["VECTOR_DIGEST", "VECTOR_INPUT", "VECTOR_SIGNATURE"] {
            assert_eq!(run(|v| { v.insert(k.into(), String::new()); }, 200, NOW), MISSING, "{k}");
        }
        // a longer lifetime, another tag, an added parameter or another component list is not this call's input
        for (a, b) in [("expires=1700000120", "expires=1900000000"), ("anexo-awam-answer-pq", "anexo-awam-answer"), (";tag=\"anexo-awam-answer\"", ";tag=\"anexo-awam-answer\";x=1"), ("\"@status\" ", "")] {
            assert_eq!(run(|v| { let t = v["VECTOR_INPUT"].replacen(a, b, 1); v.insert("VECTOR_INPUT".into(), t); }, 200, NOW), BAD_INPUT, "{a}");
        }
        // one member alone is never enough
        assert_eq!(run(|v| { let t = v["VECTOR_SIGNATURE"].split_once(", ").unwrap().0.to_string(); v.insert("VECTOR_SIGNATURE".into(), t); }, 200, NOW), MALFORMED, "the Ed25519 member alone");
        assert_eq!(run(|v| { let s = v["VECTOR_SIGNATURE"].clone(); let (a, b) = s.split_once(", ").unwrap(); let mut ab = a.as_bytes().to_vec(); ab[10] = if ab[10] == b'A' { b'B' } else { b'A' }; v.insert("VECTOR_SIGNATURE".into(), format!("{}, {b}", String::from_utf8(ab).unwrap())); }, 200, NOW), BAD_SIG, "a changed Ed25519 member");
        assert_eq!(run(|v| { let s = v["VECTOR_SIGNATURE"].clone(); let (a, b) = s.split_once(", axpq=:").unwrap(); let mut bb = b.as_bytes().to_vec(); bb[100] = if bb[100] == b'A' { b'B' } else { b'A' }; v.insert("VECTOR_SIGNATURE".into(), format!("{a}, axpq=:{}", String::from_utf8(bb).unwrap())); }, 200, NOW), BAD_PQ_SIG, "a changed ML-DSA-65 member");
        // another key pair
        let v = vector();
        let mut ed = b64url(&v["VECTOR_ED_PUB"]);
        ed[0] ^= 1;
        let r = verify(&ed, &b64url(&v["VECTOR_PQ_PUB"]), 200, &v["VECTOR_PATH"], &v["VECTOR_NONCE"], NOW, 120, v["VECTOR_BODY"].as_bytes(), &v["VECTOR_DIGEST"], &v["VECTOR_INPUT"], &v["VECTOR_SIGNATURE"]);
        assert!(r == BAD_INPUT || r == MALFORMED, "another key: {r}");
    }

    #[test]
    fn texts_equal_the_server() {
        let v = vector();
        assert_eq!(content_digest(v["VECTOR_BODY"].as_bytes()), v["VECTOR_DIGEST"]);
        assert!(v["VECTOR_INPUT"].starts_with(&format!("ax={COVERED};created=1700000000;expires=1700000120;nonce=\"")));
        assert_eq!(v["VECTOR_INPUT"].matches("alg=").count(), 1, "only the registered Ed25519 name");
    }
}
