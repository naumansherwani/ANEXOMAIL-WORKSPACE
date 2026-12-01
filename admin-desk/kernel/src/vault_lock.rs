// ANEXOMAIL ADMIN DESK kernel vault_lock.rs (SV-3, 1 Dec 2026): the POST-QUANTUM half of the Security Vault touch. Rust WASM, Rule 52. Desk-own, never the founder kernel.
// The ML-DSA-65 (FIPS 204) key is made INSIDE the browser from the passkey PRF output: HKDF-SHA-256(salt = the passkey's PRF salt, ikm = PRF, info = SEED_INFO) -> 32-byte seed -> keygen_from_seed.
// The private key never exists on a server and is never stored: it is re-derived at every touch and dropped. LAYERS NOTE (his 15:28 order): the seed is software-derived (no fingerprint sensor or TPM runs ML-DSA today);
// the WebAuthn hardware assertion is the classical half; unlock needs BOTH (AND). FIPS 204 context strings keep a registration proof and an unlock signature from ever being swapped.
use fips204::ml_dsa_65 as m;
use fips204::traits::{KeyGen, SerDes, Signer, Verifier};
use hkdf::Hkdf;
use sha2::Sha256;

pub const SEED_INFO: &[u8] = b"anexo-desk-vault-pq-seed-v1";
pub const CTX_UNLOCK: &[u8] = b"anexo-desk-vault-unlock-v1";
pub const CTX_POP: &[u8] = b"anexo-desk-vault-pop-v1";

pub fn seed(prf: &[u8], salt: &[u8]) -> Result<[u8; 32], &'static str> {
    if prf.len() != 32 || salt.len() != 32 { return Err("pq_bad_prf"); }
    let mut s = [0u8; 32];
    Hkdf::<Sha256>::new(Some(salt), prf).expand(SEED_INFO, &mut s).map_err(|_| "pq_bad_prf")?;
    Ok(s)
}
pub fn public(prf: &[u8], salt: &[u8]) -> Result<Vec<u8>, &'static str> { let (pk, _sk) = m::KG::keygen_from_seed(&seed(prf, salt)?); Ok(pk.into_bytes().to_vec()) }
/// Message the unlock signature covers: the WebAuthn challenge bytes (one time, from the server) bound to the session by its token hash prefix is NOT needed: the challenge is single use and owner bound.
pub fn unlock_msg(challenge: &[u8]) -> Vec<u8> { let mut v = b"unlock|".to_vec(); v.extend_from_slice(challenge); v }
pub fn pop_msg(touch: i64) -> Vec<u8> { let mut v = b"register|".to_vec(); v.extend_from_slice(&touch.to_be_bytes()); v }
pub fn sign(prf: &[u8], salt: &[u8], msg: &[u8], ctx: &[u8]) -> Result<Vec<u8>, &'static str> {
    let (_pk, sk) = m::KG::keygen_from_seed(&seed(prf, salt)?);
    sk.try_sign(msg, ctx).map(|s| s.to_vec()).map_err(|_| "pq_sign_failed")
}
pub fn verify(pk: &[u8], msg: &[u8], sig: &[u8], ctx: &[u8]) -> bool {
    let (Ok(pk), Ok(sig)): (Result<[u8; m::PK_LEN], _>, Result<[u8; m::SIG_LEN], _>) = (pk.try_into(), sig.try_into()) else { return false };
    m::PublicKey::try_from_bytes(pk).is_ok_and(|k| k.verify(msg, &sig, ctx))
}

#[cfg(test)]
mod tests {
    use super::*;
    #[test] fn same_prf_same_key_other_prf_other_key() {
        let (p1, p2, s) = ([1u8; 32], [2u8; 32], [9u8; 32]);
        assert_eq!(public(&p1, &s).unwrap(), public(&p1, &s).unwrap());
        assert_ne!(public(&p1, &s).unwrap(), public(&p2, &s).unwrap());
        assert_eq!(public(&p1, &s).unwrap().len(), 1952);
    }
    #[test] fn sign_verifies_only_for_its_message_and_context() {
        let (p, s) = ([3u8; 32], [4u8; 32]); let pk = public(&p, &s).unwrap(); let msg = unlock_msg(&[7u8; 32]);
        let sig = sign(&p, &s, &msg, CTX_UNLOCK).unwrap();
        assert!(verify(&pk, &msg, &sig, CTX_UNLOCK));
        assert!(!verify(&pk, &unlock_msg(&[8u8; 32]), &sig, CTX_UNLOCK), "another challenge");
        assert!(!verify(&pk, &msg, &sig, CTX_POP), "another context: a registration proof never opens");
        let mut bad = sig.clone(); bad[10] ^= 1; assert!(!verify(&pk, &msg, &bad, CTX_UNLOCK), "a flipped bit");
        assert!(!verify(&pk, &msg, &sig[..100], CTX_UNLOCK), "a short signature");
    }
    #[test] fn bad_prf_length_is_refused() { assert!(public(&[1u8; 31], &[0u8; 32]).is_err()); assert!(sign(&[1u8; 32], &[0u8; 31], b"x", CTX_POP).is_err()); }
}
