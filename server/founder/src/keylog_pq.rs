// ANEXOMAIL FOUNDER keylog_pq.rs (B12 step E, BL-48 Key Transparency): the POST-QUANTUM half of the signed key log head. ML-DSA-65 (FIPS 204), pure Rust (`fips204`), founder-own, its own seed file, never the session or device key.
// The founder signs the SAME C2SP head body twice: Ed25519 (sign.rs) and ML-DSA-65 here; the browser kernel (web-wasm/src/keylog.rs) requires BOTH to verify (AND-composition, draft-ietf-lamps-pq-composite-sigs).
// The key is a 32-byte seed in a root-only file (systemd credential, like sign.seed); the 1952-byte public key is pinned by the browser from /founder/v1/keys/state and recorded in the append-only registry (E204).
use fips204::ml_dsa_65 as m;
use fips204::traits::{KeyGen, SerDes, Signer, Verifier};
use sha2::{Digest, Sha256};
use std::sync::OnceLock;

pub const PK_LEN: usize = m::PK_LEN;
pub const SIG_LEN: usize = m::SIG_LEN;
/// FIPS 204 context string: the same text as public.fkey_pq_context() E204 and the kernel's keylog.rs; a signature made for another purpose never verifies.
pub const CTX: &[u8] = b"anexo-founder-keylog-v1";
const SEED_FILE: &str = "/etc/anexomail/founder-keylog-pq.seed";

pub struct PqSigner { pk: [u8; PK_LEN], sk: m::PrivateKey }
impl PqSigner {
    /// 64 hex characters (32 bytes). The key is a deterministic function of the seed, so only the seed is stored.
    pub fn from_seed_hex(s: &str) -> Result<Self, String> {
        let b = hex::decode(s.trim()).ok().filter(|b| b.len() == 32).ok_or("FOUNDER_MLDSA_SEED must be 64 hex characters (32 bytes)")?;
        let mut seed = [0u8; 32]; seed.copy_from_slice(&b);
        let (pk, sk) = m::KG::keygen_from_seed(&seed);
        Ok(PqSigner { pk: pk.into_bytes(), sk })
    }
    pub fn public_bytes(&self) -> &[u8] { &self.pk }
    pub fn public_hex(&self) -> String { hex::encode(&self.pk) }
    /// First 8 bytes of SHA-256 of the public key, 16 hex: the same id E204 derives.
    pub fn kid(&self) -> String { hex::encode(Sha256::digest(&self.pk))[..16].to_string() }
    /// Hedged FIPS 204 signature (fresh randomness per call) over `msg` with the key-log context.
    pub fn sign(&self, msg: &[u8]) -> Result<Vec<u8>, String> { self.sk.try_sign(msg, CTX).map(|s| s.to_vec()).map_err(|e| e.to_string()) }
    /// Same hedged signature with ANOTHER FIPS 204 context (BL-29CC1-D2: the bridge answer has its own context, `sign` above stays untouched).
    pub fn sign_ctx(&self, msg: &[u8], ctx: &[u8]) -> Result<Vec<u8>, String> { self.sk.try_sign(msg, ctx).map(|s| s.to_vec()).map_err(|e| e.to_string()) }
}
/// True only for a well-formed key, a well-formed signature and a valid ML-DSA-65 signature over `msg` with the key-log context.
pub fn verify(pk: &[u8], msg: &[u8], sig: &[u8]) -> bool {
    let (Ok(pk), Ok(sig)): (Result<[u8; PK_LEN], _>, Result<[u8; SIG_LEN], _>) = (pk.try_into(), sig.try_into()) else { return false };
    m::PublicKey::try_from_bytes(pk).is_ok_and(|k| k.verify(msg, &sig, CTX))
}
/// Same check with ANOTHER FIPS 204 context (SV-3 Security Vault lock: unlock and registration proofs have their own contexts). `verify` above stays untouched.
pub fn verify_ctx(pk: &[u8], msg: &[u8], sig: &[u8], ctx: &[u8]) -> bool {
    let (Ok(pk), Ok(sig)): (Result<[u8; PK_LEN], _>, Result<[u8; SIG_LEN], _>) = (pk.try_into(), sig.try_into()) else { return false };
    m::PublicKey::try_from_bytes(pk).is_ok_and(|k| k.verify(msg, &sig, ctx))
}
/// The id of a public key (same rule as the signer and SQL).
pub fn kid_of(pk: &[u8]) -> String { hex_prefix(&Sha256::digest(pk)) }
fn hex_prefix(d: &[u8]) -> String { d.iter().take(8).map(|x| format!("{x:02x}")).collect() }

static PQ: OnceLock<Option<PqSigner>> = OnceLock::new();
/// Load the seed file (FOUNDER_MLDSA_SEED_FILE, default /etc/anexomail/founder-keylog-pq.seed). A missing file is NOT an error: the head is then classical only and the screen says so.
pub fn init() {
    let path = std::env::var("FOUNDER_MLDSA_SEED_FILE").unwrap_or_else(|_| SEED_FILE.to_string());
    let s = match std::fs::read_to_string(&path) {
        Ok(t) => match PqSigner::from_seed_hex(&t) { Ok(s) => { eprintln!("founder: post-quantum signing key ready (ml-dsa-65, kid {})", s.kid()); Some(s) } Err(e) => { eprintln!("founder: post-quantum key REFUSED ({path}): {e}"); None } },
        Err(_) => { eprintln!("founder: no post-quantum signing key ({path}); key log heads stay classical only"); None }
    };
    let _ = PQ.set(s);
}
pub fn signer() -> Option<&'static PqSigner> { PQ.get().and_then(|s| s.as_ref()) }

#[cfg(test)]
mod tests {
    use super::*;
    const SEED: &str = "0b0b0b0b0b0b0b0b0b0b0b0b0b0b0b0b0b0b0b0b0b0b0b0b0b0b0b0b0b0b0b0b";
    #[test] fn a_seed_gives_one_key_and_a_signature_that_verifies_only_for_that_message_and_context() {
        let s = PqSigner::from_seed_hex(SEED).unwrap(); let s2 = PqSigner::from_seed_hex(SEED).unwrap();
        assert_eq!(s.public_bytes(), s2.public_bytes(), "same seed, same key"); assert_eq!(s.public_bytes().len(), PK_LEN); assert_eq!(PK_LEN, 1952); assert_eq!(SIG_LEN, 3309);
        let sig = s.sign(b"head body").unwrap(); assert_eq!(sig.len(), SIG_LEN);
        assert!(verify(s.public_bytes(), b"head body", &sig));
        assert!(!verify(s.public_bytes(), b"other body", &sig), "another message");
        let mut bad = sig.clone(); bad[9] ^= 1; assert!(!verify(s.public_bytes(), b"head body", &bad), "a flipped bit");
        let other = PqSigner::from_seed_hex(&"0c".repeat(32)).unwrap(); assert!(!verify(other.public_bytes(), b"head body", &sig), "another key");
        assert!(!verify(&s.public_bytes()[..100], b"head body", &sig) && !verify(s.public_bytes(), b"head body", &sig[..100]), "wrong lengths");
    }
    #[test] fn the_key_id_is_the_first_eight_bytes_of_sha256_of_the_public_key() {
        let s = PqSigner::from_seed_hex(SEED).unwrap();
        assert_eq!(s.kid().len(), 16); assert_eq!(s.kid(), kid_of(s.public_bytes())); assert_eq!(s.kid(), hex::encode(Sha256::digest(s.public_bytes()))[..16]);
    }
    #[test] fn a_bad_seed_is_refused() { for b in ["", "zz", &"0b".repeat(31), &"0b".repeat(33)] { assert!(PqSigner::from_seed_hex(b).is_err(), "{b}"); } }
    #[test] fn a_signature_made_for_another_context_never_verifies() {
        // the kernel crate carries the matching test with the same constant; this one proves the context is part of the signature
        use fips204::traits::Signer as _;
        let (pk, sk) = m::KG::try_keygen().unwrap(); let sig = sk.try_sign(b"x", b"anexo-founder-device-proof-v1").unwrap();
        assert!(!verify(&pk.into_bytes(), b"x", &sig));
    }
}
