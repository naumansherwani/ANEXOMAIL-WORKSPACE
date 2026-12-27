// orghead_sig.rs — ORG-S2 (11 Dec 2026): the two signature algorithms and the Merkle root of the company head signer, WITHOUT any web or database code, so that the awam engine (orghead_glue.rs) and the
// witness program (server/org-witness) use the very same functions by #[path]. Ed25519 (ed25519-dalek, verify_strict) AND ML-DSA-65 (fips204, FIPS 204, hedged signing with fresh randomness): a text is
// signed with both and accepted only if both verify. The rules of the texts live in orghead_core.rs. Keys: two 32-byte seeds in files (mode 600) made from /dev/urandom, never printed.
use crate::merkle_core as mk;
use crate::orghead_core as oc;
use ed25519_dalek::{Signature, Signer as _, SigningKey, VerifyingKey};
use fips204::ml_dsa_65 as m;
use fips204::traits::{KeyGen, SerDes, Signer as _, Verifier as _};
use sha2::{Digest, Sha256};
use std::io::Read;


pub struct Keys {
    ed: SigningKey,
    pub ed_pub: [u8; 32],
    pq: m::PrivateKey,
    pub pq_pub: [u8; m::PK_LEN],
    pub kid: String,
}

/// The id of the key pair: first 8 bytes of SHA-256 over the Ed25519 key then the ML-DSA-65 key (16 hex); SQL E225 derives the same value and refuses any other.
pub fn kid_of(ed_pub: &[u8], pq_pub: &[u8]) -> String {
    let mut h = Sha256::new();
    h.update(ed_pub);
    h.update(pq_pub);
    oc::hex_encode(&h.finalize()[..8])
}

/// 32 bytes from a seed file (64 hex characters); a missing file is made from /dev/urandom with mode 600. Any problem = None (signing off), never a guess.
pub fn seed_from(path: &std::path::Path) -> Option<[u8; 32]> {
    if let Ok(txt) = std::fs::read_to_string(path) {
        let b = oc::hex_decode(txt.trim())?;
        return <[u8; 32]>::try_from(b.as_slice()).ok();
    }
    let mut out = [0u8; 32];
    std::fs::File::open("/dev/urandom").ok()?.read_exact(&mut out).ok()?;
    use std::io::Write;
    use std::os::unix::fs::OpenOptionsExt;
    let mut f = std::fs::OpenOptions::new().write(true).create_new(true).mode(0o600).open(path).ok()?;
    f.write_all(format!("{}\n", oc::hex_encode(&out)).as_bytes()).ok()?;
    f.sync_all().ok()?;
    Some(out)
}

pub fn keys_from_seeds(ed_seed: &[u8; 32], pq_seed: &[u8; 32]) -> Keys {
    let ed = SigningKey::from_bytes(ed_seed);
    let ed_pub = ed.verifying_key().to_bytes();
    let (pk, pq) = m::KG::keygen_from_seed(pq_seed);
    let pq_pub = pk.into_bytes();
    let kid = kid_of(&ed_pub, &pq_pub);
    Keys { ed, ed_pub, pq, pq_pub, kid }
}

pub fn load_keys_from(dir: &std::path::Path) -> Option<Keys> {
    std::fs::create_dir_all(dir).ok()?;
    {
        use std::os::unix::fs::PermissionsExt;
        let _ = std::fs::set_permissions(dir, std::fs::Permissions::from_mode(0o700));
    }
    let ed = seed_from(&dir.join("ed.seed"))?;
    let pq = seed_from(&dir.join("pq.seed"))?;
    Some(keys_from_seeds(&ed, &pq))
}

/// Sign a text with BOTH algorithms (hedged ML-DSA: fresh randomness for every signature). Hex, lowercase.
pub fn sign_pair(k: &Keys, msg: &str, ctx: &[u8]) -> Option<(String, String)> {
    let ed_sig = k.ed.sign(msg.as_bytes()).to_bytes();
    let pq_sig: [u8; m::SIG_LEN] = k.pq.try_sign(msg.as_bytes(), ctx).ok()?;
    Some((oc::hex_encode(&ed_sig), oc::hex_encode(&pq_sig)))
}

/// One algorithm at a time, for protocols whose two signatures cover two different texts (WIMSE: two RFC 9421 signatures, each with its own parameters).
pub fn sign_ed(k: &Keys, msg: &[u8]) -> [u8; 64] { k.ed.sign(msg).to_bytes() }
pub fn sign_pq(k: &Keys, msg: &[u8], ctx: &[u8]) -> Option<Vec<u8>> { k.pq.try_sign(msg, ctx).ok().map(|s: [u8; m::SIG_LEN]| s.to_vec()) }
pub fn verify_ed(ed_pub: &[u8], msg: &[u8], sig: &[u8]) -> bool {
    let (Ok(p), Ok(s)) = (<[u8; 32]>::try_from(ed_pub), <[u8; 64]>::try_from(sig)) else { return false };
    VerifyingKey::from_bytes(&p).map(|k| k.verify_strict(msg, &Signature::from_bytes(&s)).is_ok()).unwrap_or(false)
}
pub fn verify_pq(pq_pub: &[u8], msg: &[u8], sig: &[u8], ctx: &[u8]) -> bool {
    let (Ok(p), Ok(s)) = (<[u8; m::PK_LEN]>::try_from(pq_pub), <[u8; m::SIG_LEN]>::try_from(sig)) else { return false };
    m::PublicKey::try_from_bytes(p).map(|k| k.verify(msg, &s, ctx)).unwrap_or(false)
}

/// Verify BOTH signatures of a text with two public keys (hex). One alone is never enough; any malformed value = false.
pub fn verify_pair(ed_pub: &str, pq_pub: &str, msg: &str, ed_sig: &str, pq_sig: &str, ctx: &[u8]) -> bool {
    if !oc::is_hex_len(ed_pub, oc::ED_PUB_HEX) || !oc::is_hex_len(pq_pub, oc::PQ_PUB_HEX) || !oc::is_hex_len(ed_sig, oc::ED_SIG_HEX) || !oc::is_hex_len(pq_sig, oc::PQ_SIG_HEX) { return false; }
    let (Some(ep), Some(pp), Some(es), Some(ps)) = (oc::hex_decode(ed_pub), oc::hex_decode(pq_pub), oc::hex_decode(ed_sig), oc::hex_decode(pq_sig)) else { return false };
    let (Ok(ep), Ok(es)) = (<[u8; 32]>::try_from(ep.as_slice()), <[u8; 64]>::try_from(es.as_slice())) else { return false };
    let Ok(vk) = VerifyingKey::from_bytes(&ep) else { return false };
    if vk.verify_strict(msg.as_bytes(), &Signature::from_bytes(&es)).is_err() { return false; }
    let (Ok(pp), Ok(ps)) = (<[u8; m::PK_LEN]>::try_from(pp.as_slice()), <[u8; m::SIG_LEN]>::try_from(ps.as_slice())) else { return false };
    let Ok(pk) = m::PublicKey::try_from_bytes(pp) else { return false };
    pk.verify(msg.as_bytes(), &ps, ctx)
}

/// The Merkle root the signer computes on its own from the chain hashes (each a 64-hex line hash). None for an empty list or a bad hash.
pub fn root_from_hashes(hashes: &[String]) -> Option<String> {
    let mut leaves = Vec::with_capacity(hashes.len());
    for h in hashes { leaves.push(mk::leaf(&mk::from_hex(h)?)); }
    mk::root_of(&leaves).map(|r| mk::to_hex(&r))
}


#[cfg(test)]
mod tests {
    use super::*;
    const ORG: &str = "aaaaaaaa-bbbb-cccc-dddd-eeeeeeeeeeee";

    fn fixed() -> Keys {
        keys_from_seeds(&[7u8; 32], &[9u8; 32])
    }

    fn hexs(n: usize, c: char) -> String {
        std::iter::repeat(c).take(n).collect()
    }

    #[test]
    fn both_signatures_verify_and_every_changed_part_breaks_them() {
        let k = fixed();
        let root = hexs(64, 'a');
        let last = hexs(64, 'b');
        let msg = oc::head_message(ORG, 7, &root, &last, &k.kid).unwrap();
        let (es, ps) = sign_pair(&k, &msg, oc::HEAD_CTX).unwrap();
        assert_eq!(es.len(), oc::ED_SIG_HEX);
        assert_eq!(ps.len(), oc::PQ_SIG_HEX);
        let (e_pub, p_pub) = (oc::hex_encode(&k.ed_pub), oc::hex_encode(&k.pq_pub));
        assert!(verify_pair(&e_pub, &p_pub, &msg, &es, &ps, oc::HEAD_CTX));
        // another size, another root, another key id: another text: no signature fits
        for other in [oc::head_message(ORG, 8, &root, &last, &k.kid).unwrap(), oc::head_message(ORG, 7, &hexs(64, 'c'), &last, &k.kid).unwrap(), oc::head_message(ORG, 7, &root, &last, "0000000000000000").unwrap()] {
            assert!(!verify_pair(&e_pub, &p_pub, &other, &es, &ps, oc::HEAD_CTX));
        }
        // a head signature is not a cosignature signature (the context differs) and one half alone never passes
        assert!(!verify_pair(&e_pub, &p_pub, &msg, &es, &ps, oc::COSIG_CTX), "another ML-DSA context");
        let bad_ed = hexs(oc::ED_SIG_HEX, '0');
        let bad_pq = hexs(oc::PQ_SIG_HEX, '0');
        assert!(!verify_pair(&e_pub, &p_pub, &msg, &bad_ed, &ps, oc::HEAD_CTX), "forged Ed25519 half");
        assert!(!verify_pair(&e_pub, &p_pub, &msg, &es, &bad_pq, oc::HEAD_CTX), "forged ML-DSA half");
        // another key pair does not verify
        let other = keys_from_seeds(&[8u8; 32], &[9u8; 32]);
        assert!(!verify_pair(&oc::hex_encode(&other.ed_pub), &p_pub, &msg, &es, &ps, oc::HEAD_CTX));
        let other_pq = keys_from_seeds(&[7u8; 32], &[10u8; 32]);
        assert!(!verify_pair(&e_pub, &oc::hex_encode(&other_pq.pq_pub), &msg, &es, &ps, oc::HEAD_CTX));
        // malformed input is false, never a panic
        assert!(!verify_pair("zz", &p_pub, &msg, &es, &ps, oc::HEAD_CTX));
        assert!(!verify_pair(&e_pub, &p_pub, &msg, &es.to_uppercase(), &ps, oc::HEAD_CTX));
    }

    #[test]
    fn a_cosignature_is_signed_and_checked_like_a_head_with_its_own_context() {
        let w = fixed();
        let msg = oc::cosig_message("witness-a.anexomail.com", 1_797_000_000, ORG, 7, &hexs(64, 'a')).unwrap();
        let (es, ps) = sign_pair(&w, &msg, oc::COSIG_CTX).unwrap();
        let (e_pub, p_pub) = (oc::hex_encode(&w.ed_pub), oc::hex_encode(&w.pq_pub));
        assert!(verify_pair(&e_pub, &p_pub, &msg, &es, &ps, oc::COSIG_CTX));
        assert!(!verify_pair(&e_pub, &p_pub, &msg, &es, &ps, oc::HEAD_CTX), "a cosignature does not pass as a head signature");
        let later = oc::cosig_message("witness-a.anexomail.com", 1_797_000_001, ORG, 7, &hexs(64, 'a')).unwrap();
        assert!(!verify_pair(&e_pub, &p_pub, &later, &es, &ps, oc::COSIG_CTX), "the time is signed");
    }

    #[test]
    fn the_key_id_follows_both_keys_and_matches_the_sql_rule() {
        let a = keys_from_seeds(&[7u8; 32], &[9u8; 32]);
        let b = keys_from_seeds(&[7u8; 32], &[10u8; 32]);
        assert_ne!(a.kid, b.kid);
        assert!(oc::kid_ok(&a.kid));
        let mut h = Sha256::new();
        h.update(a.ed_pub);
        h.update(a.pq_pub);
        assert_eq!(a.kid, oc::hex_encode(&h.finalize()[..8]), "first 8 bytes of SHA-256 over Ed25519 key then ML-DSA key");
        assert_eq!(oc::hex_encode(&a.pq_pub).len(), oc::PQ_PUB_HEX);
        assert_eq!(oc::hex_encode(&a.ed_pub).len(), oc::ED_PUB_HEX);
    }

    #[test]
    fn seed_files_are_made_once_with_mode_600_and_read_back() {
        let dir = std::env::temp_dir().join(format!("orghead-seed-{}", std::process::id()));
        let _ = std::fs::remove_dir_all(&dir);
        std::fs::create_dir_all(&dir).unwrap();
        let p = dir.join("ed.seed");
        let a = seed_from(&p).unwrap();
        let b = seed_from(&p).unwrap();
        assert_eq!(a, b, "the second call reads the same seed");
        use std::os::unix::fs::PermissionsExt;
        assert_eq!(std::fs::metadata(&p).unwrap().permissions().mode() & 0o777, 0o600);
        std::fs::write(&p, "not hex\n").unwrap();
        assert!(seed_from(&p).is_none(), "a damaged seed switches signing off");
        std::fs::write(&p, format!("{}\n", hexs(63, 'a'))).unwrap();
        assert!(seed_from(&p).is_none(), "a short seed");
    }

    #[test]
    fn the_engine_builds_the_same_root_the_database_does_and_notices_a_changed_hash() {
        let hs: Vec<String> = (0..7u8).map(|i| oc::hex_encode(&Sha256::digest([i]))).collect();
        let r7 = root_from_hashes(&hs).unwrap();
        assert_eq!(r7.len(), 64);
        let mut changed = hs.clone();
        changed[3] = oc::hex_encode(&Sha256::digest([99u8]));
        assert_ne!(root_from_hashes(&changed).unwrap(), r7);
        assert_ne!(root_from_hashes(&hs[..6]).unwrap(), r7, "a prefix has another root");
        assert!(root_from_hashes(&[]).is_none());
        assert!(root_from_hashes(&["not hex".to_string()]).is_none());
        // a single leaf: the root is the leaf hash of that line (0x00 prefix)
        let one = root_from_hashes(&hs[..1]).unwrap();
        let mut h = Sha256::new();
        h.update([0u8]);
        h.update(Sha256::digest([0u8]));
        let line_hash_bytes = Sha256::digest([0u8]);
        let mut h2 = Sha256::new();
        h2.update([0u8]);
        h2.update(line_hash_bytes);
        assert_eq!(one, oc::hex_encode(&h2.finalize()));
        let _ = h;
    }
}
