// B12 G3v SEALED VAULT, kernel half (Rule 52): the security@ key is MADE here, in the founder's browser, and sealed here. The server only ever sees ciphertext.
// Layout (must equal AD49): secret_ct = "AXV1" || AES-256-GCM(DEK, iv, secret_openpgp_bytes, aad) ; one wrap per passkey: AES-256-GCM(KEK, wrap_iv, DEK, aad) = 48 bytes; KEK = HKDF-SHA-256(PRF output, salt, "anexo-vault-kek-v1").
// aad = SHA-256("AXV1" || local || 0x00 || version || 0x00 || cert_sha256), the same bytes AD49 computes in the database.
use aes_gcm::{aead::{Aead, KeyInit, Payload}, Aes256Gcm, Nonce};
use hkdf::Hkdf;
use pgp::composed::{KeyType, SecretKeyParamsBuilder, SignedSecretKey, SubkeyParamsBuilder, EncryptionCaps, Deserializable};
use pgp::ser::Serialize;
use pgp::types::{KeyDetails, KeyVersion, Password};
use sha2::{Digest, Sha256};

pub const MAGIC: &[u8; 4] = b"AXV1";
const KEK_INFO: &[u8] = b"anexo-vault-kek-v1";

pub fn hex(b: &[u8]) -> String { b.iter().map(|x| format!("{x:02x}")).collect() }
pub fn unhex(s: &str) -> Result<Vec<u8>, &'static str> {
    if s.len() % 2 != 0 { return Err("vault_bad_hex"); }
    (0..s.len()).step_by(2).map(|i| u8::from_str_radix(&s[i..i + 2], 16).map_err(|_| "vault_bad_hex")).collect()
}

/// The AAD the database computes (AD49): binds the ciphertext to address, version and certificate.
pub fn aad(local: &str, version: u32, cert_sha256: &[u8; 32]) -> [u8; 32] {
    let mut h = Sha256::new();
    h.update(MAGIC); h.update(local.as_bytes()); h.update([0u8]); h.update(version.to_string().as_bytes()); h.update([0u8]); h.update(cert_sha256);
    h.finalize().into()
}

/// KEK from one passkey's PRF output (32 bytes) and its salt.
pub fn kek(prf: &[u8], salt: &[u8]) -> Result<[u8; 32], &'static str> {
    if prf.len() != 32 || salt.len() != 32 { return Err("vault_bad_prf"); }
    let mut k = [0u8; 32];
    Hkdf::<Sha256>::new(Some(salt), prf).expand(KEK_INFO, &mut k).map_err(|_| "vault_bad_prf")?;
    Ok(k)
}

fn seal(key: &[u8; 32], iv: &[u8; 12], plain: &[u8], aad: &[u8]) -> Result<Vec<u8>, &'static str> {
    Aes256Gcm::new_from_slice(key).map_err(|_| "vault_bad_key")?.encrypt(Nonce::from_slice(iv), Payload { msg: plain, aad }).map_err(|_| "vault_seal_failed")
}
fn unseal(key: &[u8; 32], iv: &[u8], ct: &[u8], aad: &[u8]) -> Result<Vec<u8>, &'static str> {
    if iv.len() != 12 { return Err("vault_bad_iv"); }
    Aes256Gcm::new_from_slice(key).map_err(|_| "vault_bad_key")?.decrypt(Nonce::from_slice(iv), Payload { msg: ct, aad }).map_err(|_| "vault_open_failed")
}
fn rnd<const N: usize>() -> Result<[u8; N], &'static str> { let mut b = [0u8; N]; getrandom::getrandom(&mut b).map_err(|_| "vault_no_random")?; Ok(b) }

pub struct Wrap { pub cred: String, pub salt: [u8; 32], pub iv: [u8; 12], pub wrapped: Vec<u8> }

/// Seal `secret` for every passkey: returns (secret_iv, secret_ct with magic, wraps). `creds` = (credential id hex, PRF output, PRF salt).
pub fn seal_all(secret: &[u8], aad: &[u8; 32], creds: &[(String, Vec<u8>, [u8; 32])]) -> Result<([u8; 12], Vec<u8>, Vec<Wrap>), &'static str> {
    if creds.len() < 2 { return Err("vault_needs_two"); }
    // LOOPHOLE FIX (founder copy): two "passkeys" that are really one (same credential id or same PRF output) would be a single point of loss.
    for (i, a) in creds.iter().enumerate() { for b in &creds[i + 1..] { if a.0 == b.0 || a.1 == b.1 || a.2 == b.2 { return Err("vault_passkeys_not_distinct"); } } }
    let dek: [u8; 32] = rnd()?; let iv: [u8; 12] = rnd()?;
    let mut ct = MAGIC.to_vec(); ct.extend(seal(&dek, &iv, secret, aad)?);
    let mut wraps = Vec::new();
    for (cred, prf, salt) in creds {
        let wiv: [u8; 12] = rnd()?;
        wraps.push(Wrap { cred: cred.clone(), salt: *salt, iv: wiv, wrapped: seal(&kek(prf, salt)?, &wiv, &dek, aad)? });
    }
    Ok((iv, ct, wraps))
}

/// Open with ONE passkey's PRF output: unwrap the data key, then the secret.
pub fn open_with(secret_iv: &[u8], secret_ct: &[u8], aad: &[u8; 32], prf: &[u8], salt: &[u8], wrap_iv: &[u8], wrapped: &[u8]) -> Result<Vec<u8>, &'static str> {
    if secret_ct.len() < 4 + 16 || &secret_ct[..4] != MAGIC { return Err("vault_bad_magic"); }
    let dek = unseal(&kek(prf, salt)?, wrap_iv, wrapped, aad)?;
    let dek: [u8; 32] = dek.try_into().map_err(|_| "vault_bad_key")?;
    unseal(&dek, secret_iv, &secret_ct[4..], aad)
}

pub struct Made { pub secret: Vec<u8>, pub cert: Vec<u8>, pub fingerprint: String, pub cert_sha256: [u8; 32], pub revocation_cert: Vec<u8> }

/// Make the key in this tab: ML-DSA-65+Ed25519 primary (sign + certify), ML-KEM-768+X25519 encryption subkey, OpenPGP v6 (RFC 9580 + RFC 9980). No passphrase: the vault is the protection.
pub fn make_key(user_id: &str) -> Result<Made, &'static str> {
    let mut rng = rand::rngs::OsRng;
    let sub = SubkeyParamsBuilder::default().version(KeyVersion::V6).key_type(KeyType::MlKem768X25519).can_encrypt(EncryptionCaps::All).passphrase(None).build().map_err(|_| "vault_keygen_params")?;
    let params = SecretKeyParamsBuilder::default().version(KeyVersion::V6).key_type(KeyType::MlDsa65Ed25519).can_sign(true).can_certify(true)
        .primary_user_id(user_id.to_string()).passphrase(None)
        .preferred_symmetric_algorithms(smallvec::smallvec![pgp::crypto::sym::SymmetricKeyAlgorithm::AES256])
        .preferred_hash_algorithms(smallvec::smallvec![pgp::crypto::hash::HashAlgorithm::Sha3_512, pgp::crypto::hash::HashAlgorithm::Sha512])
        .subkey(sub).build().map_err(|_| "vault_keygen_params")?;
    let key: SignedSecretKey = params.generate(&mut rng).map_err(|_| "vault_keygen_failed")?;
    key.verify_bindings().map_err(|_| "vault_keygen_bindings")?;
    let public = key.to_public_key();
    let cert = public.to_bytes().map_err(|_| "vault_keygen_serialize")?;
    let secret = key.to_bytes().map_err(|_| "vault_keygen_serialize")?;
    let fp = hex(public.fingerprint().as_bytes());
    let cert_sha256: [u8; 32] = Sha256::digest(&cert).into();
    let revocation_cert = revocation(&key, &mut rng)?;
    Ok(Made { secret, cert, fingerprint: fp, cert_sha256, revocation_cert })
}

/// Read a secret back (after open) and say its fingerprint, to prove the opened key is the published one.
pub fn fingerprint_of(secret: &[u8]) -> Result<String, &'static str> {
    let k = SignedSecretKey::from_bytes(secret).map_err(|_| "vault_bad_key")?;
    Ok(hex(k.to_public_key().fingerprint().as_bytes()))
}

/// A signed key-revocation signature packet (RFC 9580 type 0x20, reason "retired"), made now and sealed with the key, so a lost vault can still be cancelled. Returned as binary packet bytes.
fn revocation(key: &SignedSecretKey, rng: &mut rand::rngs::OsRng) -> Result<Vec<u8>, &'static str> {
    use pgp::crypto::hash::HashAlgorithm;
    use pgp::packet::{PacketTrait, SignatureConfig, SignatureType, Subpacket, SubpacketData, RevocationCode};
    use pgp::types::Timestamp;
    let pk = &key.primary_key;
    let mut cfg = SignatureConfig::v6(&mut *rng, SignatureType::KeyRevocation, pk.algorithm(), HashAlgorithm::Sha3_512).map_err(|_| "vault_revoke_config")?;
    cfg.hashed_subpackets = vec![
        Subpacket::regular(SubpacketData::SignatureCreationTime(Timestamp::now())).map_err(|_| "vault_revoke_config")?,
        Subpacket::regular(SubpacketData::IssuerFingerprint(pk.fingerprint())).map_err(|_| "vault_revoke_config")?,
        Subpacket::regular(SubpacketData::RevocationReason(RevocationCode::KeyRetired, "vault key revoked by its owner".into())).map_err(|_| "vault_revoke_config")?,
    ];
    let sig = cfg.sign_key(pk, &Password::empty(), pk.public_key()).map_err(|_| "vault_revoke_sign")?;
    let mut out = Vec::new();
    sig.to_writer_with_header(&mut out).map_err(|_| "vault_revoke_serialize")?;
    Ok(out)
}

/// payload = u32 big-endian secret length | secret | revocation: both are sealed together so the revocation can never be lost from the vault.
pub fn pack(secret: &[u8], revocation: &[u8]) -> Vec<u8> { let mut v = (secret.len() as u32).to_be_bytes().to_vec(); v.extend(secret); v.extend(revocation); v }
pub fn unpack(p: &[u8]) -> Result<(&[u8], &[u8]), &'static str> {
    if p.len() < 4 { return Err("vault_bad_payload"); }
    let n = u32::from_be_bytes([p[0], p[1], p[2], p[3]]) as usize;
    if 4 + n > p.len() { return Err("vault_bad_payload"); }
    Ok((&p[4..4 + n], &p[4 + n..]))
}

/// Proof that the held secret is the live key: encrypt random bytes to the PUBLIC certificate of this very key and decrypt them back with the secret (ML-KEM-768 + X25519), and sign them with the ML-DSA-65 + Ed25519 primary and verify.
pub fn prove(secret: &[u8]) -> Result<String, &'static str> {
    use pgp::composed::{Message, MessageBuilder};
    use pgp::crypto::{hash::HashAlgorithm, sym::SymmetricKeyAlgorithm};
    let key = SignedSecretKey::from_bytes(secret).map_err(|_| "vault_bad_key")?;
    let public = key.to_public_key();
    let mut rng = rand::rngs::OsRng;
    let sample = hex(&rnd::<16>()?);
    let mut b = MessageBuilder::from_bytes("", sample.clone().into_bytes()).seipd_v1(&mut rng, SymmetricKeyAlgorithm::AES256);
    b.sign(&key.primary_key, Password::empty(), HashAlgorithm::Sha3_512);
    b.encrypt_to_key(&mut rng, &public.public_subkeys[0]).map_err(|_| "vault_prove_encrypt")?;
    let armored = b.to_armored_string(&mut rng, Default::default()).map_err(|_| "vault_prove_encrypt")?;
    let (msg, _) = Message::from_armor(armored.as_bytes()).map_err(|_| "vault_prove_parse")?;
    let mut msg = msg.decrypt(&Password::empty(), &key).map_err(|_| "vault_prove_decrypt")?;
    let back = msg.as_data_string().map_err(|_| "vault_prove_decrypt")?;
    msg.verify(&public).map_err(|_| "vault_prove_verify")?;
    if back != sample { return Err("vault_prove_mismatch"); }
    Ok(hex(public.fingerprint().as_bytes()))
}

#[cfg(test)]
mod tests {
    use super::*;
    fn creds() -> Vec<(String, Vec<u8>, [u8; 32])> { vec![("a1".repeat(32), vec![7u8; 32], [1u8; 32]), ("b2".repeat(32), vec![9u8; 32], [2u8; 32])] }
    #[test] fn key_is_made_in_pqc_v6_and_has_a_revocation() {
        let m = make_key("security <security@anexomail.com>").unwrap();
        assert_eq!(m.fingerprint.len(), 64);
        assert!(m.cert.len() > 3000, "a PQC certificate is big: {}", m.cert.len());
        assert_eq!(m.cert_sha256.to_vec(), Sha256::digest(&m.cert).to_vec());
        assert!(!m.revocation_cert.is_empty());
        assert_eq!(fingerprint_of(&m.secret).unwrap(), m.fingerprint);
        assert!(m.cert.len() < m.secret.len());
    }
    #[test] fn seal_and_open_with_each_passkey_alone() {
        let m = make_key("security <security@anexomail.com>").unwrap();
        let a = aad("security", 1, &m.cert_sha256); let c = creds();
        let (iv, ct, w) = seal_all(&m.secret, &a, &c).unwrap();
        assert_eq!(&ct[..4], MAGIC); assert!(w.iter().all(|x| x.wrapped.len() == 48));
        for (i, (_, prf, salt)) in c.iter().enumerate() {
            let s = open_with(&iv, &ct, &a, prf, salt, &w[i].iv, &w[i].wrapped).unwrap();
            assert_eq!(fingerprint_of(&s).unwrap(), m.fingerprint);
        }
    }
    #[test] fn refusals() {
        let a = aad("security", 1, &[5u8; 32]); let c = creds();
        let (iv, ct, w) = seal_all(b"secret bytes", &a, &c).unwrap();
        let (_, prf, salt) = &c[0];
        assert!(open_with(&iv, &ct, &a, &[8u8; 32], salt, &w[0].iv, &w[0].wrapped).is_err(), "wrong PRF");
        assert!(open_with(&iv, &ct, &aad("security", 2, &[5u8; 32]), prf, salt, &w[0].iv, &w[0].wrapped).is_err(), "wrong version AAD");
        assert!(open_with(&iv, &ct, &aad("other", 1, &[5u8; 32]), prf, salt, &w[0].iv, &w[0].wrapped).is_err(), "wrong address AAD");
        let mut t = ct.clone(); let n = t.len() - 1; t[n] ^= 1;
        assert!(open_with(&iv, &t, &a, prf, salt, &w[0].iv, &w[0].wrapped).is_err(), "tampered ciphertext");
        let mut bad = ct.clone(); bad[0] = b'X';
        assert_eq!(open_with(&iv, &bad, &a, prf, salt, &w[0].iv, &w[0].wrapped).unwrap_err(), "vault_bad_magic");
        assert_eq!(seal_all(b"x", &a, &c[..1]).err(), Some("vault_needs_two"));
        assert!(kek(&[1u8; 31], salt).is_err());
    }
    #[test] fn pack_roundtrip_and_prove() {
        let m = make_key("security <security@anexomail.com>").unwrap();
        let p = pack(&m.secret, &m.revocation_cert); let (a, b) = unpack(&p).unwrap();
        assert_eq!(a, &m.secret[..]); assert_eq!(b, &m.revocation_cert[..]); assert!(unpack(&p[..3]).is_err());
        assert_eq!(prove(a).unwrap(), m.fingerprint);
    }
    #[test] fn aad_matches_the_database_formula() {
        let mut h = Sha256::new(); h.update(b"AXV1"); h.update(b"security"); h.update([0u8]); h.update(b"3"); h.update([0u8]); h.update([9u8; 32]);
        assert_eq!(aad("security", 3, &[9u8; 32]).to_vec(), h.finalize().to_vec());
    }
}
