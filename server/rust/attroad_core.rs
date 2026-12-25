// attroad_core.rs — K11.1 ATTACHMENT ROAD, the shared pure half (his 25 Dec 2026 05:50 and 06:08 words; checklist
// docs/claude/K11-1-ATTACHMENT-ROAD-CHECKLIST-25DEC.md). One road for every package: WebTransport primary, HTTP/3 fallback;
// engine Rust + Tokio + Axum. Written once so mail uses it now and ANEXOChat files (P11) call the same functions later.
//
// What lives here (no I/O, no network, no key material):
//   K11.1 ATT-1  the shared module: part plan, part proof, RFC 9162 leaves and inclusion proofs, sealed file format, plain words
//   K11.1 ATT-2  part size 8 MiB (E265 attach_part_bytes265 = 8388608), at most 36 parts (attach_max_parts265), 4 parts in flight
//                (chunked-upload-pure.ts PARALLEL_PARTS), at most 8 streams per session; a small file is ONE part
//   K11.1 ATT-3  RFC 9162 section 2.1.1 hash, 2.1.3.1 inclusion path and 2.1.3.2 verification, step for step the same as E265
//                attach_mth265, attach_path265 and attach_incl_ok265 (a shared vector is tested here and in SQL E279)
//   K11.1 ATT-19 sealed file format: fixed magic and version, every reader tells sealed from plain by the header, never guesses
//
// The AES-256-GCM work itself (seal, open, tag check, key wrap) is in attroad_glue.rs with the ring crate; this file only fixes
// the bytes around it: header, nonce per part, associated data per part, sealed offsets and lengths.

use sha2::{Digest, Sha256, Sha512};

pub const PART_BYTES: u64 = 8 * 1024 * 1024;
pub const MAX_PARTS: u32 = 36;
pub const PARALLEL_PARTS: usize = 4;
pub const MAX_STREAMS: usize = 8;
pub const TAG_BYTES: u64 = 16;

/// How many parts a file of `total` bytes has. A small file is one part (E265 began at two; E279 opens one-part files).
pub fn parts_for(total: u64) -> u32 {
    if total == 0 {
        return 0;
    }
    ((total + PART_BYTES - 1) / PART_BYTES) as u32
}

/// The byte range [start, end) of part `idx` (0-based) inside the plain file, or None outside the file.
pub fn part_range(idx: u32, total: u64) -> Option<(u64, u64)> {
    let n = parts_for(total);
    if idx >= n {
        return None;
    }
    let start = idx as u64 * PART_BYTES;
    Some((start, (start + PART_BYTES).min(total)))
}

/// A plan the engine accepts: at least one part, not more than MAX_PARTS, not above the package size (E201 package facts).
pub fn plan_ok(total: u64, package_cap: u64) -> bool {
    total > 0 && total <= package_cap && parts_for(total) <= MAX_PARTS
}

pub fn hex(b: &[u8]) -> String {
    const H: &[u8; 16] = b"0123456789abcdef";
    let mut s = String::with_capacity(b.len() * 2);
    for x in b {
        s.push(H[(x >> 4) as usize] as char);
        s.push(H[(x & 15) as usize] as char);
    }
    s
}

pub fn unhex(s: &str) -> Option<Vec<u8>> {
    if s.len() % 2 != 0 || !s.bytes().all(|b| b.is_ascii_digit() || (b'a'..=b'f').contains(&b)) {
        return None;
    }
    (0..s.len()).step_by(2).map(|i| u8::from_str_radix(&s[i..i + 2], 16).ok()).collect()
}

pub fn sha256_ok(s: &str) -> bool {
    s.len() == 64 && unhex(s).is_some()
}

pub fn sha512_ok(s: &str) -> bool {
    s.len() == 128 && unhex(s).is_some()
}

/// Both hashes of one part (A2: SHA-256 AND SHA-512).
pub fn part_hashes(bytes: &[u8]) -> (String, String) {
    (hex(&Sha256::digest(bytes)), hex(&Sha512::digest(bytes)))
}

// ── RFC 9162 (K11.1 ATT-3) ─────────────────────────────────────────────────────────────────────────────────────────────
fn leaf_raw(h: &[u8]) -> Vec<u8> {
    let mut d = Sha256::new();
    d.update([0u8]);
    d.update(h);
    d.finalize().to_vec()
}

fn node_raw(l: &[u8], r: &[u8]) -> Vec<u8> {
    let mut d = Sha256::new();
    d.update([1u8]);
    d.update(l);
    d.update(r);
    d.finalize().to_vec()
}

fn split(n: usize) -> usize {
    let mut k = 1;
    while k * 2 < n {
        k *= 2;
    }
    k
}

fn mth_raw(l: &[Vec<u8>]) -> Vec<u8> {
    match l.len() {
        0 => Sha256::digest(b"").to_vec(),
        1 => leaf_raw(&l[0]),
        n => {
            let k = split(n);
            node_raw(&mth_raw(&l[..k]), &mth_raw(&l[k..]))
        }
    }
}

fn decode_all(leaves: &[String]) -> Option<Vec<Vec<u8>>> {
    leaves.iter().map(|x| if sha256_ok(x) { unhex(x) } else { None }).collect()
}

/// RFC 9162 2.1.1 Merkle Tree Hash over the parts' SHA-256 values (byte for byte E265 attach_mth265).
pub fn root(part_sha256: &[String]) -> Option<String> {
    Some(hex(&mth_raw(&decode_all(part_sha256)?)))
}

fn path_raw(l: &[Vec<u8>], m: usize) -> Vec<Vec<u8>> {
    let n = l.len();
    if n <= 1 {
        return Vec::new();
    }
    let k = split(n);
    if m < k {
        let mut p = path_raw(&l[..k], m);
        p.push(mth_raw(&l[k..]));
        p
    } else {
        let mut p = path_raw(&l[k..], m - k);
        p.push(mth_raw(&l[..k]));
        p
    }
}

/// RFC 9162 2.1.3.1 inclusion path of part `m` (byte for byte E265 attach_path265).
pub fn inclusion_path(part_sha256: &[String], m: usize) -> Option<Vec<String>> {
    let raw = decode_all(part_sha256)?;
    if m >= raw.len() {
        return None;
    }
    Some(path_raw(&raw, m).iter().map(|x| hex(x)).collect())
}

/// RFC 9162 2.1.3.2 verification, step for step E265 attach_incl_ok265. Malformed input is false, never a panic.
pub fn inclusion_ok(part_sha256: &str, index: u64, size: u64, root_hex: &str, path: &[String]) -> bool {
    let (Some(leaf), Some(want)) = (if sha256_ok(part_sha256) { unhex(part_sha256) } else { None }, if sha256_ok(root_hex) { unhex(root_hex) } else { None }) else {
        return false;
    };
    if size < 1 || index >= size {
        return false;
    }
    let (mut fn_, mut sn) = (index, size - 1);
    let mut r = leaf_raw(&leaf);
    for el in path {
        let Some(e) = (if sha256_ok(el) { unhex(el) } else { None }) else { return false };
        if sn == 0 {
            return false;
        }
        if fn_ & 1 == 1 || fn_ == sn {
            r = node_raw(&e, &r);
            if fn_ & 1 == 0 {
                while fn_ & 1 == 0 && fn_ != 0 {
                    fn_ >>= 1;
                    sn >>= 1;
                }
            }
        } else {
            r = node_raw(&r, &e);
        }
        fn_ >>= 1;
        sn >>= 1;
    }
    sn == 0 && r == want
}

// ── Sealed file format (K11.1 ATT-19) ──────────────────────────────────────────────────────────────────────────────────
// header (49 bytes) = "ANXS" | version 1 | part_bytes u32 BE | plain total u64 BE | parts u32 BE | file nonce 8 | key id 16 | flags 4 (zero)
// then part i: AES-256-GCM(plain part i) || 16-byte tag, nonce = file nonce 8 || i u32 BE, associated data = header || i u32 BE.
// The associated data binds every part to this file and to its place: a part moved to another file or another place fails its tag.
pub const MAGIC: &[u8; 4] = b"ANXS";
pub const VERSION: u8 = 1;
pub const HEADER_BYTES: usize = 4 + 1 + 4 + 8 + 4 + 8 + 16 + 4;

#[derive(Debug, Clone, PartialEq, Eq)]
pub struct SealHeader {
    pub part_bytes: u32,
    pub total: u64,
    pub parts: u32,
    pub file_nonce: [u8; 8],
    pub key_id: [u8; 16],
}

impl SealHeader {
    pub fn new(total: u64, file_nonce: [u8; 8], key_id: [u8; 16]) -> SealHeader {
        SealHeader { part_bytes: PART_BYTES as u32, total, parts: parts_for(total), file_nonce, key_id }
    }

    pub fn encode(&self) -> [u8; HEADER_BYTES] {
        let mut h = [0u8; HEADER_BYTES];
        h[..4].copy_from_slice(MAGIC);
        h[4] = VERSION;
        h[5..9].copy_from_slice(&self.part_bytes.to_be_bytes());
        h[9..17].copy_from_slice(&self.total.to_be_bytes());
        h[17..21].copy_from_slice(&self.parts.to_be_bytes());
        h[21..29].copy_from_slice(&self.file_nonce);
        h[29..45].copy_from_slice(&self.key_id);
        h
    }

    /// Parse a header; anything that is not exactly this version with a consistent plan is refused (no guessing).
    pub fn parse(b: &[u8]) -> Option<SealHeader> {
        if b.len() < HEADER_BYTES || &b[..4] != MAGIC || b[4] != VERSION || b[45..49] != [0u8; 4] {
            return None;
        }
        let part_bytes = u32::from_be_bytes(b[5..9].try_into().ok()?);
        let total = u64::from_be_bytes(b[9..17].try_into().ok()?);
        let parts = u32::from_be_bytes(b[17..21].try_into().ok()?);
        if part_bytes as u64 != PART_BYTES || parts != parts_for(total) || total == 0 {
            return None;
        }
        Some(SealHeader { part_bytes, total, parts, file_nonce: b[21..29].try_into().ok()?, key_id: b[29..45].try_into().ok()? })
    }

    pub fn nonce(&self, idx: u32) -> [u8; 12] {
        let mut n = [0u8; 12];
        n[..8].copy_from_slice(&self.file_nonce);
        n[8..].copy_from_slice(&idx.to_be_bytes());
        n
    }

    pub fn aad(&self, idx: u32) -> Vec<u8> {
        let mut a = self.encode().to_vec();
        a.extend_from_slice(&idx.to_be_bytes());
        a
    }

    /// Where sealed part `idx` starts in the stored file, and how many bytes it has (plain part + tag).
    pub fn sealed_part(&self, idx: u32) -> Option<(u64, u64)> {
        let (s, e) = part_range(idx, self.total)?;
        Some((HEADER_BYTES as u64 + s + idx as u64 * TAG_BYTES, (e - s) + TAG_BYTES))
    }

    pub fn sealed_len(&self) -> u64 {
        HEADER_BYTES as u64 + self.total + self.parts as u64 * TAG_BYTES
    }
}

/// What a reader holds: a sealed file (open it part by part) or a plain file from before the move (read as it is).
#[derive(Debug, PartialEq, Eq)]
pub enum Stored {
    Sealed(SealHeader),
    Plain,
    Broken,
}

/// Every reader calls this on the first bytes. The magic with a bad header is Broken (refused), never read as plain.
pub fn classify(first: &[u8], stored_len: u64) -> Stored {
    if first.len() >= 4 && &first[..4] == MAGIC {
        return match SealHeader::parse(first) {
            Some(h) if h.sealed_len() == stored_len => Stored::Sealed(h),
            _ => Stored::Broken,
        };
    }
    Stored::Plain
}

/// Key id of a wrapped file key: first 16 bytes of SHA-256 over the wrapped bytes (the vault key itself is never hashed here).
pub fn key_id(wrapped: &[u8]) -> [u8; 16] {
    let d = Sha256::digest(wrapped);
    let mut k = [0u8; 16];
    k.copy_from_slice(&d[..16]);
    k
}

/// Plain words for the screen (K11.1 ATT-35): no technology word ever reaches a person.
pub fn words(code: &str) -> &'static str {
    match code {
        "part_changed" => "This file could not be checked, so it was not opened. Please try again.",
        "too_large" => "This file is larger than your plan allows.",
        "not_found" => "This file is no longer available.",
        "busy" => "Files could not be reached right now. Please try again.",
        _ => "Something went wrong with this file. Please try again.",
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn leaves(n: usize) -> Vec<String> {
        (0..n).map(|i| part_hashes(format!("part-{i}").as_bytes()).0).collect()
    }

    #[test]
    fn plan_numbers_match_e265_and_the_browser() {
        assert_eq!(PART_BYTES, 8_388_608);
        assert_eq!(MAX_PARTS, 36);
        assert_eq!(PARALLEL_PARTS, 4);
        assert_eq!(parts_for(0), 0);
        assert_eq!(parts_for(1), 1);
        assert_eq!(parts_for(PART_BYTES), 1);
        assert_eq!(parts_for(PART_BYTES + 1), 2);
        assert_eq!(part_range(1, PART_BYTES + 5), Some((PART_BYTES, PART_BYTES + 5)));
        assert_eq!(part_range(2, PART_BYTES + 5), None);
        assert!(plan_ok(10, 25 * 1024 * 1024));
        assert!(!plan_ok(26 * 1024 * 1024, 25 * 1024 * 1024));
        assert!(!plan_ok(0, 25 * 1024 * 1024));
    }

    #[test]
    fn every_inclusion_proof_verifies_and_every_change_fails() {
        for n in 1..=24usize {
            let l = leaves(n);
            let r = root(&l).unwrap();
            for m in 0..n {
                let p = inclusion_path(&l, m).unwrap();
                assert!(inclusion_ok(&l[m], m as u64, n as u64, &r, &p), "n={n} m={m}");
                assert!(!inclusion_ok(&leaves(n + 1)[n], m as u64, n as u64, &r, &p));
                if n > 1 {
                    assert!(!inclusion_ok(&l[m], ((m + 1) % n) as u64, n as u64, &r, &p) || l[m] == l[(m + 1) % n]);
                }
                assert!(!inclusion_ok(&l[m], m as u64, n as u64, &"0".repeat(64), &p));
            }
        }
        assert!(!inclusion_ok("zz", 0, 1, &"0".repeat(64), &[]));
        assert!(!inclusion_ok(&leaves(1)[0], 1, 1, &root(&leaves(1)).unwrap(), &[]));
    }

    #[test]
    fn shared_vector_with_sql_e279() {
        // the same three leaves are checked in SQL E279 against attach_mth265; the root below is the RFC 9162 value
        let l = vec!["a".repeat(64), "b".repeat(64), "c".repeat(64)];
        let r = root(&l).unwrap();
        let a = leaf_raw(&unhex(&l[0]).unwrap());
        let b = leaf_raw(&unhex(&l[1]).unwrap());
        let c = leaf_raw(&unhex(&l[2]).unwrap());
        assert_eq!(r, hex(&node_raw(&node_raw(&a, &b), &c)));
        assert_eq!(inclusion_path(&l, 2).unwrap(), vec![hex(&node_raw(&a, &b))]);
    }

    #[test]
    fn sealed_header_round_trip_and_refusals() {
        let h = SealHeader::new(PART_BYTES * 2 + 7, [7u8; 8], [9u8; 16]);
        let e = h.encode();
        assert_eq!(e.len(), HEADER_BYTES);
        assert_eq!(SealHeader::parse(&e), Some(h.clone()));
        assert_eq!(classify(&e, h.sealed_len()), Stored::Sealed(h.clone()));
        assert_eq!(classify(&e, h.sealed_len() + 1), Stored::Broken);
        let mut bad = e;
        bad[4] = 2;
        assert_eq!(classify(&bad, h.sealed_len()), Stored::Broken);
        let mut bad2 = e;
        bad2[20] ^= 1;
        assert_eq!(classify(&bad2, h.sealed_len()), Stored::Broken);
        assert_eq!(classify(b"%PDF-1.7", 8), Stored::Plain);
        assert_eq!(h.sealed_part(0), Some((HEADER_BYTES as u64, PART_BYTES + 16)));
        assert_eq!(h.sealed_part(2), Some((HEADER_BYTES as u64 + 2 * PART_BYTES + 32, 7 + 16)));
        assert_eq!(h.sealed_len(), HEADER_BYTES as u64 + PART_BYTES * 2 + 7 + 48);
        assert_ne!(h.nonce(0), h.nonce(1));
        assert_ne!(h.aad(0), h.aad(1));
    }

    #[test]
    fn words_carry_no_technology() {
        for c in ["part_changed", "too_large", "not_found", "busy", "x"] {
            let w = words(c).to_lowercase();
            for t in ["webtransport", "http", "sha", "merkle", "aes", "rust", "seal"] {
                assert!(!w.contains(t), "{c}: {t}");
            }
        }
    }
}
