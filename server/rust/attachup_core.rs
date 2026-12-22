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
