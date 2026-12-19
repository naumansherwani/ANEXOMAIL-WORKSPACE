//! P4 AW-R52-A (Rule 52, ONE kernel): the browser checks the answer of the awam Rust engine. Module `answer@1`.
//! The server (server/rust/ansign_glue.rs) signs "anexo-awam-answer-v1\nMETHOD\nPATH\nNONCE\nTS\nsha256hex(body)" with Ed25519 AND ML-DSA-65 (FIPS 204, context
//! "anexo-awam-answer-v1") and sends both in ONE header `x-ax-sig` = v1.<kid>.<ts>.<ed sig b64url>.<ml-dsa sig b64url>. BOTH must verify: an answer with one half
//! missing, stripped or altered is refused, and so is an answer for another call (the nonce is chosen by the browser for ONE call), another door, or another time.
//! Pure functions only: no network, no DOM. The keys are given by the caller (fetched from GET /rpc/answer-keys over TLS); the key id is RECOMPUTED here from the keys.
use ed25519_dalek::{Signature, VerifyingKey};
use sha2::{Digest, Sha256};

pub const OK: u32 = 0;
pub const MALFORMED: u32 = 1; // header or key bytes are not in the fixed shape
pub const BAD_NONCE: u32 = 2; // the nonce the caller sent is not 32 lowercase hex characters
pub const UNKNOWN_KID: u32 = 3; // the key id in the header is not the id of the keys given
pub const STALE: u32 = 4; // answer time outside the window (device clock, or an old answer)
pub const BAD_SIG: u32 = 5; // Ed25519 half does not verify
pub const PQ_KEY: u32 = 7; // the ML-DSA-65 key given is not a valid FIPS 204 key
pub const BAD_PQ_SIG: u32 = 8; // ML-DSA-65 half does not verify
pub const MISSING: u32 = 9; // no header at all (the server did not sign: signing off, wrong door, or a stripped header)

pub const DOMAIN: &str = "anexo-awam-answer-v1";
pub const PQ_CTX: &[u8] = b"anexo-awam-answer-v1";

fn hex(b: &[u8]) -> String { b.iter().map(|x| format!("{x:02x}")).collect() }

/// The key id: first 8 bytes of SHA-256 over the Ed25519 key followed by the ML-DSA-65 key (16 hex). Same rule as the server.
pub fn kid(ed_pub: &[u8], pq_pub: &[u8]) -> String {
    let mut h = Sha256::new();
    h.update(ed_pub);
    h.update(pq_pub);
    hex(&h.finalize()[..8])
}

fn b64url(s: &str) -> Option<Vec<u8>> {
    let val = |c: u8| match c { b'A'..=b'Z' => Some(c - b'A'), b'a'..=b'z' => Some(c - b'a' + 26), b'0'..=b'9' => Some(c - b'0' + 52), b'-' => Some(62), b'_' => Some(63), _ => None };
    let mut out = Vec::with_capacity(s.len() * 3 / 4);
    let (mut acc, mut bits) = (0u32, 0u32);
    for &c in s.as_bytes() { acc = (acc << 6) | val(c)? as u32; bits += 6; if bits >= 8 { bits -= 8; out.push((acc >> bits) as u8); acc &= (1 << bits) - 1; } }
    if bits >= 6 { return None; }
    Some(out)
}

fn nonce_ok(n: &str) -> bool { n.len() == 32 && n.bytes().all(|b| b.is_ascii_digit() || (b'a'..=b'f').contains(&b)) }
fn kid_ok(k: &str) -> bool { k.len() == 16 && k.bytes().all(|b| b.is_ascii_digit() || (b'a'..=b'f').contains(&b)) }

/// The exact signed bytes (the server builds the same text from the same parts).
pub fn message(method: &str, path: &str, nonce: &str, ts: i64, body: &[u8]) -> Vec<u8> {
    format!("{DOMAIN}\n{}\n{path}\n{nonce}\n{ts}\n{}", method.to_ascii_uppercase(), hex(&Sha256::digest(body))).into_bytes()
}

/// Checks one answer. `ed_pub` 32 bytes, `pq_pub` 1952 bytes, `now_s` and `skew_s` in seconds. Returns OK or the first reason it refuses. Both signatures are always required.
pub fn verify(ed_pub: &[u8], pq_pub: &[u8], method: &str, path: &str, nonce: &str, now_s: i64, skew_s: i64, body: &[u8], header: &str) -> u32 {
    use fips204::ml_dsa_65 as m;
    use fips204::traits::{SerDes, Verifier};
    if header.is_empty() { return MISSING; }
    if !nonce_ok(nonce) { return BAD_NONCE; }
    let p: Vec<&str> = header.split('.').collect();
    if p.len() != 5 || p[0] != "v1" || !kid_ok(p[1]) { return MALFORMED; }
    let Ok(ts) = p[2].parse::<i64>() else { return MALFORMED };
    let (Some(ed_sig), Some(pq_sig)) = (b64url(p[3]), b64url(p[4])) else { return MALFORMED };
    if ed_sig.is_empty() || pq_sig.is_empty() { return MALFORMED; } // a stripped half is a malformed header, as on the server
    let (Ok(ed_pub_a), Ok(pq_pub_a)) = (<[u8; 32]>::try_from(ed_pub), <[u8; m::PK_LEN]>::try_from(pq_pub)) else { return MALFORMED };
    if kid(ed_pub, pq_pub) != p[1] { return UNKNOWN_KID; }
    if (now_s - ts).abs() > skew_s { return STALE; }
    let Ok(vk) = VerifyingKey::from_bytes(&ed_pub_a) else { return MALFORMED };
    let Ok(pk) = m::PublicKey::try_from_bytes(pq_pub_a) else { return PQ_KEY };
    let msg = message(method, path, nonce, ts, body);
    // Both halves are always checked and both must pass; neither result is used to skip the other (no early accept on one signature).
    let ed_ok = <[u8; 64]>::try_from(ed_sig.as_slice()).is_ok_and(|s| vk.verify_strict(&msg, &Signature::from_bytes(&s)).is_ok());
    let pq_ok = <[u8; m::SIG_LEN]>::try_from(pq_sig.as_slice()).is_ok_and(|s| pk.verify(&msg, &s, PQ_CTX));
    if !ed_ok { return BAD_SIG; }
    if !pq_ok { return BAD_PQ_SIG; }
    OK
}

#[cfg(test)]
mod tests {
    use super::*;

    /// The vector is made by the SERVER code (server/rust/ansign_glue.rs, test print_vector_for_the_kernel): a different implementation must verify what the server signed.
    fn vector() -> (Vec<u8>, Vec<u8>, String, String, String) {
        let txt = include_str!("answer_vector.txt");
        let get = |k: &str| txt.lines().find_map(|l| l.strip_prefix(&format!("VECTOR_{k}="))).unwrap().to_string();
        (b64url(&get("ED_PUB")).unwrap(), b64url(&get("PQ_PUB")).unwrap(), get("NONCE"), get("BODY"), get("HEADER"))
    }
    const PATH: &str = "/rpc/dashboard.summary";
    const TS: i64 = 1_700_000_000;

    #[test]
    fn the_server_signed_vector_verifies_in_the_kernel() {
        let (e, q, n, b, h) = vector();
        assert_eq!(verify(&e, &q, "POST", PATH, &n, TS + 5, 120, b.as_bytes(), &h), OK);
    }

    /// The Polar engine (server/rust/polar-payment/journal.rs) seals every entitlement record with Ed25519 AND ML-DSA-65 in this same statement shape: the browser
    /// kernel verifies what that other implementation signed, and a changed record, another path or half a seal is refused.
    #[test]
    fn the_polar_engine_seal_verifies_in_the_kernel() {
        let txt = include_str!("polar_seal_vector.txt");
        let get = |k: &str| txt.lines().find_map(|l| l.strip_prefix(&format!("VECTOR_{k}="))).unwrap().to_string();
        let (e, q, n, b, h) = (b64url(&get("ED_PUB")).unwrap(), b64url(&get("PQ_PUB")).unwrap(), get("NONCE"), get("BODY"), get("HEADER"));
        assert_eq!(verify(&e, &q, "STATEMENT", "/polar/entitlement", &n, TS + 5, 120, b.as_bytes(), &h), OK);
        assert_eq!(verify(&e, &q, "STATEMENT", "/polar/journal-head", &n, TS + 5, 120, b.as_bytes(), &h), BAD_SIG);
        assert_eq!(verify(&e, &q, "STATEMENT", "/polar/entitlement", &n, TS + 5, 120, b"polar-entitlement-recorD", &h), BAD_SIG);
        let p: Vec<&str> = h.split('.').collect();
        let half = format!("v1.{}.{}.{}.", p[1], p[2], p[3]);
        assert_eq!(verify(&e, &q, "STATEMENT", "/polar/entitlement", &n, TS + 5, 120, b.as_bytes(), &half), MALFORMED);
    }

    #[test]
    fn a_changed_byte_another_door_another_call_or_an_old_answer_are_refused() {
        let (e, q, n, b, h) = vector();
        let mut bad = b.clone().into_bytes();
        bad[3] ^= 1;
        assert_eq!(verify(&e, &q, "POST", PATH, &n, TS, 120, &bad, &h), BAD_SIG);
        assert_eq!(verify(&e, &q, "POST", "/rpc/dashboard.activity", &n, TS, 120, b.as_bytes(), &h), BAD_SIG);
        assert_eq!(verify(&e, &q, "POST", PATH, "ffeeddccbbaa99887766554433221100", TS, 120, b.as_bytes(), &h), BAD_SIG);
        assert_eq!(verify(&e, &q, "POST", PATH, &n, TS + 121, 120, b.as_bytes(), &h), STALE);
        assert_eq!(verify(&e, &q, "POST", PATH, &n, TS - 121, 120, b.as_bytes(), &h), STALE);
    }

    #[test]
    fn each_half_is_needed_and_a_missing_header_is_refused() {
        let (e, q, n, b, h) = vector();
        let p: Vec<&str> = h.split('.').collect();
        let zero = |len: usize| { let mut s = String::new(); for _ in 0..len.div_ceil(3) { s.push_str("AAAA"); } s };
        let bad_ed = format!("{}.{}.{}.{}.{}", p[0], p[1], p[2], zero(64), p[4]);
        let bad_pq = format!("{}.{}.{}.{}.{}", p[0], p[1], p[2], p[3], zero(3309));
        assert_eq!(verify(&e, &q, "POST", PATH, &n, TS, 120, b.as_bytes(), &bad_ed), BAD_SIG);
        assert_eq!(verify(&e, &q, "POST", PATH, &n, TS, 120, b.as_bytes(), &bad_pq), BAD_PQ_SIG);
        assert_eq!(verify(&e, &q, "POST", PATH, &n, TS, 120, b.as_bytes(), &format!("{}.{}.{}.{}.", p[0], p[1], p[2], p[3])), MALFORMED, "pq half stripped");
        assert_eq!(verify(&e, &q, "POST", PATH, &n, TS, 120, b.as_bytes(), ""), MISSING);
    }

    #[test]
    fn keys_and_headers_in_the_wrong_shape_are_refused() {
        let (e, q, n, b, h) = vector();
        assert_eq!(verify(&e[..31], &q, "POST", PATH, &n, TS, 120, b.as_bytes(), &h), MALFORMED);
        assert_eq!(verify(&e, &q[..1951], "POST", PATH, &n, TS, 120, b.as_bytes(), &h), MALFORMED);
        let mut other = e.clone();
        other[0] ^= 1;
        assert_eq!(verify(&other, &q, "POST", PATH, &n, TS, 120, b.as_bytes(), &h), UNKNOWN_KID, "keys that are not the ones that signed");
        assert_eq!(verify(&e, &q, "POST", PATH, "NOT-A-NONCE", TS, 120, b.as_bytes(), &h), BAD_NONCE);
        assert_eq!(verify(&e, &q, "POST", PATH, &n, TS, 120, b.as_bytes(), &h.replacen("v1.", "v2.", 1)), MALFORMED);
        assert_eq!(verify(&e, &q, "POST", PATH, &n, TS, 120, b.as_bytes(), "v1.x.1.AA.AA"), MALFORMED);
    }

    #[test]
    fn the_message_is_the_same_six_lines_as_the_server() {
        let m = String::from_utf8(message("post", PATH, "00112233445566778899aabbccddeeff", TS, b"x")).unwrap();
        assert_eq!(m.lines().count(), 6);
        assert!(m.starts_with("anexo-awam-answer-v1\nPOST\n/rpc/dashboard.summary\n00112233445566778899aabbccddeeff\n1700000000\n"));
    }
}
