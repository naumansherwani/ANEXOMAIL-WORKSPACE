// ANEXOMAIL ADMIN DESK passkey.rs (B12 sealed vault, 30 Nov 2026): WebAuthn Level 3 verification for the Desk's OWN passkeys (ES256 / P-256 only). Rust, ring (already inside rustls), no new crate. Desk only.
// Standards read first (D6-B12-STEP-G3V-V1-RESEARCH-LIST-30NOV.md): W3C WebAuthn L3 section 7.1 (registration) and 7.2 (assertion): clientDataJSON type + challenge + origin, rpIdHash, flags UP + UV (+ AT at registration),
// signature over authenticatorData || SHA-256(clientDataJSON), signCount rule (the counter rule itself is enforced in the database, AD50 passkey_assert).
// RULE 52 COMBO: S = every vault door sits under /desk/v1/vault/ (hmac-sha512 RFC 9421 signature required by the guard); M = no mail path; L = the database writes counts and ids only, never a challenge, signature or key.
// HONEST LIMIT: attestation is NOT checked (the owner is already signed in with a password session + DBSC when he registers); the registered key is the one the browser reports through getPublicKey().
use base64::{engine::general_purpose::URL_SAFE_NO_PAD as B64U, Engine};
use ring::signature::{UnparsedPublicKey, ECDSA_P256_SHA256_ASN1};
use sha2::{Digest, Sha256};

/// MIG-1: RP ID and origin come from the ONE host place (hostcfg); the test fixture below was made by a real Chromium for the old name and keeps it.
pub fn rp_id() -> &'static str { crate::hostcfg::rp_id() }
pub fn origin() -> String { crate::hostcfg::origin() }
#[cfg(test)] pub const RP_ID: &str = "admindesk.anexomail.com";
#[cfg(test)] pub const ORIGIN: &str = "https://admindesk.anexomail.com";
const SPKI_P256_PREFIX: [u8; 26] = [0x30, 0x59, 0x30, 0x13, 0x06, 0x07, 0x2a, 0x86, 0x48, 0xce, 0x3d, 0x02, 0x01, 0x06, 0x08, 0x2a, 0x86, 0x48, 0xce, 0x3d, 0x03, 0x01, 0x07, 0x03, 0x42, 0x00];
const UP: u8 = 0x01; const UV: u8 = 0x04; const AT: u8 = 0x40;

pub fn hex_dec(s: &str) -> Option<Vec<u8>> {
    if s.len() % 2 != 0 || !s.bytes().all(|b| b.is_ascii_hexdigit() && !b.is_ascii_uppercase()) { return None; }
    (0..s.len()).step_by(2).map(|i| u8::from_str_radix(&s[i..i + 2], 16).ok()).collect()
}
pub fn hex_enc(b: &[u8]) -> String { b.iter().map(|x| format!("{x:02x}")).collect() }
pub fn b64u(s: &str) -> Option<Vec<u8>> { let b = B64U.decode(s).ok()?; if B64U.encode(&b) == s { Some(b) } else { None } }

/// The 65-byte uncompressed P-256 point out of a SubjectPublicKeyInfo (what getPublicKey() returns for ES256). Anything else is refused.
pub fn point_from_spki(spki: &[u8]) -> Option<[u8; 65]> {
    if spki.len() != 91 || spki[..26] != SPKI_P256_PREFIX || spki[26] != 4 { return None; }
    let mut p = [0u8; 65]; p.copy_from_slice(&spki[26..]); Some(p)
}

fn client_data(cd: &[u8], typ: &str, challenge_hex: &str, origin: &str) -> Result<(), &'static str> {
    if cd.is_empty() || cd.len() > 2048 { return Err("pk_bad_client_data"); }
    let v: serde_json::Value = serde_json::from_slice(cd).map_err(|_| "pk_bad_client_data")?;
    let want = B64U.encode(hex_dec(challenge_hex).filter(|c| c.len() == 32).ok_or("pk_bad_challenge")?);
    if v["type"] != typ { return Err("pk_bad_type"); }
    if v["challenge"].as_str() != Some(want.as_str()) { return Err("pk_bad_challenge"); }
    if v["origin"].as_str() != Some(origin) { return Err("pk_bad_origin"); }
    if v["crossOrigin"].as_bool() == Some(true) { return Err("pk_cross_origin"); }
    // MIG-3 (WebAuthn L3 5.8.1 topOrigin): topOrigin is present only when the ceremony ran inside a frame of another site; the Hub never runs inside a frame, so it is refused.
    if v.get("topOrigin").is_some() { return Err("pk_top_origin"); }
    Ok(())
}
fn auth_data(ad: &[u8], rp_id: &str, attested: bool) -> Result<u32, &'static str> {
    if ad.len() < 37 { return Err("pk_bad_auth_data"); }
    if ad[..32] != Sha256::digest(rp_id.as_bytes())[..] { return Err("pk_bad_rp"); }
    let f = ad[32];
    if f & UP == 0 { return Err("pk_no_presence"); }
    if f & UV == 0 { return Err("pk_no_verification"); }
    if attested && f & AT == 0 { return Err("pk_no_credential_data"); }
    Ok(u32::from_be_bytes([ad[33], ad[34], ad[35], ad[36]]))
}

/// WebAuthn 7.2: returns the new signCount when the assertion is good.
pub fn verify_assertion(point: &[u8], rp_id: &str, origin: &str, challenge_hex: &str, cd: &[u8], ad: &[u8], sig: &[u8]) -> Result<u32, &'static str> {
    if point.len() != 65 || point[0] != 4 { return Err("pk_bad_key"); }
    client_data(cd, "webauthn.get", challenge_hex, origin)?;
    let count = auth_data(ad, rp_id, false)?;
    let mut msg = ad.to_vec(); msg.extend_from_slice(&Sha256::digest(cd));
    UnparsedPublicKey::new(&ECDSA_P256_SHA256_ASN1, point).verify(&msg, sig).map_err(|_| "pk_bad_signature")?;
    Ok(count)
}
/// WebAuthn 7.1 (no attestation): checks the create ceremony and returns the P-256 point to store. The credential id inside authenticatorData must equal the one the browser reports.
pub fn verify_registration(rp_id: &str, origin: &str, challenge_hex: &str, cd: &[u8], ad: &[u8], spki: &[u8], cred_id: &[u8]) -> Result<[u8; 65], &'static str> {
    client_data(cd, "webauthn.create", challenge_hex, origin)?;
    auth_data(ad, rp_id, true)?;
    if ad.len() < 55 { return Err("pk_bad_auth_data"); }
    let n = u16::from_be_bytes([ad[53], ad[54]]) as usize;
    if n < 16 || n > 1024 || ad.len() < 55 + n || ad[55..55 + n] != *cred_id { return Err("pk_bad_credential_id"); }
    point_from_spki(spki).ok_or("pk_bad_key")
}

#[cfg(test)]
pub(crate) mod tests {
    use super::*;
    use ring::{rand::SystemRandom, signature::{EcdsaKeyPair, KeyPair, ECDSA_P256_SHA256_ASN1_SIGNING}};
    pub const CH: &str = "00112233445566778899aabbccddeeff00112233445566778899aabbccddeeff";
    pub fn pair() -> EcdsaKeyPair { let rng = SystemRandom::new(); let pk = EcdsaKeyPair::generate_pkcs8(&ECDSA_P256_SHA256_ASN1_SIGNING, &rng).unwrap(); EcdsaKeyPair::from_pkcs8(&ECDSA_P256_SHA256_ASN1_SIGNING, pk.as_ref(), &rng).unwrap() }
    pub fn cdj(typ: &str, ch: &str, origin: &str) -> Vec<u8> { serde_json::json!({"type": typ, "challenge": B64U.encode(hex_dec(ch).unwrap()), "origin": origin, "crossOrigin": false}).to_string().into_bytes() }
    /// MIG-3: a key made for the old name can never open the Vault on the new name (rpIdHash and origin both bind it); the only way across is the MIG-4 transfer.
    #[test] fn mig3_key_of_old_name_is_refused_on_new_name() {
        let (old, new) = (crate::hostcfg::RETIRED_TEST_HOST, crate::hostcfg::NEW_HOST);
        let (old_o, new_o) = (format!("https://{old}"), format!("https://{new}"));
        let k = pair(); let pt = k.public_key().as_ref().to_vec(); let rng = SystemRandom::new();
        let sign = |rp: &str, o: &str| { let cd = cdj("webauthn.get", CH, o); let ad = adata(rp, UP | UV, 3, None); let mut m = ad.clone(); m.extend_from_slice(&Sha256::digest(&cd)); (cd, ad.clone(), k.sign(&rng, &m).unwrap().as_ref().to_vec()) };
        let (cd, ad, sg) = sign(old, &old_o);
        assert_eq!(verify_assertion(&pt, old, &old_o, CH, &cd, &ad, &sg), Ok(3));              // works where it was made
        assert_eq!(verify_assertion(&pt, new, &new_o, CH, &cd, &ad, &sg), Err("pk_bad_origin")); // its origin is the old name
        let (cd, ad, sg) = sign(old, &new_o);
        assert_eq!(verify_assertion(&pt, new, &new_o, CH, &cd, &ad, &sg), Err("pk_bad_rp"));     // even with the new origin, its rpIdHash is the old name
        let (cd, ad, sg) = sign(new, &new_o);
        assert_eq!(verify_assertion(&pt, new, &new_o, CH, &cd, &ad, &sg), Ok(3));              // a key made on the new name works there
    }
    #[test] fn mig3_top_origin_is_refused() {
        let mut v: serde_json::Value = serde_json::from_slice(&cdj("webauthn.get", CH, ORIGIN)).unwrap();
        v["topOrigin"] = serde_json::json!("https://evil.example");
        assert_eq!(client_data(v.to_string().as_bytes(), "webauthn.get", CH, ORIGIN), Err("pk_top_origin"));
        assert_eq!(client_data(&cdj("webauthn.get", CH, ORIGIN), "webauthn.get", CH, ORIGIN), Ok(()));
    }
    pub fn adata(rp: &str, flags: u8, count: u32, cred: Option<&[u8]>) -> Vec<u8> {
        let mut a = Sha256::digest(rp.as_bytes()).to_vec(); a.push(flags); a.extend_from_slice(&count.to_be_bytes());
        if let Some(c) = cred { a.extend_from_slice(&[0u8; 16]); a.extend_from_slice(&(c.len() as u16).to_be_bytes()); a.extend_from_slice(c); a.extend_from_slice(&[0xa5]); } a
    }
    pub fn sign(k: &EcdsaKeyPair, ad: &[u8], cd: &[u8]) -> Vec<u8> { let mut m = ad.to_vec(); m.extend_from_slice(&Sha256::digest(cd)); k.sign(&SystemRandom::new(), &m).unwrap().as_ref().to_vec() }
    pub fn spki(k: &EcdsaKeyPair) -> Vec<u8> { let mut s = SPKI_P256_PREFIX.to_vec(); s.extend_from_slice(&k.public_key().as_ref()[..65]); s.truncate(91); let p = k.public_key().as_ref(); s.truncate(26); s.extend_from_slice(p); s }

    #[test] fn a_good_assertion_passes_and_returns_the_counter() {
        let k = pair(); let cd = cdj("webauthn.get", CH, ORIGIN); let ad = adata(RP_ID, UP | UV, 7, None); let sig = sign(&k, &ad, &cd);
        assert_eq!(verify_assertion(k.public_key().as_ref(), RP_ID, ORIGIN, CH, &cd, &ad, &sig), Ok(7));
    }
    #[test] fn every_change_is_refused_with_a_closed_word() {
        let k = pair(); let cd = cdj("webauthn.get", CH, ORIGIN); let ad = adata(RP_ID, UP | UV, 7, None); let sig = sign(&k, &ad, &cd); let p = k.public_key().as_ref().to_vec();
        let v = |pt: &[u8], ch: &str, cd: &[u8], ad: &[u8], sg: &[u8]| verify_assertion(pt, RP_ID, ORIGIN, ch, cd, ad, sg);
        assert_eq!(v(&p, &"ff".repeat(32), &cd, &ad, &sig), Err("pk_bad_challenge"));                                  // another challenge
        assert_eq!(v(&p, CH, &cdj("webauthn.create", CH, ORIGIN), &ad, &sig), Err("pk_bad_type"));                     // a create ceremony is not an assertion
        assert_eq!(v(&p, CH, &cdj("webauthn.get", CH, "https://evil.example"), &ad, &sig), Err("pk_bad_origin"));      // phishing origin
        assert_eq!(v(&p, CH, &cd, &adata("other.example", UP | UV, 7, None), &sig), Err("pk_bad_rp"));                 // another relying party
        assert_eq!(v(&p, CH, &cd, &adata(RP_ID, UV, 7, None), &sig), Err("pk_no_presence"));                           // no touch
        assert_eq!(v(&p, CH, &cd, &adata(RP_ID, UP, 7, None), &sig), Err("pk_no_verification"));                      // no PIN / biometric
        assert_eq!(v(&p, CH, &cd, &adata(RP_ID, UP | UV, 8, None), &sig), Err("pk_bad_signature"));                    // counter changed after signing
        let other = pair(); assert_eq!(v(other.public_key().as_ref(), CH, &cd, &ad, &sig), Err("pk_bad_signature"));   // another key
        let mut bad = sig.clone(); let n = bad.len() - 1; bad[n] ^= 1; assert_eq!(v(&p, CH, &cd, &ad, &bad), Err("pk_bad_signature"));
        assert_eq!(v(&p[..64], CH, &cd, &ad, &sig), Err("pk_bad_key"));
        assert_eq!(v(&p, CH, &cd, &ad[..36], &sig), Err("pk_bad_auth_data"));
        assert_eq!(v(&p, CH, b"not json", &ad, &sig), Err("pk_bad_client_data"));
        let mut cross = serde_json::from_slice::<serde_json::Value>(&cd).unwrap(); cross["crossOrigin"] = true.into();
        assert_eq!(v(&p, CH, cross.to_string().as_bytes(), &ad, &sig), Err("pk_cross_origin"));
    }
    #[test] fn registration_checks_the_ceremony_the_credential_id_and_the_key() {
        let k = pair(); let cred = vec![9u8; 32]; let cd = cdj("webauthn.create", CH, ORIGIN); let ad = adata(RP_ID, UP | UV | AT, 0, Some(&cred)); let s = spki(&k);
        assert_eq!(s.len(), 91);
        assert_eq!(verify_registration(RP_ID, ORIGIN, CH, &cd, &ad, &s, &cred).map(|p| p.to_vec()), Ok(k.public_key().as_ref().to_vec()));
        assert_eq!(verify_registration(RP_ID, ORIGIN, CH, &cd, &ad, &s, &[8u8; 32]), Err("pk_bad_credential_id"));
        assert_eq!(verify_registration(RP_ID, ORIGIN, CH, &cd, &adata(RP_ID, UP | UV, 0, Some(&cred)), &s, &cred), Err("pk_no_credential_data"));
        assert_eq!(verify_registration(RP_ID, ORIGIN, CH, &cdj("webauthn.get", CH, ORIGIN), &ad, &s, &cred), Err("pk_bad_type"));
        let mut bad = s.clone(); bad[30] ^= 1; bad[26] = 5; assert_eq!(verify_registration(RP_ID, ORIGIN, CH, &cd, &ad, &bad, &cred), Err("pk_bad_key"));
        assert_eq!(point_from_spki(&s[..90]), None);
    }
    #[test] fn encodings_are_strict() {
        assert_eq!(hex_dec("00ff"), Some(vec![0, 255])); assert_eq!(hex_dec("00FF"), None); assert_eq!(hex_dec("0"), None); assert_eq!(hex_dec("zz"), None);
        assert_eq!(b64u("AAEC"), Some(vec![0, 1, 2])); assert_eq!(b64u("AAEC="), None); assert_eq!(b64u("AA+C"), None);
    }
    /// A REAL Chromium (Playwright, virtual CTAP2.1 authenticator with PRF) made this registration and these two assertions for admindesk.anexomail.com; the server verifiers must accept them byte for byte, and refuse them when changed.
    #[test] fn real_chromium_registration_and_assertions_verify() {
        let f: serde_json::Value = serde_json::from_str(include_str!("passkey_chromium_fixture.json")).unwrap();
        let r = &f["reg"]; let g = |v: &serde_json::Value, k: &str| b64u(v[k].as_str().unwrap()).unwrap();
        let ch = r["challenge"].as_str().unwrap();
        let point = verify_registration(RP_ID, ORIGIN, ch, &g(r, "client_data_json"), &g(r, "authenticator_data"), &g(r, "public_key_spki"), &g(r, "credential_id")).unwrap();
        assert_eq!(point[0], 4);
        for a in f["asserts"].as_array().unwrap() {
            verify_assertion(&point, RP_ID, ORIGIN, a["challenge"].as_str().unwrap(), &g(a, "client_data_json"), &g(a, "authenticator_data"), &g(a, "signature")).unwrap();
            let mut bad = g(a, "signature"); let n = bad.len() - 1; bad[n] ^= 1;
            assert!(verify_assertion(&point, RP_ID, ORIGIN, a["challenge"].as_str().unwrap(), &g(a, "client_data_json"), &g(a, "authenticator_data"), &bad).is_err());
            assert!(verify_assertion(&point, RP_ID, "https://evil.example", a["challenge"].as_str().unwrap(), &g(a, "client_data_json"), &g(a, "authenticator_data"), &g(a, "signature")).is_err());
        }
    }
}
