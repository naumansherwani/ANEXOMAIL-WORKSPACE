//! RULE 52 for the steering program: the list of host names it may steer is a
//! SIGNED file. It is trusted only when BOTH signatures verify: Ed25519 AND
//! ML-DSA-65 (FIPS 204), each over the same bytes with its own domain text
//! (the LAMPS composite rule: both must verify, one is never enough).
//! ISOLATION: these are quic-steer's OWN keys, made on the server by this
//! program. No founder, Hub or awam key is read, copied or trusted here.
use ed25519_dalek::{Signer as _, SigningKey, Verifier as _, VerifyingKey};
use fips204::ml_dsa_65 as m;
use fips204::traits::{KeyGen, SerDes, Signer, Verifier};

const ED_DOMAIN: &[u8] = b"anexo-quic-steer-config-v1\n";
const PQ_CTX: &[u8] = b"anexo-quic-steer-config-v1";

pub const PUB_LEN: usize = 32 + m::PK_LEN;
pub const SIG_LEN: usize = 64 + m::SIG_LEN;

pub fn hex(b: &[u8]) -> String {
    b.iter().map(|x| format!("{x:02x}")).collect()
}
pub fn unhex(s: &str) -> Option<Vec<u8>> {
    let s = s.trim();
    if s.len() % 2 != 0 || !s.is_ascii() {
        return None;
    }
    (0..s.len()).step_by(2).map(|i| u8::from_str_radix(&s[i..i + 2], 16).ok()).collect()
}

/// Public key file text = hex(ed25519 public 32 bytes || ml-dsa-65 public key).
pub fn public_from_seeds(ed_seed: &[u8; 32], pq_seed: &[u8; 32]) -> Vec<u8> {
    let ed = SigningKey::from_bytes(ed_seed).verifying_key();
    let (pk, _) = m::KG::keygen_from_seed(pq_seed);
    let mut v = ed.to_bytes().to_vec();
    v.extend_from_slice(&pk.into_bytes());
    v
}

/// Signature file text = hex(ed25519 signature 64 || ml-dsa-65 signature).
pub fn sign(ed_seed: &[u8; 32], pq_seed: &[u8; 32], conf: &[u8]) -> Result<Vec<u8>, String> {
    let mut msg = ED_DOMAIN.to_vec();
    msg.extend_from_slice(conf);
    let es = SigningKey::from_bytes(ed_seed).sign(&msg);
    let (_, sk) = m::KG::keygen_from_seed(pq_seed);
    let ps = sk.try_sign(conf, PQ_CTX).map_err(|e| e.to_string())?;
    let mut v = es.to_bytes().to_vec();
    v.extend_from_slice(&ps);
    Ok(v)
}

/// Both must verify. Any wrong length, any bad half = refused, with no detail leaked.
pub fn verify(public: &[u8], sig: &[u8], conf: &[u8]) -> Result<(), &'static str> {
    if public.len() != PUB_LEN || sig.len() != SIG_LEN {
        return Err("bad length");
    }
    let ed_pub: [u8; 32] = public[..32].try_into().unwrap();
    let vk = VerifyingKey::from_bytes(&ed_pub).map_err(|_| "bad key")?;
    let es = ed25519_dalek::Signature::from_bytes(sig[..64].try_into().unwrap());
    let mut msg = ED_DOMAIN.to_vec();
    msg.extend_from_slice(conf);
    let ed_ok = vk.verify(&msg, &es).is_ok();
    let pk_bytes: [u8; m::PK_LEN] = public[32..].try_into().unwrap();
    let pk = m::PublicKey::try_from_bytes(pk_bytes).map_err(|_| "bad key")?;
    let ps: [u8; m::SIG_LEN] = sig[64..].try_into().unwrap();
    let pq_ok = pk.verify(conf, &ps, PQ_CTX);
    // both are evaluated before answering, so timing does not say which half failed
    if ed_ok && pq_ok {
        Ok(())
    } else {
        Err("signature refused")
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    #[test]
    fn both_halves_needed() {
        let (a, b) = ([1u8; 32], [2u8; 32]);
        let publ = public_from_seeds(&a, &b);
        let conf = b"host admindesk.anexomail.com 0x5e1\n";
        let sig = sign(&a, &b, conf).unwrap();
        assert_eq!(publ.len(), PUB_LEN);
        assert_eq!(sig.len(), SIG_LEN);
        assert!(verify(&publ, &sig, conf).is_ok());
        // changed config
        assert!(verify(&publ, &sig, b"host admindesk.anexomail.com 0x5e2\n").is_err());
        // one half broken, the other fine: refused both ways
        let mut s1 = sig.clone(); s1[3] ^= 1;
        assert!(verify(&publ, &s1, conf).is_err());
        let mut s2 = sig.clone(); let n = s2.len(); s2[n - 5] ^= 1;
        assert!(verify(&publ, &s2, conf).is_err());
        // only the classic half valid (pq half zeroed), and only the pq half valid
        let mut s3 = sig.clone(); s3[64..].iter_mut().for_each(|x| *x = 0);
        assert!(verify(&publ, &s3, conf).is_err());
        let mut s4 = sig.clone(); s4[..64].iter_mut().for_each(|x| *x = 0);
        assert!(verify(&publ, &s4, conf).is_err());
        // another signer's key
        let other = public_from_seeds(&[7u8; 32], &b);
        assert!(verify(&other, &sig, conf).is_err());
        let other = public_from_seeds(&a, &[7u8; 32]);
        assert!(verify(&other, &sig, conf).is_err());
        // bad lengths never panic
        for n in [0usize, 1, 31, 32, 100] { assert!(verify(&publ[..n], &sig, conf).is_err()); assert!(verify(&publ, &sig[..n], conf).is_err()); }
    }
    #[test]
    fn hex_roundtrip() {
        assert_eq!(unhex(&hex(&[0, 1, 254, 255])).unwrap(), vec![0, 1, 254, 255]);
        assert!(unhex("abc").is_none() && unhex("zz").is_none());
    }
}
