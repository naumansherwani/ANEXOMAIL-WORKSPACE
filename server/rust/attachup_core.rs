// attachup (his 23 Dec 2026 02:18 list "chunked 250 MB upload with ClamAV live status"; 02:5x word: write it). Pure rules, std ONLY (the installer tests this file alone with rustc, so no crate may be used here: SHA-256 is written out below, FIPS 180-4).
// A big file is sent in parts of 8 MiB, one part per request; a part that fails is simply sent again (resume), the parts already
// on the server stay. When every part is there the server joins them and hands the whole file to the existing attach pipeline
// (attach_glue::upload: the same cap of the plan, type policy, ClamAV scan, SHA-256, register), so no check is skipped.

/// SHA-256 (FIPS 180-4), std only. The installer compiles this file alone, so the sha2 crate cannot be used here; the glue keeps using sha2
/// for the streams, and a glue test proves both give the same digest.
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

/// Size of every part except the last (8 MiB).
pub const PART_BYTES: u64 = 8 * 1024 * 1024;
/// Hard ceiling of one chunked file (the plan's own cap, at most 250 MB on Business Max, is checked again by the pipeline).
pub const MAX_TOTAL: u64 = 300_000_000;
/// Parts of one file at most (300 MB / 8 MiB, rounded up).
pub const MAX_PARTS: u64 = 36;
/// Files one person may have half sent at the same time.
pub const MAX_OPEN_UPLOADS: usize = 3;
/// A half sent file older than this is removed.
pub const STALE_SECS: u64 = 24 * 3600;

/// Parallel part streams of one WebTransport session, and the longest header of one stream.
pub const WT_STREAMS: usize = 6;
pub const WT_HEADER_MAX: usize = 8 * 1024;

/// K11.1 ATT-8 (his 25 Dec 2026 05:50 word, replacing the 23 Dec rule): the parts road is for EVERY awam package, Basic and Pro included,
/// and for one-part files too; the single upload is gone. The size of each package comes from the E201 package facts (ATT-33).
pub fn plan_ok(plan: &str) -> bool {
    matches!(plan, "basic" | "pro" | "business" | "business_pro" | "business_premium" | "business_max")
}

/// What the assembled file is for: a mail attachment (the attach pipeline) or appeal evidence (the evidence pipeline, K11.1 ATT-6).
pub fn upload_kind(h: &str) -> Option<&'static str> {
    match h.trim() {
        "" | "attachment" => Some("attachment"),
        "evidence" => Some("evidence"),
        _ => None,
    }
}

pub fn wt_path(path: &str) -> bool {
    path == "/wt/upload" || path.starts_with("/wt/upload?")
}

/// The SHA-256 of one part, when the browser sends it: 64 lowercase hex.
pub fn sha_shape_ok(s: &str) -> bool {
    s.len() == 64 && s.bytes().all(|b| b.is_ascii_digit() || (b'a'..=b'f').contains(&b))
}

pub fn hex(d: &[u8]) -> String {
    d.iter().map(|b| format!("{b:02x}")).collect()
}

/// The upload id the browser makes: exactly 32 lowercase hex characters.
pub fn upload_id_ok(s: &str) -> bool {
    s.len() == 32 && s.bytes().all(|b| b.is_ascii_digit() || (b'a'..=b'f').contains(&b))
}

/// How many parts a file of `total` bytes has.
pub fn parts_for(total: u64) -> u64 {
    if total == 0 {
        0
    } else {
        total.div_ceil(PART_BYTES)
    }
}

/// The exact size part `index` must have (every part 8 MiB, the last one the rest).
pub fn expected_len(index: u64, parts: u64, total: u64) -> Option<u64> {
    if parts == 0 || index >= parts || parts != parts_for(total) {
        return None;
    }
    if index + 1 == parts {
        Some(total - PART_BYTES * (parts - 1))
    } else {
        Some(PART_BYTES)
    }
}

/// The request's numbers are sane: a known id, a total inside the ceiling, the right number of parts, an index inside it.
pub fn request_ok(id: &str, index: u64, parts: u64, total: u64) -> Result<u64, &'static str> {
    if !upload_id_ok(id) {
        return Err("bad_upload_id");
    }
    if total == 0 {
        return Err("empty_file");
    }
    if total > MAX_TOTAL || parts > MAX_PARTS {
        return Err("file_too_large");
    }
    expected_len(index, parts, total).ok_or("bad_part")
}

/// The private folder name of one person under the staging root (a person can never reach another person's parts).
pub fn user_key(uid: &str) -> String {
    let mut h = Sha256::new();
    h.update(b"anexo-attachup-v1|");
    h.update(uid.as_bytes());
    h.finalize().iter().take(8).map(|b| format!("{b:02x}")).collect()
}

/// The file name of one part on disk.
pub fn part_name(index: u64) -> String {
    format!("part-{index:03}")
}

/// The parts that are still missing (the browser sends only these again).
pub fn missing(parts: u64, have: &[u64]) -> Vec<u64> {
    (0..parts).filter(|i| !have.contains(i)).collect()
}

/// The meta line written with the first part; every later part must carry the same numbers and name.
pub fn meta_line(total: u64, parts: u64, name: &str, mime: &str) -> String {
    let clean = |s: &str| s.chars().filter(|c| !c.is_control() && *c != '\t').take(255).collect::<String>();
    format!("{total}\t{parts}\t{}\t{}", clean(name), clean(mime))
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn attachup_rules() {
        assert!(upload_id_ok("0123456789abcdef0123456789abcdef"));
        assert!(!upload_id_ok("0123456789ABCDEF0123456789abcdef"));
        assert!(!upload_id_ok("../etc/passwd"));
        assert!(!upload_id_ok("0123"));
        assert_eq!(parts_for(1), 1);
        assert_eq!(parts_for(PART_BYTES), 1);
        assert_eq!(parts_for(PART_BYTES + 1), 2);
        assert_eq!(parts_for(250_000_000), 30);
        let total = 250_000_000;
        assert_eq!(expected_len(0, 30, total), Some(PART_BYTES));
        assert_eq!(expected_len(29, 30, total), Some(total - PART_BYTES * 29));
        assert_eq!(expected_len(30, 30, total), None);
        assert_eq!(expected_len(0, 31, total), None);
        assert_eq!(request_ok("0123456789abcdef0123456789abcdef", 0, 30, total), Ok(PART_BYTES));
        assert_eq!(request_ok("0123456789abcdef0123456789abcdef", 0, 1, 0), Err("empty_file"));
        assert_eq!(request_ok("0123456789abcdef0123456789abcdef", 0, 38, 310_000_000), Err("file_too_large"));
        assert_eq!(request_ok("bad", 0, 1, 10), Err("bad_upload_id"));
        assert_ne!(user_key("a"), user_key("b"));
        assert_eq!(user_key("a").len(), 16);
        assert_eq!(part_name(7), "part-007");
        assert_eq!(missing(4, &[0, 2]), vec![1, 3]);
        assert_eq!(meta_line(10, 1, "a\tb\nc.pdf", "application/pdf"), "10\t1\tabc.pdf\tapplication/pdf");
    }
}

#[cfg(test)]
mod wt_tests {
    use super::*;

    #[test]
    fn plan_path_and_hash_rules() {
        assert!(plan_ok("business") && plan_ok("business_max") && plan_ok("business_premium") && plan_ok("business_pro"));
        assert!(plan_ok("basic") && plan_ok("pro") && !plan_ok("") && !plan_ok("free"));
        assert_eq!(upload_kind(""), Some("attachment"));
        assert_eq!(upload_kind("evidence"), Some("evidence"));
        assert_eq!(upload_kind("other"), None);
        // a one-part file is a valid upload on the parts road
        assert_eq!(request_ok(&"a".repeat(32), 0, 1, 5), Ok(5));
        assert!(wt_path("/wt/upload") && !wt_path("/wt/rpc") && !wt_path("/wt/uploads"));
        assert!(sha_shape_ok(&"a".repeat(64)) && !sha_shape_ok(&"A".repeat(64)) && !sha_shape_ok("ab"));
        assert_eq!(hex(&[0, 15, 255]), "000fff");
    }
}

// ── E265 manifest (pure): RFC 9162 Merkle root over the part SHA-256 values, the company head text, the signed-head nonce ──
// The same rules as docs/cursor-work/sql/E265_attach_parts_manifest_merkle.sql (attach_mth265, attach_head_text265); a test keeps them equal.

pub const HEAD_PATH: &str = "/receipt/attach.head";

fn unhex(s: &str) -> Option<Vec<u8>> {
    if s.len() % 2 != 0 || !s.bytes().all(|b| b.is_ascii_hexdigit() && !b.is_ascii_uppercase()) {
        return None;
    }
    (0..s.len()).step_by(2).map(|i| u8::from_str_radix(&s[i..i + 2], 16).ok()).collect()
}

/// RFC 9162 MTH: leaf = SHA-256(0x00 || h), node = SHA-256(0x01 || left || right), split at the largest power of two below n.
pub fn mth(leaves: &[String]) -> Option<String> {
    fn node(l: &[Vec<u8>]) -> Vec<u8> {
        let n = l.len();
        if n == 0 {
            return Sha256::digest(b"").to_vec();
        }
        if n == 1 {
            let mut h = Sha256::new();
            h.update([0u8]);
            h.update(&l[0]);
            return h.finalize().to_vec();
        }
        let mut k = 1;
        while k * 2 < n {
            k *= 2;
        }
        let mut h = Sha256::new();
        h.update([1u8]);
        h.update(node(&l[..k]));
        h.update(node(&l[k..]));
        h.finalize().to_vec()
    }
    let raw: Option<Vec<Vec<u8>>> = leaves.iter().map(|x| if sha_shape_ok(x) { unhex(x) } else { None }).collect();
    Some(hex(&node(&raw?)))
}

pub fn sha512_shape_ok(s: &str) -> bool {
    s.len() == 128 && s.bytes().all(|b| b.is_ascii_digit() || (b'a'..=b'f').contains(&b))
}

/// The head text of one company chain (byte for byte the database's attach_head_text265 text).
pub fn head_text(org: &str, size: i64, root: &str, last512: &str) -> String {
    format!("anexo-attach-head-v1|{org}|{size}|{root}|{last512}")
}

pub fn head_nonce(root: &str) -> Option<String> {
    if sha_shape_ok(root) {
        Some(root[..32].to_string())
    } else {
        None
    }
}

/// v1.<key id>.<unix time>.<Ed25519>.<ML-DSA-65> with the sizes ansign writes (E249 / E265 attach_sig_shape265).
pub fn sig_shape_ok(sig: &str) -> bool {
    let p: Vec<&str> = sig.split('.').collect();
    let b64 = |x: &str| !x.is_empty() && x.bytes().all(|b| b.is_ascii_alphanumeric() || b == b'_' || b == b'-');
    p.len() == 5
        && p[0] == "v1"
        && p[1].len() == 16
        && p[1].bytes().all(|b| b.is_ascii_digit() || (b'a'..=b'f').contains(&b))
        && (9..=12).contains(&p[2].len())
        && p[2].bytes().all(|b| b.is_ascii_digit())
        && b64(p[3])
        && (80..=100).contains(&p[3].len())
        && b64(p[4])
        && (4000..=4500).contains(&p[4].len())
}

/// A closed list of failure reasons for the chain line (E265 attach_upload_fail265); anything else is "other".
pub fn fail_reason(code: &str) -> &'static str {
    match code {
        "virus_found" | "infected" | "virus" => "virus",
        "file_too_large" => "too_large",
        "type_blocked" | "blocked_type" => "type_blocked",
        "storage_unavailable" => "storage",
        "upload_mismatch" => "mismatch",
        _ => "other",
    }
}

#[cfg(test)]
mod manifest_tests {
    use super::*;

    #[test]
    fn merkle_root_and_head_rules() {
        let h = |s: &str| hex(&Sha256::digest(s.as_bytes()));
        // the same three part hashes the SQL selftest uses: a single leaf, a pair and an odd count follow RFC 9162
        let one = mth(&[h("p0")]).unwrap();
        let mut x = Sha256::new();
        x.update([0u8]);
        x.update(unhex(&h("p0")).unwrap());
        assert_eq!(one, hex(&x.finalize()));
        let three = mth(&[h("p0"), h("p1"), h("p2")]).unwrap();
        assert_ne!(three, mth(&[h("p0"), h("p2"), h("p1")]).unwrap(), "order matters");
        // the root the SQL attach_mth265 gives for the same three leaves (scratch PostgreSQL 16, 23 Dec 2026): Rust and SQL agree
        assert_eq!(three, "adfc041dcc3c95f02453787450002613d61c869a9298ced53448e24e16ff7a2b");
        assert!(mth(&[h("p0"), "ZZ".into()]).is_none(), "a malformed leaf is refused");
        // FIPS 180-4 vectors for the std-only SHA-256 above (empty, "abc", a two-block message, one million "a" in uneven pieces)
        assert_eq!(hex(&Sha256::digest(b"")), "e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855");
        assert_eq!(hex(&Sha256::digest(b"abc")), "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad");
        assert_eq!(hex(&Sha256::digest(b"abcdbcdecdefdefgefghfghighijhijkijkljklmklmnlmnomnopnopq")), "248d6a61d20638b8e5c026930c3e6039a33ce45964ff2167f6ecedd419db06c1");
        let mut m = Sha256::new();
        let a = vec![b'a'; 1_000_000];
        let mut at = 0;
        for step in [1usize, 63, 64, 65, 1000, 7].iter().cycle() {
            if at >= a.len() {
                break;
            }
            let e = (at + step).min(a.len());
            m.update(&a[at..e]);
            at = e;
        }
        assert_eq!(hex(&m.finalize()), "cdc76e5c9914fb9281a1c7e284d73e67f1809a48a497200e046d39ccc7112cd0");
        assert_eq!(mth(&[]).unwrap(), hex(&Sha256::digest(b"")));
        assert_eq!(head_text("o", 5, "r", "l"), "anexo-attach-head-v1|o|5|r|l");
        assert_eq!(head_nonce(&"a".repeat(64)).unwrap(), "a".repeat(32));
        assert!(head_nonce("ab").is_none());
        assert!(sig_shape_ok(&format!("v1.0123456789abcdef.1797000000.{}.{}", "a".repeat(86), "b".repeat(4412))));
        assert!(!sig_shape_ok("v1.x.1.a.b"));
        assert!(sha512_shape_ok(&"a".repeat(128)) && !sha512_shape_ok(&"a".repeat(64)));
        assert_eq!(fail_reason("virus_found"), "virus");
        assert_eq!(fail_reason("anything"), "other");
    }
}
