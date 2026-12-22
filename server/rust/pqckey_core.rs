
// AWAM AW-PQC N2 (his word 23 Dec 2026 00:37 PKT: "JAHAN JAHAN PE NAHI LIKHA HAI YEH EK EK WORD MUJHE CHAIYE HAIN CODE KE ANDAR WOH BHI SUPER ADVANCE ...
// MAINAY N SERIES KA KAAM FREEZE NAHI KIYA HAI"; approved demo v3: "Only you can open it, here on this device", "Open this mail", "Opened on this device").
//
// THE MAIL KEY MADE ON THE PERSON'S OWN DEVICE (RFC 9980 + RFC 9580 v6). Pure, deterministic and std-only apart from the crypto crates: the browser hands
// 64 random bytes (crypto.getRandomValues), every other byte is derived from them with SHA-512 in counter mode under a domain text, so the same code runs in
// the awam kernel (module mailkey@1) and in the server tests. Nothing here touches a network, a clock or a random source of its own.
//
//   primary key  = ML-DSA-65 + Ed25519 (algorithm 30, composite, both halves sign, RFC 9980 section 5)
//   user id      = <the mailbox address>                     (certification 0x13 by the primary)
//   subkey       = ML-KEM-768 + X25519 (algorithm 35)        (binding 0x18, key flags: encrypt communications + storage)
//   signatures   = v6, SHA-512 with a 32 byte salt, issuer fingerprint (33) and creation time (2) in the hashed area: exactly what pqcsig_core::verify_key checks
//
// What leaves the device: the PUBLIC key only (published through mail.pqc.publish, checked again by the engine N3 and the database E260).
// What stays on the device: the secret SUBKEY packet (tag 7, the form pqclock_core::secret_from_key reads); the primary signing secret is dropped after the
// three signatures are made, so a stolen device copy can never sign a new key in the person's name.
#![allow(dead_code)]

use ed25519_dalek::Signer as _;
use fips203::traits::{KeyGen as KemKeyGen, SerDes as KemSerDes};
use fips204::traits::{KeyGen as DsaKeyGen, SerDes as DsaSerDes, Signer as DsaSigner};
use sha2::{Digest, Sha256, Sha512};

pub const SEED_LEN: usize = 64;
const DOMAIN: &[u8] = b"anexomail-device-mail-key-v1";
const ALG_PRIMARY: u8 = 30;
const ALG_SUB: u8 = 35;
const HASH_SHA512: u8 = 10;

/// The key the device made: what is published and what stays.
pub struct Made {
    pub public: Vec<u8>,
    pub secret_subkey: Vec<u8>,
    pub primary_fpr: [u8; 32],
    pub subkey_fpr: [u8; 32],
}

/// SHA-512 counter mode under a label (pure): every derived part is independent of the others.
fn derive(seed: &[u8; SEED_LEN], label: &str) -> [u8; 64] {
    let mut h = Sha512::new();
    h.update(DOMAIN);
    h.update([0]);
    h.update(label.as_bytes());
    h.update([0]);
    h.update(seed);
    h.finalize().into()
}
fn derive32(seed: &[u8; SEED_LEN], label: &str) -> [u8; 32] {
    let d = derive(seed, label);
    let mut o = [0u8; 32];
    o.copy_from_slice(&d[..32]);
    o
}

/// A mailbox address that may sit in a user id (pure): lower case, one @, no space, no control character, no angle bracket, at most 254 characters.
pub fn address_ok(a: &str) -> bool {
    let a = a.trim();
    let mut parts = a.split('@');
    let (Some(l), Some(d), None) = (parts.next(), parts.next(), parts.next()) else { return false };
    !l.is_empty()
        && d.contains('.')
        && !d.starts_with('.')
        && !d.ends_with('.')
        && a.len() <= 254
        && a.chars().all(|c| !c.is_control() && !c.is_whitespace() && c != '<' && c != '>' && !c.is_uppercase())
}

fn new_packet(out: &mut Vec<u8>, tag: u8, body: &[u8]) {
    out.push(0xC0 | tag);
    let n = body.len();
    if n < 192 {
        out.push(n as u8);
    } else if n < 8384 {
        let m = n - 192;
        out.push(((m >> 8) + 192) as u8);
        out.push((m & 0xFF) as u8);
    } else {
        out.push(255);
        out.extend_from_slice(&(n as u32).to_be_bytes());
    }
    out.extend_from_slice(body);
}

fn key_body(created: u32, alg: u8, material: &[u8]) -> Vec<u8> {
    let mut b = Vec::with_capacity(10 + material.len());
    b.push(6);
    b.extend_from_slice(&created.to_be_bytes());
    b.push(alg);
    b.extend_from_slice(&(material.len() as u32).to_be_bytes());
    b.extend_from_slice(material);
    b
}

fn fingerprint(body: &[u8]) -> [u8; 32] {
    let mut h = Sha256::new();
    h.update([0x9B]);
    h.update((body.len() as u32).to_be_bytes());
    h.update(body);
    h.finalize().into()
}

fn sub(out: &mut Vec<u8>, kind: u8, value: &[u8]) {
    out.push((value.len() + 1) as u8);
    out.push(kind);
    out.extend_from_slice(value);
}

struct Signing<'a> {
    ed: &'a ed25519_dalek::SigningKey,
    dsa: &'a fips204::ml_dsa_65::PrivateKey,
    primary_fpr: [u8; 32],
}

/// One v6 signature (RFC 9580 5.2.4, composite RFC 9980): hashed area = creation time, issuer fingerprint, and the extra subpackets; the digest is SHA-512 over
/// salt, the signed parts (prefix + 4 byte length + body), the signature head, and the v6 trailer; Ed25519 signs the digest, ML-DSA-65 signs the digest with an
/// empty context, the material is Ed25519 (64) followed by ML-DSA-65 (3309).
fn sign(k: &Signing<'_>, kind: u8, created: u32, extra: &[u8], parts: &[(&[u8], &[u8])], salt: &[u8; 32], rnd: &[u8; 32]) -> Result<Vec<u8>, &'static str> {
    let mut hashed = Vec::new();
    sub(&mut hashed, 2, &created.to_be_bytes());
    let mut issuer = vec![6u8];
    issuer.extend_from_slice(&k.primary_fpr);
    sub(&mut hashed, 33, &issuer);
    hashed.extend_from_slice(extra);
    let mut head = vec![6u8, kind, ALG_PRIMARY, HASH_SHA512];
    head.extend_from_slice(&(hashed.len() as u32).to_be_bytes());
    head.extend_from_slice(&hashed);
    let mut h = Sha512::new();
    h.update(salt);
    for (prefix, body) in parts {
        h.update(prefix);
        h.update((body.len() as u32).to_be_bytes());
        h.update(body);
    }
    h.update(&head);
    h.update([0x06, 0xFF]);
    h.update((head.len() as u32).to_be_bytes());
    let digest = h.finalize();
    let ed_sig = k.ed.sign(&digest).to_bytes();
    let dsa_sig = k.dsa.try_sign_with_seed(rnd, &digest, &[]).map_err(|_| "key_sign")?;
    let mut b = head;
    b.extend_from_slice(&0u32.to_be_bytes()); // no unhashed area
    b.extend_from_slice(&digest[..2]);
    b.push(32);
    b.extend_from_slice(salt);
    b.extend_from_slice(&ed_sig);
    b.extend_from_slice(&dsa_sig);
    Ok(b)
}

/// Makes the device mail key (pure, deterministic for a given seed and time). `created` is the device clock in whole seconds.
pub fn make_key(seed: &[u8; SEED_LEN], address: &str, created: u32) -> Result<Made, &'static str> {
    let address = address.trim();
    if !address_ok(address) {
        return Err("key_address");
    }
    if created < 1_700_000_000 {
        return Err("key_clock");
    }
    // the primary signing pair (Ed25519 + ML-DSA-65)
    let ed = ed25519_dalek::SigningKey::from_bytes(&derive32(seed, "ed25519"));
    let (dsa_pub, dsa_sec) = fips204::ml_dsa_65::KG::keygen_from_seed(&derive32(seed, "ml-dsa-65"));
    let mut pmat = Vec::with_capacity(32 + 1952);
    pmat.extend_from_slice(ed.verifying_key().as_bytes());
    pmat.extend_from_slice(&dsa_pub.into_bytes());
    let primary = key_body(created, ALG_PRIMARY, &pmat);
    let primary_fpr = fingerprint(&primary);
    // the encryption subkey (X25519 + ML-KEM-768); the ML-KEM secret is kept as its 64 byte seed d || z (RFC 9980 section 5.1)
    let x_sec = derive32(seed, "x25519");
    let x_pub = x25519_dalek::PublicKey::from(&x25519_dalek::StaticSecret::from(x_sec));
    let kem = derive(seed, "ml-kem-768");
    let (mut d, mut z) = ([0u8; 32], [0u8; 32]);
    d.copy_from_slice(&kem[..32]);
    z.copy_from_slice(&kem[32..]);
    let (ek, _dk) = fips203::ml_kem_768::KG::keygen_from_seed(d, z);
    let mut smat = Vec::with_capacity(32 + 1184);
    smat.extend_from_slice(x_pub.as_bytes());
    smat.extend_from_slice(&ek.into_bytes());
    let subkey = key_body(created, ALG_SUB, &smat);
    let subkey_fpr = fingerprint(&subkey);

    let k = Signing { ed: &ed, dsa: &dsa_sec, primary_fpr };
    let p9b: &[u8] = &[0x9B];
    // key flags on the primary: certify + sign (0x03); on the subkey: encrypt communications + storage (0x0C); preferred AEAD: AES-256 + OCB (39)
    let mut direct_extra = Vec::new();
    sub(&mut direct_extra, 27, &[0x03]);
    sub(&mut direct_extra, 39, &[9, 2]);
    let direct = sign(&k, 0x1F, created, &direct_extra, &[(p9b, &primary)], &derive32(seed, "salt-direct"), &derive32(seed, "rnd-direct"))?;
    let uid = format!("<{address}>").into_bytes();
    let mut uid_extra = Vec::new();
    sub(&mut uid_extra, 25, &[1]); // primary user id
    let cert = sign(&k, 0x13, created, &uid_extra, &[(p9b, &primary), (&[0xB4], &uid)], &derive32(seed, "salt-uid"), &derive32(seed, "rnd-uid"))?;
    let mut bind_extra = Vec::new();
    sub(&mut bind_extra, 27, &[0x0C]);
    let binding = sign(&k, 0x18, created, &bind_extra, &[(p9b, &primary), (p9b, &subkey)], &derive32(seed, "salt-sub"), &derive32(seed, "rnd-sub"))?;

    let mut public = Vec::with_capacity(primary.len() + subkey.len() + 3 * 3500 + uid.len() + 64);
    new_packet(&mut public, 6, &primary);
    new_packet(&mut public, 2, &direct);
    new_packet(&mut public, 13, &uid);
    new_packet(&mut public, 2, &cert);
    new_packet(&mut public, 14, &subkey);
    new_packet(&mut public, 2, &binding);

    // the secret subkey packet (tag 7, v6, no passphrase: the device wraps it with its own non-extractable key before it is stored)
    let mut sbody = subkey.clone();
    sbody.push(0);
    sbody.extend_from_slice(&x_sec);
    sbody.extend_from_slice(&kem);
    let mut secret_subkey = Vec::with_capacity(sbody.len() + 6);
    new_packet(&mut secret_subkey, 7, &sbody);
    Ok(Made { public, secret_subkey, primary_fpr, subkey_fpr })
}

/// Hex of a fingerprint for the screen (pure).
pub fn hex(b: &[u8]) -> String {
    b.iter().map(|x| format!("{x:02x}")).collect()
}

#[cfg(test)]
mod tests {
    use super::*;
    const NOW: u32 = 1_800_000_000;

    #[test]
    fn the_device_key_passes_the_engine_check_and_opens_what_is_locked_for_it() {
        let seed = [7u8; SEED_LEN];
        let m = make_key(&seed, "ali@company.com", NOW).unwrap();
        // N3: the engine's own signature check accepts it (both halves, every signature)
        assert_eq!(crate::pqcsig_core::verify_key(&m.public, u64::from(NOW) + 10), Ok(()));
        // the public key carries no private part
        assert!(!m.public.windows(2).any(|w| w == [0xC5, 0x00]));
        // N4 locks for it, N2 opens it on the device, byte for byte
        let r = crate::pqclock_core::recipient_from_key(&m.public).unwrap();
        assert_eq!(r.subkey_fpr, m.subkey_fpr);
        let entity = crate::pqclock_core::protected_entity(Some("Quarterly figures"), "Hello Ali", &[]).unwrap();
        let locked = crate::pqclock_core::lock(&[r], &entity).unwrap();
        let sec = crate::pqclock_core::secret_from_key(&m.secret_subkey).unwrap();
        let stream = crate::pqclock_core::open_message(&locked, &sec).unwrap();
        assert_eq!(crate::pqclock_core::literal_content(&stream).unwrap(), entity);
        // another device key does not open it
        let other = make_key(&[8u8; SEED_LEN], "ali@company.com", NOW).unwrap();
        let osec = crate::pqclock_core::secret_from_key(&other.secret_subkey).unwrap();
        assert!(crate::pqclock_core::open_message(&locked, &osec).is_err());
    }

    #[test]
    fn same_seed_same_key_and_refusals() {
        let a = make_key(&[1u8; SEED_LEN], "x@y.com", NOW).unwrap();
        let b = make_key(&[1u8; SEED_LEN], "x@y.com", NOW).unwrap();
        assert_eq!(a.public, b.public);
        assert_eq!(make_key(&[1u8; SEED_LEN], "bad address", NOW).err(), Some("key_address"));
        assert_eq!(make_key(&[1u8; SEED_LEN], "Ali@Y.com", NOW).err(), Some("key_address"));
        assert_eq!(make_key(&[1u8; SEED_LEN], "a@y.com>", NOW).err(), Some("key_address"));
        assert_eq!(make_key(&[1u8; SEED_LEN], "a@y.com", 5).err(), Some("key_clock"));
        // one changed byte in the published key fails the engine check
        let mut bad = a.public.clone();
        let n = bad.len();
        bad[n - 10] ^= 1;
        assert!(crate::pqcsig_core::verify_key(&bad, u64::from(NOW) + 10).is_err());
    }
    /// Run by hand (cargo test -- --ignored print_device_vector): a mail locked by the ENGINE code for the device key of seed [9; 64], so the browser test
    /// opens a real server-made lock with the real device file.
    #[test]
    #[ignore]
    fn print_device_vector() {
        let m = make_key(&[9u8; SEED_LEN], "ali@company.com", NOW).unwrap();
        let r = crate::pqclock_core::recipient_from_key(&m.public).unwrap();
        let files = [crate::pqclock_core::LockFile { name: "Report Q4.pdf".into(), mime: "application/pdf".into(), data: b"%PDF-1.7 test".to_vec() }];
        let entity = crate::pqclock_core::protected_entity(Some("Quarterly figures"), "Hello Ali, the figures are attached.", &files).unwrap();
        let locked = crate::pqclock_core::lock(&[r], &entity).unwrap();
        let out = std::env::var("VECTOR_OUT").unwrap_or_else(|_| "device_vector.txt".into());
        std::fs::write(out, crate::pqclock_core::armor(&locked)).unwrap();
    }

}
