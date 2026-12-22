// attachup (his 23 Dec 2026 02:18 list "chunked 250 MB upload with ClamAV live status"; 02:5x word: write it). Pure rules, std + sha2.
// A big file is sent in parts of 8 MiB, one part per request; a part that fails is simply sent again (resume), the parts already
// on the server stay. When every part is there the server joins them and hands the whole file to the existing attach pipeline
// (attach_glue::upload: the same cap of the plan, type policy, ClamAV scan, SHA-256, register), so no check is skipped.

use sha2::{Digest, Sha256};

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

/// Chunked upload is for the four Business packages; Basic and Pro keep the single upload road (his word 23 Dec 2026).
pub fn plan_ok(plan: &str) -> bool {
    matches!(plan, "business" | "business_pro" | "business_premium" | "business_max")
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
        assert!(!plan_ok("basic") && !plan_ok("pro") && !plan_ok(""));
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
            return Sha256::digest([]).to_vec();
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
        assert_eq!(mth(&[]).unwrap(), hex(&Sha256::digest([])));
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
