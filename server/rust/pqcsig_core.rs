//! AW-PQC N3 (awam, 22 Dec 2026; his word: "YEH NEXT TARTEEB SE SHURU KERO N3: key ke apne dastakhat ki jaanch").
//! The key's OWN signatures are checked here before the engine hands a public key to the database (SQL E260 checks place, version, lengths and the
//! fingerprint; it cannot check a post-quantum signature). RFC 9580 section 5.2.4 (what a version 6 signature signs) and RFC 9980 (composite
//! ML-DSA + EdDSA: BOTH halves must verify, over the same digest, with an empty context). Every signature in the key must hold; nothing is skipped.
//! Pure: bytes and a clock in, one word out. Tested with the official RFC 9980 sample keys.

use ed448_goldilocks_plus as ed448;
use fips204::traits::{SerDes, Verifier};
use fips204::{ml_dsa_65, ml_dsa_87};
use sha2::{Digest, Sha256, Sha384, Sha512};
use sha3::{Sha3_256, Sha3_512};

/// The clock of the publisher may run this far ahead.
const SKEW_S: u64 = 300;

struct Packet<'a> {
    tag: u8,
    body: &'a [u8],
}

fn be32(b: &[u8]) -> Option<u32> {
    Some(u32::from_be_bytes(b.get(..4)?.try_into().ok()?))
}

/// New format packets with whole lengths only (the database refuses the others too).
fn packets(mut d: &[u8]) -> Option<Vec<Packet<'_>>> {
    let mut out = Vec::new();
    while !d.is_empty() {
        let head = d[0];
        if head & 0xC0 != 0xC0 || out.len() >= 32 {
            return None;
        }
        let a = *d.get(1)? as usize;
        let (len, at): (usize, usize) = match a {
            0..=191 => (a, 2),
            192..=223 => (((a - 192) << 8) + *d.get(2)? as usize + 192, 3),
            255 => (be32(d.get(2..)?)? as usize, 6),
            _ => return None,
        };
        let body = d.get(at..at.checked_add(len)?)?;
        out.push(Packet { tag: head & 0x3F, body });
        d = &d[at + len..];
    }
    Some(out)
}

/// A version 6 public key or subkey body: (created, algorithm, key material).
fn key_body(b: &[u8]) -> Option<(u32, u8, &[u8])> {
    if b.first() != Some(&6) {
        return None;
    }
    let len = be32(b.get(6..)?)? as usize;
    let material = b.get(10..)?;
    (material.len() == len).then_some((be32(&b[1..])?, b[5], material))
}

struct Sig<'a> {
    kind: u8,
    alg: u8,
    hash: u8,
    signed: &'a [u8],
    left16: &'a [u8],
    salt: &'a [u8],
    material: &'a [u8],
    created: u32,
    sig_life: u32,
    key_life: u32,
    /// the fingerprint the signature names as its maker (subpacket 33), when it names one
    issuer: Option<&'a [u8]>,
}

/// Signature subpackets this check understands; a CRITICAL one outside this list refuses the key (RFC 9580 section 5.2.3.7).
const KNOWN: [u8; 12] = [2, 3, 9, 11, 21, 22, 25, 27, 30, 33, 34, 39];

fn signature(b: &[u8]) -> Result<Sig<'_>, &'static str> {
    let shape = "sig_shape";
    if b.first() != Some(&6) || b.len() < 8 {
        return Err(shape);
    }
    let hashed_len = be32(&b[4..]).ok_or(shape)? as usize;
    let end = 8usize.checked_add(hashed_len).ok_or(shape)?;
    let hashed = b.get(8..end).ok_or(shape)?;
    let unhashed_len = be32(b.get(end..).ok_or(shape)?).ok_or(shape)? as usize;
    let after = end.checked_add(4).and_then(|x| x.checked_add(unhashed_len)).ok_or(shape)?;
    let left16 = b.get(after..after + 2).ok_or(shape)?;
    let salt_len = *b.get(after + 2).ok_or(shape)? as usize;
    let salt = b.get(after + 3..after + 3 + salt_len).ok_or(shape)?;
    let material = b.get(after + 3 + salt_len..).ok_or(shape)?;

    let (mut created, mut sig_life, mut key_life, mut issuer) = (None, 0u32, 0u32, None);
    let mut d = hashed;
    while !d.is_empty() {
        let a = d[0] as usize;
        let (len, at): (usize, usize) = match a {
            0..=191 => (a, 1),
            192..=254 => (((a - 192) << 8) + *d.get(1).ok_or(shape)? as usize + 192, 2),
            _ => (be32(d.get(1..).ok_or(shape)?).ok_or(shape)? as usize, 5),
        };
        if len == 0 {
            return Err(shape);
        }
        let sub = d.get(at..at.checked_add(len).ok_or(shape)?).ok_or(shape)?;
        let (kind, critical, value) = (sub[0] & 0x7F, sub[0] & 0x80 != 0, &sub[1..]);
        match kind {
            // one date and one maker only: a second one could be read differently by another program
            2 if created.is_some() => return Err(shape),
            33 if issuer.is_some() => return Err(shape),
            2 => created = Some(be32(value).ok_or(shape)?),
            33 => issuer = Some(value),
            3 => sig_life = be32(value).ok_or(shape)?,
            9 => key_life = be32(value).ok_or(shape)?,
            _ if critical && !KNOWN.contains(&kind) => return Err("sig_unknown_rule"),
            _ => {}
        }
        d = &d[at + len..];
    }
    Ok(Sig { kind: b[1], alg: b[2], hash: b[3], signed: &b[..end], left16, salt, material, created: created.ok_or(shape)?, sig_life, key_life, issuer })
}

/// salt || what is signed || the signature's own hashed part || the version 6 trailer (RFC 9580 section 5.2.4).
fn digest_of<H: Digest>(sig: &Sig<'_>, parts: &[(&[u8], &[u8])]) -> Vec<u8> {
    let mut h = H::new();
    h.update(sig.salt);
    for (prefix, body) in parts {
        h.update(prefix);
        h.update((body.len() as u32).to_be_bytes());
        h.update(body);
    }
    h.update(sig.signed);
    h.update([0x06, 0xFF]);
    h.update((sig.signed.len() as u32).to_be_bytes());
    h.finalize().to_vec()
}

/// Both halves over the digest. 30 = ML-DSA-65 + Ed25519, 31 = ML-DSA-87 + Ed448.
fn both_halves(alg: u8, material: &[u8], digest: &[u8], sig: &[u8]) -> bool {
    match alg {
        30 if material.len() == 32 + 1952 && sig.len() == 64 + 3309 => {
            let Ok(ed) = <[u8; 32]>::try_from(&material[..32]).map_err(drop).and_then(|k| ed25519_dalek::VerifyingKey::from_bytes(&k).map_err(drop)) else { return false };
            let Ok(ed_sig) = <[u8; 64]>::try_from(&sig[..64]) else { return false };
            if ed.verify_strict(digest, &ed25519_dalek::Signature::from_bytes(&ed_sig)).is_err() {
                return false;
            }
            let (Ok(pk), Ok(s)) = (<[u8; 1952]>::try_from(&material[32..]), <[u8; 3309]>::try_from(&sig[64..])) else { return false };
            ml_dsa_65::PublicKey::try_from_bytes(pk).is_ok_and(|k| k.verify(digest, &s, &[]))
        }
        31 if material.len() == 57 + 2592 && sig.len() == 114 + 4627 => {
            let Ok(raw) = <[u8; 57]>::try_from(&material[..57]) else { return false };
            let Ok(ed) = ed448::VerifyingKey::from_bytes(&raw) else { return false };
            let Ok(ed_sig) = ed448::Signature::try_from(&sig[..114]) else { return false };
            if ed.verify_raw(&ed_sig, digest).is_err() {
                return false;
            }
            let (Ok(pk), Ok(s)) = (<[u8; 2592]>::try_from(&material[57..]), <[u8; 4627]>::try_from(&sig[114..])) else { return false };
            ml_dsa_87::PublicKey::try_from_bytes(pk).is_ok_and(|k| k.verify(digest, &s, &[]))
        }
        _ => false,
    }
}

/// The version 6 fingerprint of a key body: SHA-256 over 0x9B, the length and the body.
fn fingerprint(body: &[u8]) -> [u8; 32] {
    let mut h = Sha256::new();
    h.update([0x9B]);
    h.update((body.len() as u32).to_be_bytes());
    h.update(body);
    h.finalize().into()
}

fn check_one(sig: &Sig<'_>, alg: u8, material: &[u8], parts: &[(&[u8], &[u8])], now_s: u64, key_created: u32) -> Result<(), &'static str> {
    // a signature made by another key (a certification by somebody else) does not belong in a mailbox key
    let own = parts.first().map(|(_, primary)| fingerprint(primary));
    let named_other = sig.issuer.is_some_and(|i| i.first() != Some(&6) || own.is_none_or(|f| i.get(1..) != Some(&f[..])));
    if sig.alg != alg || named_other {
        return Err("sig_other_key");
    }
    // RFC 9980: a digest of at least 256 bits; RFC 9580: the salt length belongs to the hash.
    let (salt_len, digest) = match sig.hash {
        8 => (16, digest_of::<Sha256>(sig, parts)),
        9 => (24, digest_of::<Sha384>(sig, parts)),
        10 => (32, digest_of::<Sha512>(sig, parts)),
        12 => (16, digest_of::<Sha3_256>(sig, parts)),
        14 => (32, digest_of::<Sha3_512>(sig, parts)),
        _ => return Err("sig_hash"),
    };
    if sig.salt.len() != salt_len {
        return Err("sig_shape");
    }
    if digest.get(..2) != Some(sig.left16) || !both_halves(alg, material, &digest, sig.material) {
        return Err("sig_bad");
    }
    if u64::from(sig.created) > now_s + SKEW_S || sig.created < key_created {
        return Err("sig_time");
    }
    if sig.sig_life != 0 && u64::from(sig.created) + u64::from(sig.sig_life) <= now_s {
        return Err("sig_expired");
    }
    Ok(())
}

/// The whole transferable public key. Ok only when EVERY signature holds, the key and every user id and every subkey are signed by the key itself,
/// nothing is revoked or expired, and every subkey is one that only encrypts.
pub fn verify_key(key: &[u8], now_s: u64) -> Result<(), &'static str> {
    let all = packets(key).ok_or("sig_shape")?;
    if all.iter().any(|p| matches!(p.tag, 5 | 7)) {
        return Err("sig_private");
    }
    let primary = all.first().filter(|p| p.tag == 6).ok_or("sig_shape")?.body;
    if primary.first() != Some(&6) {
        return Err("sig_algorithm");
    }
    let (key_created, alg, material) = key_body(primary).ok_or("sig_shape")?;
    if !matches!(alg, 30 | 31) {
        return Err("sig_algorithm");
    }
    if u64::from(key_created) > now_s + SKEW_S {
        return Err("sig_time");
    }

    // (tag, body) the signatures that follow belong to, and whether one of them has held.
    let mut target: (u8, &[u8], bool) = (6, primary, false);
    let (mut direct, mut names, mut subkeys) = (false, 0u32, 0u32);
    for p in &all[1..] {
        match p.tag {
            13 | 14 => {
                if target.0 != 6 && !target.2 {
                    return Err("sig_missing");
                }
                if p.tag == 14 {
                    let (sub_created, sub_alg, _) = key_body(p.body).ok_or("sig_shape")?;
                    if !matches!(sub_alg, 25 | 26 | 35 | 36) {
                        return Err("sig_subkey_kind");
                    }
                    if u64::from(sub_created) > now_s + SKEW_S {
                        return Err("sig_time");
                    }
                    subkeys += 1;
                } else {
                    names += 1;
                }
                target = (p.tag, p.body, false);
            }
            2 => {
                let sig = signature(p.body)?;
                if matches!(sig.kind, 0x20 | 0x28 | 0x30) {
                    return Err("sig_revoked");
                }
                let prefix: &[u8] = &[0x9B];
                let life_from = match (target.0, sig.kind) {
                    (6, 0x1F) => {
                        check_one(&sig, alg, material, &[(prefix, primary)], now_s, key_created)?;
                        direct = true;
                        key_created
                    }
                    (13, 0x10..=0x13) => {
                        check_one(&sig, alg, material, &[(prefix, primary), (&[0xB4], target.1)], now_s, key_created)?;
                        key_created
                    }
                    (14, 0x18) => {
                        check_one(&sig, alg, material, &[(prefix, primary), (prefix, target.1)], now_s, key_created)?;
                        key_body(target.1).ok_or("sig_shape")?.0
                    }
                    _ => return Err("sig_unexpected"),
                };
                if sig.key_life != 0 && u64::from(life_from) + u64::from(sig.key_life) <= now_s {
                    return Err("sig_key_expired");
                }
                target.2 = true;
            }
            _ => return Err("sig_unexpected"),
        }
    }
    if !direct || names == 0 || subkeys == 0 || (target.0 != 6 && !target.2) {
        return Err("sig_missing");
    }
    Ok(())
}

/// Plain words for the person who uploads the key.
pub fn words(reason: &str) -> &'static str {
    match reason {
        "sig_private" => "This file holds a PRIVATE key. It was not stored. Never upload a private key: export the public key only.",
        "sig_bad" => "A signature inside this key does not check out. The file was changed or damaged. Export the public key again.",
        "sig_missing" => "This key is not fully signed by itself. Export the public key again with your key program.",
        "sig_revoked" => "This key says it has been revoked. Use a key that is still good.",
        "sig_key_expired" => "This key has expired. Make a new one, or extend it, and upload again.",
        "sig_expired" => "A signature inside this key has expired. Export the public key again.",
        "sig_time" => "This key carries a date that cannot be right. Check the clock on the computer that made it.",
        "sig_hash" => "This key was signed with a hash that is not strong enough for a post-quantum key.",
        "sig_subkey_kind" => "This key carries a subkey that does more than encrypt. Upload a key whose subkeys only encrypt.",
        "sig_algorithm" => "This is not a post-quantum signing key (ML-DSA with Ed25519 or Ed448).",
        "sig_other_key" | "sig_unexpected" => "This file carries a signature this mailbox key should not have. Export only your own public key.",
        _ => "The signatures in this key could not be read. Export the public key again.",
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    // RFC 9980 appendix A sample public keys (ML-DSA-65+Ed25519 and ML-DSA-87+Ed448), binary.
    const K65: &[u8] = include_bytes!("pqcsig_vector_65.bin");
    const K87: &[u8] = include_bytes!("pqcsig_vector_87.bin");
    const NOW: u64 = 1_800_000_000;

    fn starts(k: &[u8]) -> Vec<(u8, usize, usize)> {
        let base = k.as_ptr() as usize;
        packets(k).unwrap().iter().map(|p| (p.tag, p.body.as_ptr() as usize - base, p.body.len())).collect()
    }

    #[test]
    fn the_official_sample_keys_hold() {
        assert_eq!(verify_key(K65, NOW), Ok(()));
        assert_eq!(verify_key(K87, NOW), Ok(()));
    }

    #[test]
    fn one_changed_byte_in_any_packet_is_refused() {
        for k in [K65, K87] {
            for (tag, at, len) in starts(k) {
                // the last byte of the body: inside the ML-DSA half of a signature, the key material, or the user id
                let mut bad = k.to_vec();
                bad[at + len - 1] ^= 1;
                assert!(verify_key(&bad, NOW).is_err(), "packet tag {tag} at {at} changed and still accepted");
                if tag == 2 {
                    // the first byte of the EdDSA half: BOTH halves are required
                    let mut ed = k.to_vec();
                    let half = if k[starts(k)[0].1 + 5] == 30 { 64 + 3309 } else { 114 + 4627 };
                    ed[at + len - half] ^= 1;
                    assert_eq!(verify_key(&ed, NOW), Err("sig_bad"));
                }
            }
        }
    }

    #[test]
    fn a_missing_signature_or_a_clock_before_the_key_is_refused() {
        let s = starts(K65);
        let end = |i: usize| s[i].1 + s[i].2;
        // cut after the last subkey packet: the binding signature is gone
        assert_eq!(verify_key(&K65[..end(s.len() - 2)], NOW), Err("sig_missing"));
        // key and direct signature only: no name, no subkey
        assert_eq!(verify_key(&K65[..end(1)], NOW), Err("sig_missing"));
        assert_eq!(verify_key(K65, 1_000_000_000), Err("sig_time"));
        assert_eq!(verify_key(b"", NOW), Err("sig_shape"));
        assert_eq!(verify_key(&K65[..100], NOW), Err("sig_shape"));
        // every signature of the official keys names its maker, and the name is the key's own fingerprint
        let s65 = starts(K65);
        let sig = signature(&K65[s65[1].1..s65[1].1 + s65[1].2]).unwrap();
        assert_eq!(sig.issuer.map(|i| &i[1..]), Some(&fingerprint(&K65[s65[0].1..s65[0].1 + s65[0].2])[..]));
        // a signature taken from ANOTHER key (the 87 key's name signature put under the 65 key's name) is not accepted
        let s87 = starts(K87);
        let mut mixed = K65[..s65[2].1 + s65[2].2].to_vec();
        mixed.extend_from_slice(&K87[s87[3].1 - 3..s87[3].1 + s87[3].2]);
        assert_eq!(verify_key(&mixed, NOW), Err("sig_other_key"));
        // a private key packet is named for what it is, and the words say so
        assert_eq!(verify_key(&[0xC5, 2, 6, 0], NOW), Err("sig_private"));
        assert!(words("sig_private").contains("PRIVATE"));
    }
}
