//! F2b (Rule 52, ek hi kernel): server ke Ed25519 sign kiye hue /founder/v1 jawab ki asliyat browser mein verify karna.
//! Module `ed25519@1` (verify) + `envelope@1` (kachchi body se verify-phir-parse). Sirf pure functions: koi network/DOM nahi.
//! Server ka paigham (server/founder/src/sign.rs): "<ts>.<sha256hex(data_json)>", data_json = `data` ke EXACT bytes jo body mein hain.
//! Isliye hum body ke bytes se `data` ka tukda nikaal kar hash karte hain, JSON dobara nahi banate (key-order/number ka farq mumkin nahi).
use ed25519_dalek::{Signature, VerifyingKey};
use sha2::{Digest, Sha256};

/// Browser mein pinned server public keys (kid, key). Badalna = naya kernel build + VERSION bump (key rotation, CRYPTO-FINAL §2).
/// `s1` = GET https://founderworkspace.anexomail.com/founder/v1/keys (30 Oct 2026), base64url `BvK2K2SrpbZoJAHblaB2c1DwXAzEmv4J-m27rVft7RQ`.
pub const PINNED: &[(&str, [u8; 32])] = &[("s1", [
    0x06, 0xf2, 0xb6, 0x2b, 0x64, 0xab, 0xa5, 0xb6, 0x68, 0x24, 0x01, 0xdb, 0x95, 0xa0, 0x76, 0x73,
    0x50, 0xf0, 0x5c, 0x0c, 0xc4, 0x9a, 0xfe, 0x09, 0xfa, 0x6d, 0xbb, 0xad, 0x57, 0xed, 0xed, 0x14,
])];

/// Natija code (JS bhi yahi dekhta hai).
pub const OK: u32 = 0;
pub const MALFORMED: u32 = 1; // body JSON object nahi / kharab
pub const MISSING: u32 = 2; // data/ts/sig_ed/kid/alg nahi
pub const UNKNOWN_KID: u32 = 3;
pub const STALE: u32 = 4; // ts window se bahar (device ghadi ya replay)
pub const BAD_SIG: u32 = 5; // 1 bit bhi badla => yahi
pub const DUP_KEY: u32 = 6; // upar ki level par ek hi naam do baar (ambiguity attack)
/// F4-21 (Rule 52 HYBRID): the pinned ML-DSA-65 key of the founder server is not usable (its bytes do not match the pinned SHA-256).
pub const PQ_KEY: u32 = 7;
/// F4-22: the ML-DSA-65 signature does not match (the Ed25519 one may be fine: BOTH must verify, a strip or a forgery of either half refuses).
pub const BAD_PQ_SIG: u32 = 8;

/// F4-21: SHA-256 of the founder server ML-DSA-65 (FIPS 204) public key, 1952 bytes, the same key that signs the key log heads (keylog_pq.rs, E204 kid 7074cbe1f7d4dcef).
/// The key bytes are built into the kernel (PINNED_PQ below) and checked against this hash; the same bytes are published at GET /founder/v1/keys.
pub const PINNED_PQ_SHA256: [u8; 32] = [
    0x70, 0x74, 0xcb, 0xe1, 0xf7, 0xd4, 0xdc, 0xef, 0x39, 0x9c, 0xe7, 0x08, 0x3f, 0xa1, 0x3a, 0x76,
    0xc5, 0xc6, 0x0d, 0xf8, 0x86, 0x1e, 0x06, 0xd2, 0xd5, 0x66, 0x81, 0x63, 0x4a, 0xf7, 0x6b, 0xbc,
];
/// F4-23: FIPS 204 context of the answer signature (domain separation): a key log head signature or a device proof can never pass as an answer, and the reverse.
pub const PQ_CTX: &[u8] = b"anexo-founder-envelope-v1";
/// F4-24: the composite algorithm name. Only this one is accepted; the old single "ed25519" answer is REFUSED (no downgrade).
pub const ALG: &[u8] = b"ed25519+ml-dsa-65";

/// F4-21: the founder server ML-DSA-65 public key itself (1952 bytes), BUILT INTO the kernel (no network, no first-use trust); a test proves its SHA-256 equals the pin above.
pub const PINNED_PQ: &[u8] = include_bytes!("founder_pq_key.bin");
/// F4-21: a key is accepted only with length 1952, SHA-256 equal to `pin` and a valid FIPS 204 encoding.
pub fn pq_key_ok(pk: &[u8], pin: &[u8; 32]) -> bool {
    use fips204::ml_dsa_65 as m; use fips204::traits::SerDes;
    let Ok(arr) = <[u8; m::PK_LEN]>::try_from(pk) else { return false };
    Sha256::digest(pk).as_slice() == pin && m::PublicKey::try_from_bytes(arr).is_ok()
}
/// The key id of a key: first 8 bytes of its SHA-256 (16 hex), the same rule as the server and E204.
fn pq_kid(pk: &[u8]) -> String { hex(&Sha256::digest(pk)[..8]) }
fn pq_verify(pk: &[u8], msg: &[u8], sig: &[u8]) -> bool {
    use fips204::ml_dsa_65 as m; use fips204::traits::{SerDes, Verifier};
    let (Ok(pk), Ok(sig)): (Result<[u8; m::PK_LEN], _>, Result<[u8; m::SIG_LEN], _>) = (pk.try_into(), sig.try_into()) else { return false };
    m::PublicKey::try_from_bytes(pk).is_ok_and(|k| k.verify(msg, &sig, PQ_CTX))
}

/// Seedhi verify: public key, message, signature. Strict (non-canonical / small-order rad).
pub fn verify(pk: &[u8], msg: &[u8], sig: &[u8]) -> bool {
    let (Ok(pk), Ok(sig)) = (<[u8; 32]>::try_from(pk), <[u8; 64]>::try_from(sig)) else { return false };
    let Ok(vk) = VerifyingKey::from_bytes(&pk) else { return false };
    vk.verify_strict(msg, &Signature::from_bytes(&sig)).is_ok()
}

fn ws(b: &[u8], mut i: usize) -> usize { while i < b.len() && matches!(b[i], b' ' | b'\t' | b'\n' | b'\r') { i += 1; } i }

/// `i` par string shuru ('"'); wapas: (andar ke bytes ka [start,end), agla index). Escapes ke saath.
fn string_at(b: &[u8], i: usize) -> Option<(usize, usize, usize)> {
    if b.get(i) != Some(&b'"') { return None; }
    let mut j = i + 1;
    while j < b.len() {
        match b[j] { b'\\' => j += 2, b'"' => return Some((i + 1, j, j + 1)), _ => j += 1 }
    }
    None
}

/// `i` par jo bhi JSON value hai uska agla index (string-aware bracket matching).
fn skip_value(b: &[u8], i: usize) -> Option<usize> {
    match *b.get(i)? {
        b'"' => string_at(b, i).map(|t| t.2),
        b'{' | b'[' => {
            let mut depth = 0usize;
            let mut j = i;
            while j < b.len() {
                match b[j] {
                    b'"' => j = string_at(b, j)?.2 - 1,
                    b'{' | b'[' => depth += 1,
                    b'}' | b']' => { depth -= 1; if depth == 0 { return Some(j + 1); } }
                    _ => {}
                }
                j += 1;
            }
            None
        }
        _ => { let mut j = i; while j < b.len() && !matches!(b[j], b',' | b'}' | b']' | b' ' | b'\n' | b'\r' | b'\t') { j += 1; } if j == i { None } else { Some(j) } }
    }
}

/// Upar ki level ke (key, value[start,end)) jode. Kharab/duplicate => Err(code).
fn top_fields(b: &[u8]) -> Result<Vec<(&[u8], usize, usize)>, u32> {
    let mut i = ws(b, 0);
    if b.get(i) != Some(&b'{') { return Err(MALFORMED); }
    i = ws(b, i + 1);
    let mut out: Vec<(&[u8], usize, usize)> = vec![];
    if b.get(i) == Some(&b'}') { return Ok(out); }
    loop {
        let (ks, ke, next) = string_at(b, i).ok_or(MALFORMED)?;
        let key = &b[ks..ke];
        if key.contains(&b'\\') { return Err(MALFORMED); } // hamare keys saade hain; escaped naam ambiguity hai
        i = ws(b, next);
        if b.get(i) != Some(&b':') { return Err(MALFORMED); }
        i = ws(b, i + 1);
        let end = skip_value(b, i).ok_or(MALFORMED)?;
        if out.iter().any(|(k, _, _)| *k == key) { return Err(DUP_KEY); }
        out.push((key, i, end));
        i = ws(b, end);
        match b.get(i) { Some(b',') => i = ws(b, i + 1), Some(b'}') => return if ws(b, i + 1) == b.len() { Ok(out) } else { Err(MALFORMED) }, _ => return Err(MALFORMED) }
    }
}

fn b64url(s: &[u8]) -> Option<Vec<u8>> {
    let val = |c: u8| match c { b'A'..=b'Z' => Some(c - b'A'), b'a'..=b'z' => Some(c - b'a' + 26), b'0'..=b'9' => Some(c - b'0' + 52), b'-' => Some(62), b'_' => Some(63), _ => None };
    let mut out = Vec::with_capacity(s.len() * 3 / 4);
    let (mut acc, mut bits) = (0u32, 0u32);
    for &c in s { acc = (acc << 6) | val(c)? as u32; bits += 6; if bits >= 8 { bits -= 8; out.push((acc >> bits) as u8); acc &= (1 << bits) - 1; } }
    if bits >= 6 { return None; } // be-maani lamba
    Some(out)
}

fn unquote<'a>(b: &'a [u8], s: usize, e: usize) -> Option<&'a [u8]> { if e >= s + 2 && b[s] == b'"' && b[e - 1] == b'"' { Some(&b[s + 1..e - 1]) } else { None } }

/// Kachchi body (bytes) verify. Ok => (data_start, data_end) body ke andar; JS sirf isi tukde ko parse karta hai.
pub fn envelope_verify(body: &[u8], now_s: i64, skew_s: i64) -> Result<(usize, usize), u32> {
    let pq = if pq_key_ok(PINNED_PQ, &PINNED_PQ_SHA256) { Some(PINNED_PQ) } else { None };   // a broken build key = every answer refused (fail closed)
    envelope_verify_with(body, now_s, skew_s, PINNED, pq)
}

/// F4-22 (Rule 52 HYBRID, AND-composition as in the IETF LAMPS composite ML-DSA draft): Ed25519 AND ML-DSA-65 over the SAME message "<ts>.<sha256hex(data)>";
/// both must verify, a missing, stripped or altered half refuses, and no answer is ever accepted on one signature alone. `pq = None` (key not loaded) refuses every answer (fail closed).
pub fn envelope_verify_with(body: &[u8], now_s: i64, skew_s: i64, keys: &[(&str, [u8; 32])], pq: Option<&[u8]>) -> Result<(usize, usize), u32> {
    let f = top_fields(body)?;
    let get = |name: &str| f.iter().find(|(k, _, _)| *k == name.as_bytes()).map(|(_, s, e)| (*s, *e));
    let (ds, de) = get("data").ok_or(MISSING)?;
    let (ts_s, ts_e) = get("ts").ok_or(MISSING)?;
    let (sg_s, sg_e) = get("sig_ed").ok_or(MISSING)?;
    let (kd_s, kd_e) = get("kid").ok_or(MISSING)?;
    let (al_s, al_e) = get("alg").ok_or(MISSING)?;
    if unquote(body, al_s, al_e) != Some(ALG) { return Err(MISSING); }
    let (sq_s, sq_e) = get("sig_pq").ok_or(MISSING)?;
    let (kq_s, kq_e) = get("kid_pq").ok_or(MISSING)?;
    let kid = unquote(body, kd_s, kd_e).ok_or(MALFORMED)?;
    let pk = keys.iter().find(|(k, _)| k.as_bytes() == kid).map(|(_, p)| p).ok_or(UNKNOWN_KID)?;
    let ts_txt = std::str::from_utf8(&body[ts_s..ts_e]).map_err(|_| MALFORMED)?;
    let ts: i64 = ts_txt.parse().map_err(|_| MALFORMED)?;
    let sig = b64url(unquote(body, sg_s, sg_e).ok_or(MALFORMED)?).ok_or(MALFORMED)?;
    let msg = format!("{}.{}", ts_txt, hex(&Sha256::digest(&body[ds..de])));
    if !verify(pk, msg.as_bytes(), &sig) { return Err(BAD_SIG); }
    let pq = pq.ok_or(PQ_KEY)?;
    if unquote(body, kq_s, kq_e).map(|k| k == pq_kid(pq).as_bytes()) != Some(true) { return Err(UNKNOWN_KID); }
    let sig_pq = b64url(unquote(body, sq_s, sq_e).ok_or(MALFORMED)?).ok_or(MALFORMED)?;
    if !pq_verify(pq, msg.as_bytes(), &sig_pq) { return Err(BAD_PQ_SIG); }
    if (now_s - ts).abs() > skew_s { return Err(STALE); } // asli sign ke BAAD ghadi dekho, taake "ghadi galat" aur "jaali" alag dikhein
    Ok((ds, de))
}

fn hex(b: &[u8]) -> String { b.iter().map(|x| format!("{x:02x}")).collect() }

#[cfg(test)]
pub(crate) mod tests {
    use super::*;
    use base64::{Engine, engine::general_purpose::URL_SAFE_NO_PAD as B64};
    use ring::signature::{Ed25519KeyPair, KeyPair};

    fn h(s: &str) -> Vec<u8> { (0..s.len()).step_by(2).map(|i| u8::from_str_radix(&s[i..i + 2], 16).unwrap()).collect() }

    // RFC 8032 section 7.1
    #[test]
    fn rfc8032_vectors() {
        let pk = h("d75a980182b10ab7d54bfed3c964073a0ee172f3daa62325af021a68f707511a");
        let sig = h("e5564300c360ac729086e2cc806e828a84877f1eb8e5d974d873e065224901555fb8821590a33bacc61e39701cf9b46bd25bf5f0595bbe24655141438e7a100b");
        assert!(verify(&pk, b"", &sig));
        let pk2 = h("3d4017c3e843895a92b70aa74d1b7ebc9c982ccf2ec4968cc0cd55f12af4660c");
        let sig2 = h("92a009a9f0d4cab8720e820b5f642540a2b27b5416503f8fb3762223ebdb69da085ac1e43e15996e458f3613d0f11d8c387b2eaeb4302aeeb00d291612bb0c00");
        assert!(verify(&pk2, &[0x72], &sig2));
        assert!(!verify(&pk2, &[0x73], &sig2)); // 1 byte badla
        assert!(!verify(&pk2[..31], &[0x72], &sig2)); // chhoti key
    }

    pub(crate) fn pair(seed: u8) -> Ed25519KeyPair { Ed25519KeyPair::from_seed_unchecked(&[seed; 32]).unwrap() }
    /// The test ML-DSA-65 key (deterministic from a seed), the stand-in for the founder server key.
    pub(crate) fn pq_pair() -> (Vec<u8>, fips204::ml_dsa_65::PrivateKey) {
        use fips204::traits::{KeyGen, SerDes};
        let (pk, sk) = fips204::ml_dsa_65::KG::keygen_from_seed(&[5u8; 32]);
        (pk.into_bytes().to_vec(), sk)
    }
    fn pq_sign(sk: &fips204::ml_dsa_65::PrivateKey, msg: &[u8], ctx: &[u8]) -> Vec<u8> { use fips204::traits::Signer; sk.try_sign_with_seed(&[3u8; 32], msg, ctx).unwrap().to_vec() }
    /// Server jaisa HYBRID jawab banao (Ed25519 by ring + ML-DSA-65 by fips204, the same message, the envelope context), sirf test ke liye.
    pub(crate) fn envelope_with(kp: &Ed25519KeyPair, kid: &str, ts: i64, data: &str) -> String { envelope_full(kp, kid, ts, data, PQ_CTX, std::str::from_utf8(ALG).unwrap()) }
    fn envelope_full(kp: &Ed25519KeyPair, kid: &str, ts: i64, data: &str, ctx: &[u8], alg: &str) -> String {
        let msg = format!("{}.{}", ts, hex(&Sha256::digest(data.as_bytes())));
        let sig = B64.encode(kp.sign(msg.as_bytes()).as_ref());
        let (pk, sk) = pq_pair();
        let sq = B64.encode(pq_sign(&sk, msg.as_bytes(), ctx));
        format!("{{\"alg\":\"{alg}\",\"data\":{data},\"kid\":\"{kid}\",\"kid_pq\":\"{}\",\"sig\":\"x\",\"sig_ed\":\"{sig}\",\"sig_pq\":\"{sq}\",\"ts\":{ts}}}", pq_kid(&pk))
    }
    /// The hybrid verify with test keys (the test ML-DSA key stands in for the pinned server key).
    pub(crate) fn run_pq(body: &str, kp: &Ed25519KeyPair, now: i64) -> Result<(usize, usize), u32> {
        let pk = pq_pair().0;
        envelope_verify_with(body.as_bytes(), now, 120, &[("s1", kp.public_key().as_ref().try_into().unwrap())], Some(&pk))
    }
    fn run(body: &str, kp: &Ed25519KeyPair, now: i64) -> Result<(usize, usize), u32> { run_pq(body, kp, now) }

    #[test]
    fn ring_signed_envelope_verifies_and_returns_exact_data_span() {
        let kp = pair(7);
        let data = r#"{"money":{"mrr_gbp":14500.5,"note":"a \"quoted\" } , {"},"z":[1,2,{"k":"v"}]}"#;
        let body = envelope_with(&kp, "s1", 1_000_000, data);
        let (s, e) = run(&body, &kp, 1_000_010).unwrap();
        assert_eq!(&body[s..e], data); // bilkul wahi bytes
    }
    #[test]
    fn tamper_one_bit_anywhere_in_data_fails() {
        let kp = pair(7);
        let body = envelope_with(&kp, "s1", 5, r#"{"a":1}"#);
        let bad = body.replace(r#"{"a":1}"#, r#"{"a":2}"#);
        assert_eq!(run(&bad, &kp, 5), Err(BAD_SIG));
    }
    #[test]
    fn wrong_key_unknown_kid_stale_missing_dup_malformed() {
        let (kp, other) = (pair(7), pair(9));
        let body = envelope_with(&kp, "s1", 100, r#"{"a":1}"#);
        assert_eq!(run(&body, &other, 100), Err(BAD_SIG)); // doosri key
        assert_eq!(run(&body.replace("\"s1\"", "\"s2\""), &kp, 100), Err(UNKNOWN_KID));
        assert_eq!(run(&body, &kp, 100 + 500), Err(STALE)); // purana jawab (replay)
        assert_eq!(run(&body, &kp, 100 - 500), Err(STALE)); // ghadi aage
        assert_eq!(run(&body.replace("\"sig_ed\"", "\"sigx\""), &kp, 100), Err(MISSING));
        assert_eq!(run(&body.replace("\"alg\":\"ed25519+ml-dsa-65\"", "\"alg\":\"none\""), &kp, 100), Err(MISSING));
        let dup = body.replacen("{\"alg\"", "{\"data\":{\"a\":9},\"alg\"", 1);
        assert_eq!(run(&dup, &kp, 100), Err(DUP_KEY)); // do `data` — ambiguity attack
        assert_eq!(run("not json", &kp, 100), Err(MALFORMED));
        assert_eq!(run(&format!("{body} x"), &kp, 100), Err(MALFORMED)); // body ke baad kachra
        assert_eq!(run(&body[..body.len() - 5], &kp, 100), Err(MALFORMED)); // truncated
    }
    #[test]
    fn base64url_decoder() {
        assert_eq!(b64url(b"AAEC").unwrap(), vec![0, 1, 2]);
        assert_eq!(b64url(b"-_8").unwrap(), vec![0xfb, 0xff]);
        assert!(b64url(b"A").is_none());
        assert!(b64url(b"AA+/").is_none()); // standard alphabet nahi
    }
    #[test]
    fn pinned_key_is_the_server_key_and_a_valid_point() {
        assert_eq!(B64.encode(PINNED[0].1), "BvK2K2SrpbZoJAHblaB2c1DwXAzEmv4J-m27rVft7RQ");
        assert!(VerifyingKey::from_bytes(&PINNED[0].1).is_ok());
    }

    // ---------------------------------------------------- F4-21..F4-26 (Rule 52 HYBRID answer: Ed25519 AND ML-DSA-65)
    #[test]
    fn f4_22_both_signatures_verify_and_the_exact_data_span_comes_back() {
        let kp = pair(7); let data = r#"{"why":"ok","n":[1,2]}"#;
        let body = envelope_with(&kp, "s1", 1_000, data);
        let (s, e) = run_pq(&body, &kp, 1_000).unwrap(); assert_eq!(&body[s..e], data);
    }
    #[test]
    fn f4_22_a_stripped_or_altered_post_quantum_half_refuses() {
        let kp = pair(7); let body = envelope_with(&kp, "s1", 10, r#"{"a":1}"#);
        assert_eq!(run_pq(&body.replace("\"sig_pq\"", "\"sig_px\""), &kp, 10), Err(MISSING), "post-quantum signature stripped");
        assert_eq!(run_pq(&body.replace("\"kid_pq\"", "\"kid_px\""), &kp, 10), Err(MISSING), "post-quantum key id stripped");
        let i = body.find("\"sig_pq\":\"").unwrap() + 20; let mut b = body.into_bytes(); b[i] = if b[i] == b'A' { b'B' } else { b'A' };
        assert_eq!(run_pq(std::str::from_utf8(&b).unwrap(), &kp, 10), Err(BAD_PQ_SIG), "one character of the ML-DSA signature changed");
    }
    #[test]
    fn f4_22_a_wrong_or_missing_post_quantum_key_refuses_fail_closed() {
        let kp = pair(7); let body = envelope_with(&kp, "s1", 10, r#"{"a":1}"#);
        assert_eq!(envelope_verify_with(body.as_bytes(), 10, 120, &[("s1", kp.public_key().as_ref().try_into().unwrap())], None), Err(PQ_KEY), "key not loaded = nothing shown");
        use fips204::traits::{KeyGen, SerDes}; let (other, _) = fips204::ml_dsa_65::KG::keygen_from_seed(&[6u8; 32]);
        assert_eq!(envelope_verify_with(body.as_bytes(), 10, 120, &[("s1", kp.public_key().as_ref().try_into().unwrap())], Some(&other.into_bytes())), Err(UNKNOWN_KID), "another ML-DSA key");
    }
    #[test]
    fn f4_23_a_signature_made_for_another_purpose_never_passes_as_an_answer() {
        let kp = pair(7);
        let keylog_ctx = envelope_full(&kp, "s1", 10, r#"{"a":1}"#, b"anexo-founder-keylog-v1", std::str::from_utf8(ALG).unwrap());
        assert_eq!(run_pq(&keylog_ctx, &kp, 10), Err(BAD_PQ_SIG), "key log context");
        let device_ctx = envelope_full(&kp, "s1", 10, r#"{"a":1}"#, crate::mldsa::CTX, std::str::from_utf8(ALG).unwrap());
        assert_eq!(run_pq(&device_ctx, &kp, 10), Err(BAD_PQ_SIG), "device proof context");
    }
    #[test]
    fn f4_24_the_old_single_ed25519_answer_is_refused_no_downgrade() {
        let kp = pair(7);
        let old = envelope_full(&kp, "s1", 10, r#"{"a":1}"#, PQ_CTX, "ed25519");
        assert_eq!(run_pq(&old, &kp, 10), Err(MISSING));
        assert_eq!(ALG, b"ed25519+ml-dsa-65");
    }
    #[test]
    fn f4_21_the_built_in_key_is_the_pinned_server_key_and_another_key_is_refused() {
        assert!(pq_key_ok(PINNED_PQ, &PINNED_PQ_SHA256), "built-in bytes = pinned hash = a valid ML-DSA-65 key");
        assert_eq!(pq_kid(PINNED_PQ), "7074cbe1f7d4dcef", "the server key that signs the key log heads (E204 kid)");
        let (pk, _) = pq_pair(); assert!(!pq_key_ok(&pk, &PINNED_PQ_SHA256), "another key");
        assert!(!pq_key_ok(&PINNED_PQ[..100], &PINNED_PQ_SHA256), "short bytes");
    }
    #[test]
    fn f4_23_24_the_constants_equal_the_founder_server_ones() {
        let srv = include_str!("../../../server/founder/src/main.rs");
        assert!(srv.contains(r#"pub const ENVELOPE_PQ_CTX: &[u8] = b"anexo-founder-envelope-v1";"#) && PQ_CTX == b"anexo-founder-envelope-v1");
        assert!(srv.contains(r#"pub const ENVELOPE_ALG: &str = "ed25519+ml-dsa-65";"#) && ALG == b"ed25519+ml-dsa-65");
    }
    #[test]
    fn f4_25_a_founder_server_answer_verifies_in_the_kernel() {
        // golden vector made by the FOUNDER SERVER code (server/founder/src/main.rs envelope + keylog_pq.rs sign_ctx), seed 0b x32, see server test f4_25_golden_envelope_for_the_kernel
        let v: serde_json::Value = serde_json::from_str(include_str!("../tests/f4_envelope_golden.json")).unwrap();
        let pk = (0..v["pq_pub"].as_str().unwrap().len()).step_by(2).map(|i| u8::from_str_radix(&v["pq_pub"].as_str().unwrap()[i..i + 2], 16).unwrap()).collect::<Vec<u8>>();
        let ed: [u8; 32] = h(v["ed_pub"].as_str().unwrap()).try_into().unwrap();
        let body = v["body"].as_str().unwrap(); let ts = v["ts"].as_i64().unwrap();
        let (s, e) = envelope_verify_with(body.as_bytes(), ts, 120, &[("s1", ed)], Some(&pk)).unwrap();
        assert_eq!(&body[s..e], v["data"].as_str().unwrap());
        assert_eq!(envelope_verify_with(body.replace("golden", "goldex").as_bytes(), ts, 120, &[("s1", ed)], Some(&pk)), Err(BAD_SIG));
    }
}
