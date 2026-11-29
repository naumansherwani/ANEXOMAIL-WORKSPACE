// CUSTOMER RELAY assertion.rs (Z4c-4 step 2, 29 Nov 2026 PKT): the WebAuthn assertion check for ONE step-up. Pure: no network, no clock. Fail closed.
// What it proves: the assertion was made for THIS relying party and origin, signed over the exact challenge the Control Plane door issued (byte for byte), user present AND verified, the counter did not go backwards, and the signature matches the stored public key of the person.
// RULE 52 COMBO: S=yes (signature verified before anything is decided) M=N/A L=yes (only closed words are returned).
use crate::{pc, relay_core as rc};
use ring::signature::{self, UnparsedPublicKey};
use serde_json::Value;
use sha2::{Digest, Sha256};

pub struct Stored { pub jwk: Value, pub sign_count: u32 }

fn sha(b: &[u8]) -> [u8; 32] { let mut o = [0u8; 32]; o.copy_from_slice(&Sha256::digest(b)); o }
fn st(v: &Value, k: &str) -> String { v.get(k).and_then(|x| x.as_str()).unwrap_or("").to_string() }

pub fn verify_signature(jwk: &Value, signed: &[u8], sig: &[u8]) -> Result<(), &'static str> {
    match st(jwk, "kty").as_str() {
        "EC" => {
            let x = pc::b64url_decode(&st(jwk, "x")).map_err(|_| "assertion_key")?;
            let y = pc::b64url_decode(&st(jwk, "y")).map_err(|_| "assertion_key")?;
            if x.len() != 32 || y.len() != 32 { return Err("assertion_key"); }
            UnparsedPublicKey::new(&signature::ECDSA_P256_SHA256_ASN1, &pc::ec_point(&x, &y)).verify(signed, sig).map_err(|_| "assertion_signature")
        }
        "RSA" => {
            let n = pc::b64url_decode(&st(jwk, "n")).map_err(|_| "assertion_key")?;
            let e = pc::b64url_decode(&st(jwk, "e")).map_err(|_| "assertion_key")?;
            UnparsedPublicKey::new(&signature::RSA_PKCS1_2048_8192_SHA256, &pc::rsa_public_der(&n, &e)).verify(signed, sig).map_err(|_| "assertion_signature")
        }
        _ => Err("assertion_key"),
    }
}

/// Ok(new sign count) only when EVERY check passes. The caller writes the new count only after the Control Plane answered ok.
pub fn verify_assertion(assertion: &Value, issued_hex: &str, rp: &pc::Rp, stored: &Stored) -> Result<u32, &'static str> {
    let r = assertion.get("response").ok_or("assertion_shape")?;
    let client_raw = pc::b64url_decode(&st(r, "clientDataJSON")).map_err(|_| "clientData_invalid")?;
    let cd: Value = serde_json::from_slice(&client_raw).map_err(|_| "clientData_invalid")?;
    if st(&cd, "type") != "webauthn.get" { return Err("clientData_type"); }
    if st(&cd, "origin") != rp.origin { return Err("clientData_origin"); }
    if !rc::challenge_matches(issued_hex, &st(&cd, "challenge")) { return Err("clientData_challenge"); }
    let auth = pc::b64url_decode(&st(r, "authenticatorData")).map_err(|_| "authData_short")?;
    let ad = pc::parse_auth_data(&auth, &sha(rp.rp_id.as_bytes()), false)?;
    pc::check_sign_count(ad.sign_count, stored.sign_count)?;
    let sig = pc::b64url_decode(&st(r, "signature")).map_err(|_| "assertion_signature")?;
    verify_signature(&stored.jwk, &pc::signed_data(&auth, &sha(&client_raw)), &sig)?;
    Ok(ad.sign_count)
}

#[cfg(test)]
mod t {
    use super::*;
    use ring::rand::SystemRandom;
    use ring::signature::{EcdsaKeyPair, KeyPair, ECDSA_P256_SHA256_ASN1_SIGNING};
    use serde_json::json;
    const CH: &str = "00112233445566778899aabbccddeeff00112233445566778899aabbccddeeff";
    fn b64(b: &[u8]) -> String { pc::b64url_encode(b) }
    fn rp() -> pc::Rp { pc::Rp { rp_id: "anexomail.com".into(), origin: "https://anexomail.com".into() } }
    struct F { kp: EcdsaKeyPair, rng: SystemRandom, stored: Stored }
    fn fix() -> F {
        let rng = SystemRandom::new(); let p8 = EcdsaKeyPair::generate_pkcs8(&ECDSA_P256_SHA256_ASN1_SIGNING, &rng).unwrap();
        let kp = EcdsaKeyPair::from_pkcs8(&ECDSA_P256_SHA256_ASN1_SIGNING, p8.as_ref(), &rng).unwrap(); let pb = kp.public_key().as_ref().to_vec();
        let jwk = json!({"kty":"EC","crv":"P-256","x":b(&pb[1..33]),"y":b(&pb[33..65])}); F { kp, rng, stored: Stored { jwk, sign_count: 5 } }
    }
    fn b(x: &[u8]) -> String { b64(x) }
    fn make(f: &F, challenge_hex: &str, typ: &str, origin: &str, flags: u8, count: u32) -> Value {
        let chall: Vec<u8> = (0..64).step_by(2).map(|i| u8::from_str_radix(&challenge_hex[i..i + 2], 16).unwrap()).collect();
        let cd = json!({"type": typ, "challenge": b64(&chall), "origin": origin}).to_string();
        let mut auth = sha("anexomail.com".as_bytes()).to_vec(); auth.push(flags); auth.extend_from_slice(&count.to_be_bytes());
        let signed = pc::signed_data(&auth, &sha(cd.as_bytes())); let sig = f.kp.sign(&f.rng, &signed).unwrap();
        json!({"id":"AAAAAAAAAAAAAAAAAAAAAA","type":"public-key","response":{"clientDataJSON":b64(cd.as_bytes()),"authenticatorData":b64(&auth),"signature":b64(sig.as_ref())}})
    }
    #[test] fn a_good_assertion_passes_and_returns_the_new_count() { let f = fix(); assert_eq!(verify_assertion(&make(&f, CH, "webauthn.get", "https://anexomail.com", 0x05, 6), CH, &rp(), &f.stored), Ok(6)); }
    #[test] fn another_challenge_is_refused() { let f = fix(); let other = "ff".repeat(32); assert_eq!(verify_assertion(&make(&f, &other, "webauthn.get", "https://anexomail.com", 0x05, 6), CH, &rp(), &f.stored), Err("clientData_challenge")); }
    #[test] fn wrong_type_origin_flags_and_replayed_counter_are_refused() {
        let f = fix();
        assert_eq!(verify_assertion(&make(&f, CH, "webauthn.create", "https://anexomail.com", 0x05, 6), CH, &rp(), &f.stored), Err("clientData_type"));
        assert_eq!(verify_assertion(&make(&f, CH, "webauthn.get", "https://evil.example", 0x05, 6), CH, &rp(), &f.stored), Err("clientData_origin"));
        assert_eq!(verify_assertion(&make(&f, CH, "webauthn.get", "https://anexomail.com", 0x01, 6), CH, &rp(), &f.stored), Err("user_not_verified"));
        assert_eq!(verify_assertion(&make(&f, CH, "webauthn.get", "https://anexomail.com", 0x05, 5), CH, &rp(), &f.stored), Err("sign_count_cloned"));
    }
    #[test] fn another_persons_key_and_a_tampered_signature_are_refused() {
        let f = fix(); let g = fix(); let a = make(&f, CH, "webauthn.get", "https://anexomail.com", 0x05, 6);
        assert_eq!(verify_assertion(&a, CH, &rp(), &g.stored), Err("assertion_signature"));
        let mut t = a.clone(); let s = t["response"]["signature"].as_str().unwrap().to_string(); let mut raw = pc::b64url_decode(&s).unwrap(); let n = raw.len() - 1; raw[n] ^= 1; t["response"]["signature"] = json!(b64(&raw));
        assert_eq!(verify_assertion(&t, CH, &rp(), &f.stored), Err("assertion_signature"));
        assert_eq!(verify_assertion(&json!({}), CH, &rp(), &f.stored), Err("assertion_shape"));
    }
}
