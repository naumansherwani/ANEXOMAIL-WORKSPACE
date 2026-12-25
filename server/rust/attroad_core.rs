// attroad_core.rs — K11.1 ATTACHMENT ROAD, the shared pure half (his 25 Dec 2026 05:50 and 06:08 words; checklist
// docs/claude/K11-1-ATTACHMENT-ROAD-FEATURE-CHECKLIST-25DEC.md). One road for every package: WebTransport primary, HTTP/3 fallback;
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

// The installer tests every *_core.rs ALONE with rustc (no crates), so this file is std only: its own SHA-256 (FIPS 180-4, the same code as
// attachup_core.rs, proven against the FIPS vectors below). The glue hashes the parts with the sha2 crate (SHA-256 AND SHA-512) and a glue test
// proves the two SHA-256 agree.
pub struct Sha256 {
    h: [u32; 8],
    buf: Vec<u8>,
    len: u64,
}

const K256: [u32; 64] = [
    0x428a2f98, 0x71374491, 0xb5c0fbcf, 0xe9b5dba5, 0x3956c25b, 0x59f111f1, 0x923f82a4, 0xab1c5ed5, 0xd807aa98, 0x12835b01, 0x243185be, 0x550c7dc3, 0x72be5d74, 0x80deb1fe,
    0x9bdc06a7, 0xc19bf174, 0xe49b69c1, 0xefbe4786, 0x0fc19dc6, 0x240ca1cc, 0x2de92c6f, 0x4a7484aa, 0x5cb0a9dc, 0x76f988da, 0x983e5152, 0xa831c66d, 0xb00327c8, 0xbf597fc7,
    0xc6e00bf3, 0xd5a79147, 0x06ca6351, 0x14292967, 0x27b70a85, 0x2e1b2138, 0x4d2c6dfc, 0x53380d13, 0x650a7354, 0x766a0abb, 0x81c2c92e, 0x92722c85, 0xa2bfe8a1, 0xa81a664b,
    0xc24b8b70, 0xc76c51a3, 0xd192e819, 0xd6990624, 0xf40e3585, 0x106aa070, 0x19a4c116, 0x1e376c08, 0x2748774c, 0x34b0bcb5, 0x391c0cb3, 0x4ed8aa4a, 0x5b9cca4f, 0x682e6ff3,
    0x748f82ee, 0x78a5636f, 0x84c87814, 0x8cc70208, 0x90befffa, 0xa4506ceb, 0xbef9a3f7, 0xc67178f2,
];

impl Sha256 {
    pub fn new() -> Self {
        Sha256 { h: [0x6a09e667, 0xbb67ae85, 0x3c6ef372, 0xa54ff53a, 0x510e527f, 0x9b05688c, 0x1f83d9ab, 0x5be0cd19], buf: Vec::with_capacity(64), len: 0 }
    }
    fn block(&mut self, b: &[u8]) {
        let mut w = [0u32; 64];
        for i in 0..16 {
            w[i] = u32::from_be_bytes([b[i * 4], b[i * 4 + 1], b[i * 4 + 2], b[i * 4 + 3]]);
        }
        for i in 16..64 {
            let s0 = w[i - 15].rotate_right(7) ^ w[i - 15].rotate_right(18) ^ (w[i - 15] >> 3);
            let s1 = w[i - 2].rotate_right(17) ^ w[i - 2].rotate_right(19) ^ (w[i - 2] >> 10);
            w[i] = w[i - 16].wrapping_add(s0).wrapping_add(w[i - 7]).wrapping_add(s1);
        }
        let mut v = self.h;
        for i in 0..64 {
            let s1 = v[4].rotate_right(6) ^ v[4].rotate_right(11) ^ v[4].rotate_right(25);
            let ch = (v[4] & v[5]) ^ (!v[4] & v[6]);
            let t1 = v[7].wrapping_add(s1).wrapping_add(ch).wrapping_add(K256[i]).wrapping_add(w[i]);
            let s0 = v[0].rotate_right(2) ^ v[0].rotate_right(13) ^ v[0].rotate_right(22);
            let mj = (v[0] & v[1]) ^ (v[0] & v[2]) ^ (v[1] & v[2]);
            let t2 = s0.wrapping_add(mj);
            v = [t1.wrapping_add(t2), v[0], v[1], v[2], v[3].wrapping_add(t1), v[4], v[5], v[6]];
        }
        for i in 0..8 {
            self.h[i] = self.h[i].wrapping_add(v[i]);
        }
    }
    pub fn update(&mut self, data: impl AsRef<[u8]>) {
        let mut d = data.as_ref();
        self.len = self.len.wrapping_add(d.len() as u64);
        if !self.buf.is_empty() {
            let take = (64 - self.buf.len()).min(d.len());
            self.buf.extend_from_slice(&d[..take]);
            d = &d[take..];
            if self.buf.len() == 64 {
                let b = std::mem::take(&mut self.buf);
                self.block(&b);
            }
        }
        while d.len() >= 64 {
            self.block(&d[..64]);
            d = &d[64..];
        }
        self.buf.extend_from_slice(d);
    }
    pub fn finalize(mut self) -> Vec<u8> {
        let bits = self.len.wrapping_mul(8);
        let mut tail = std::mem::take(&mut self.buf);
        tail.push(0x80);
        while tail.len() % 64 != 56 {
            tail.push(0);
        }
        tail.extend_from_slice(&bits.to_be_bytes());
        for c in tail.chunks(64) {
            self.block(c);
        }
        self.h.iter().flat_map(|x| x.to_be_bytes()).collect()
    }
    pub fn digest(data: impl AsRef<[u8]>) -> Vec<u8> {
        let mut h = Sha256::new();
        h.update(data);
        h.finalize()
    }
}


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

/// SHA-256 of bytes as hex (the glue adds SHA-512 with the sha2 crate: A2 SHA-256 AND SHA-512).
pub fn sha256_hex(bytes: &[u8]) -> String {
    hex(&Sha256::digest(bytes))
}

// ── RFC 9162 (K11.1 ATT-3) ─────────────────────────────────────────────────────────────────────────────────────────────
fn leaf_raw(h: &[u8]) -> Vec<u8> {
    let mut d = Sha256::new();
    d.update([0u8]);
    d.update(h);
    d.finalize()
}

fn node_raw(l: &[u8], r: &[u8]) -> Vec<u8> {
    let mut d = Sha256::new();
    d.update([1u8]);
    d.update(l);
    d.update(r);
    d.finalize()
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
        0 => Sha256::digest(b""),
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

/// What a reader holds, decided by the DATABASE seal registry (E279 attach_seal279), never by sniffing a person's bytes: a plain text file may
/// itself begin with the four letters of the magic. Registered sealed: the header must parse for exactly this plain size and stored length, else
/// Broken (refused). Not registered: plain, and the stored length must be the registered plain size, else Broken.
pub fn classify_known(first: &[u8], stored_len: u64, plain_len: u64, sealed_in_registry: bool) -> Stored {
    if sealed_in_registry {
        return match SealHeader::parse(first) {
            Some(h) if h.total == plain_len && h.sealed_len() == stored_len => Stored::Sealed(h),
            _ => Stored::Broken,
        };
    }
    if stored_len == plain_len && plain_len > 0 {
        Stored::Plain
    } else {
        Stored::Broken
    }
}

/// The header alone (used by the sealer's own check after it wrote a file). The magic with a bad header is Broken, never read as plain.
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

/// The shared opener's decision (K11.1 ATT-18, used by every reader): the LENGTH decides, never the first bytes of a person's file.
/// A plain file has exactly its registered size, whatever it begins with. A sealed file is 49 header bytes + the plain size + one 16-byte
/// tag per part, and its header must name exactly this plain size. The two lengths can never be equal, so there is no guessing;
/// the key of a sealed file is then found by the key id in its header (database registry, E279 attach_seal_key279).
pub fn stored_kind(first: &[u8], stored_len: u64, plain_len: u64) -> Stored {
    if plain_len == 0 {
        return Stored::Broken;
    }
    if stored_len == plain_len {
        return Stored::Plain;
    }
    match SealHeader::parse(first) {
        Some(h) if h.total == plain_len && h.sealed_len() == stored_len => Stored::Sealed(h),
        _ => Stored::Broken,
    }
}

/// The associated data of a wrapped file key: the key opens only for this company and this file (a key moved to another row fails its tag).
pub fn wrap_aad(org: &str, file_sha256: &str) -> Vec<u8> {
    format!("anexo-filekey-v1|{org}|{file_sha256}").into_bytes()
}

/// A wrapped file key = nonce 12 || AES-256-GCM(file key 32) || tag 16 = 60 bytes.
pub const WRAPPED_BYTES: usize = 12 + 32 + 16;

/// The id of the vault key (never the key): first 16 bytes of SHA-256 over a fixed label and the key, as hex. attroad-key.sh prints the
/// same id so his second copy (his own computer and a USB, D3) can be checked against the engine without the key ever being shown.
pub fn vault_id(vault_key: &[u8; 32]) -> String {
    let mut h = Sha256::new();
    h.update(b"anexo-attach-vault-v1|");
    h.update(vault_key);
    hex(&h.finalize()[..16])
}

/// K11.1 ATT-21: what happens after a sealed part was opened. A failed GCM tag is refused (the bytes never reach a person) and the whole
/// file must still be the registered SHA-256; the reader logs the code.
pub fn open_verdict(tag_ok: bool, whole_sha256_ok: bool) -> Result<(), &'static str> {
    if !tag_ok {
        return Err("tag_failed");
    }
    if !whole_sha256_ok {
        return Err("file_changed");
    }
    Ok(())
}

/// K11.1 ATT-8: the parts road is for EVERY awam package (Basic and Pro included) and every size from 1 byte; the size cap of each
/// package comes from the E201 package facts through the database (ATT-33), never from a number in the engine.
pub fn road_plan_ok(plan: &str) -> bool {
    matches!(plan, "basic" | "pro" | "business" | "business_pro" | "business_premium" | "business_max")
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
        (0..n).map(|i| sha256_hex(format!("part-{i}").as_bytes())).collect()
    }

    #[test]
    fn own_sha256_meets_the_fips_vectors() {
        assert_eq!(sha256_hex(b"abc"), "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad");
        assert_eq!(sha256_hex(b""), "e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855");
        assert_eq!(sha256_hex(b"abcdbcdecdefdefgefghfghighijhijkijkljklmklmnlmnomnopnopq"), "248d6a61d20638b8e5c026930c3e6039a33ce45964ff2167f6ecedd419db06c1");
        let big = vec![b'a'; 1_000_000];
        assert_eq!(sha256_hex(&big), "cdc76e5c9914fb9281a1c7e284d73e67f1809a48a497200e046d39ccc7112cd0");
    }

    #[test]
    fn opener_decides_by_length_and_tag() {
        let h = SealHeader::new(10, [1u8; 8], [2u8; 16]);
        let enc = h.encode();
        assert_eq!(stored_kind(&enc, h.sealed_len(), 10), Stored::Sealed(h.clone()));
        // a plain file of exactly its size is plain even when it begins with the header bytes
        assert_eq!(stored_kind(&enc, 10, 10), Stored::Plain);
        assert_eq!(stored_kind(b"hello", 10, 10), Stored::Plain);
        // any other length, a header for another size, or size 0 is refused
        assert_eq!(stored_kind(&enc, 11, 10), Stored::Broken);
        assert_eq!(stored_kind(&enc, h.sealed_len(), 11), Stored::Broken);
        assert_eq!(stored_kind(b"hello", 0, 0), Stored::Broken);
        assert_eq!(open_verdict(false, true), Err("tag_failed"));
        assert_eq!(open_verdict(true, false), Err("file_changed"));
        assert_eq!(open_verdict(true, true), Ok(()));
        assert_eq!(wrap_aad("o", "s"), b"anexo-filekey-v1|o|s".to_vec());
        assert_eq!(WRAPPED_BYTES, 60);
        let id = vault_id(&[7u8; 32]);
        // the same id attroad-key.sh prints (python hashlib over the same label and key)
        assert_eq!(id, "e5eecffeeaaf385f41e549eaed7d963f");
        assert_ne!(id, vault_id(&[8u8; 32]));
        for p in ["basic", "pro", "business", "business_pro", "business_premium", "business_max"] {
            assert!(road_plan_ok(p), "{p}");
        }
        assert!(!road_plan_ok("") && !road_plan_ok("free") && !road_plan_ok("founder"));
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
        // registry decides: a plain file that happens to begin with the magic is still plain; a registered sealed file must parse
        let mut looks = MAGIC.to_vec();
        looks.extend_from_slice(b" notes of the meeting");
        assert_eq!(classify_known(&looks, looks.len() as u64, looks.len() as u64, false), Stored::Plain);
        assert_eq!(classify_known(&looks, looks.len() as u64, looks.len() as u64, true), Stored::Broken);
        assert_eq!(classify_known(&e, h.sealed_len(), h.total, true), Stored::Sealed(h.clone()));
        assert_eq!(classify_known(&e, h.sealed_len(), h.total + 1, true), Stored::Broken);
        assert_eq!(classify_known(b"abc", 3, 4, false), Stored::Broken);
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
