// orghead_core.rs — ORG-S2 (phase BL-AWAM-ORG, 11 Dec 2026): the pure rules of the company head signer and of the witnesses. std only, no I/O, no clock, no secret, no hash function.
// ONE source for THREE users: the awam Rust engine (orghead_glue.rs), the witness program (server/org-witness, by #[path]) and the tests. A message is built in exactly one place,
// so a signer and a witness can never disagree about the bytes they sign.
//
// What is signed (UTF-8 text, every line ends with a newline; every value is checked first, a bad value gives None and nothing is ever signed):
//   HEAD     "anexo-awam-orghead-v1\norg <uuid>\nsize <n>\nroot <64 hex>\nlast <64 hex>\nkid <16 hex>\n"
//            signed by the head signer with Ed25519 AND ML-DSA-65 (FIPS 204, context anexo-awam-orghead-v1). root = the RFC 9162 Merkle root of the company chain with n lines,
//            last = the hash of line n, kid = the id of the signer key pair (first 8 bytes of SHA-256 over the Ed25519 key then the ML-DSA-65 key).
//   COSIG    "anexo-awam-orgcosig-v1\nwitness <name>\ntime <unix seconds>\norigin anexomail.com/org/<uuid>\nsize <n>\nroot <64 hex>\n"
//            signed by a witness with Ed25519 AND ML-DSA-65 (context anexo-awam-orgcosig-v1). It says: at this time I saw this root for this size, and it extends what I saw before.
//            (The idea is C2SP tlog-cosignature: a cosignature covers time, origin, size and root.)
//   SEAL     "anexo-org-seal512-v1|<previous seal or empty>|<org>|<size>|<root>|<last>|<kid>|<ed sig hex>|<pq sig hex>"  hashed with SHA-512 by the database (SQL E225
//            org_head_seal_text225) and re-computed by a witness: a second hash family over every published head, chained.
//   JOURNAL  "anexo-witness-journal-v1|<previous line hash>|<seq>|<unix time>|<kind>|<body>" hashed with SHA-512: the append-only journal of a signer or a witness (a double check outside the database).
// Everything is lowercase hex. Signatures: Ed25519 = 64 bytes = 128 hex, ML-DSA-65 = 3309 bytes = 6618 hex; public keys 32 bytes = 64 hex and 1952 bytes = 3904 hex.

pub const HEAD_CTX: &[u8] = b"anexo-awam-orghead-v1";
pub const COSIG_CTX: &[u8] = b"anexo-awam-orgcosig-v1";
pub const SEAL_TAG: &str = "anexo-org-seal512-v1";
pub const JOURNAL_TAG: &str = "anexo-witness-journal-v1";
pub const ED_SIG_HEX: usize = 128;
pub const PQ_SIG_HEX: usize = 6618;
pub const ED_PUB_HEX: usize = 64;
pub const PQ_PUB_HEX: usize = 3904;
/// A witness time may differ from the server clock by this many seconds (the database enforces the same ten minutes).
pub const MAX_SKEW_S: i64 = 600;
/// The largest chain the signer and the proofs handle in one piece (the same ceiling as SQL E224/E225).
pub const MAX_CHAIN: u64 = 50_000;

pub fn hex_encode(b: &[u8]) -> String {
    const H: &[u8; 16] = b"0123456789abcdef";
    let mut s = String::with_capacity(b.len() * 2);
    for x in b {
        s.push(H[(x >> 4) as usize] as char);
        s.push(H[(x & 15) as usize] as char);
    }
    s
}

/// Lowercase hex only; any other character, an odd length or upper case = None, so a sloppy value can never be signed or compared.
pub fn hex_decode(s: &str) -> Option<Vec<u8>> {
    if s.len() % 2 != 0 || !s.bytes().all(|c| c.is_ascii_digit() || (b'a'..=b'f').contains(&c)) { return None; }
    let b = s.as_bytes();
    let v = |c: u8| if c <= b'9' { c - b'0' } else { c - b'a' + 10 };
    Some((0..b.len() / 2).map(|i| (v(b[2 * i]) << 4) | v(b[2 * i + 1])).collect())
}

pub fn is_hex_len(s: &str, n: usize) -> bool {
    s.len() == n && s.bytes().all(|c| c.is_ascii_digit() || (b'a'..=b'f').contains(&c))
}

/// Lowercase 8-4-4-4-12 uuid.
pub fn is_uuid(s: &str) -> bool {
    let p: Vec<&str> = s.split('-').collect();
    p.len() == 5 && [8, 4, 4, 4, 12].iter().zip(&p).all(|(n, x)| is_hex_len(x, *n))
}

pub fn kid_ok(s: &str) -> bool {
    is_hex_len(s, 16)
}

/// ^[a-z0-9][a-z0-9._:-]{2,79}$ (the same rule as the witness registry in SQL E224).
pub fn witness_name_ok(s: &str) -> bool {
    let b = s.as_bytes();
    b.len() >= 3 && b.len() <= 80 && (b[0].is_ascii_lowercase() || b[0].is_ascii_digit()) && b[1..].iter().all(|c| c.is_ascii_lowercase() || c.is_ascii_digit() || matches!(c, b'.' | b'_' | b':' | b'-'))
}

/// A witness token: "wt1." followed by 64 lowercase hex characters (32 random bytes). Only its SHA-512 is ever stored by the server.
pub fn token_ok(s: &str) -> bool {
    s.strip_prefix("wt1.").is_some_and(|h| is_hex_len(h, 64))
}

/// Constant-time equality for secrets of the same length (a different length is simply false).
pub fn ct_eq(a: &[u8], b: &[u8]) -> bool {
    if a.len() != b.len() { return false; }
    let mut d = 0u8;
    for (x, y) in a.iter().zip(b) { d |= x ^ y; }
    d == 0
}

pub fn origin_of(org: &str) -> String {
    format!("anexomail.com/org/{org}")
}

fn size_ok(size: u64) -> bool {
    (1..=MAX_CHAIN).contains(&size)
}

pub fn head_message(org: &str, size: u64, root: &str, last: &str, kid: &str) -> Option<String> {
    if !is_uuid(org) || !size_ok(size) || !is_hex_len(root, 64) || !is_hex_len(last, 64) || !kid_ok(kid) { return None; }
    Some(format!("anexo-awam-orghead-v1\norg {org}\nsize {size}\nroot {root}\nlast {last}\nkid {kid}\n"))
}

pub fn cosig_message(witness: &str, time: i64, org: &str, size: u64, root: &str) -> Option<String> {
    if !witness_name_ok(witness) || time <= 0 || !is_uuid(org) || !size_ok(size) || !is_hex_len(root, 64) { return None; }
    Some(format!("anexo-awam-orgcosig-v1\nwitness {witness}\ntime {time}\norigin {}\nsize {size}\nroot {root}\n", origin_of(org)))
}

/// The text the SHA-512 head seal covers; byte for byte what SQL E225 org_head_seal_text225 builds.
#[allow(clippy::too_many_arguments)]
pub fn seal_text(prev: Option<&str>, org: &str, size: u64, root: &str, last: &str, kid: &str, ed_sig: &str, pq_sig: &str) -> Option<String> {
    if let Some(p) = prev { if !is_hex_len(p, 128) { return None; } }
    if !is_uuid(org) || !size_ok(size) || !is_hex_len(root, 64) || !is_hex_len(last, 64) || !kid_ok(kid) || !is_hex_len(ed_sig, ED_SIG_HEX) || !is_hex_len(pq_sig, PQ_SIG_HEX) { return None; }
    Some(format!("{SEAL_TAG}|{}|{org}|{size}|{root}|{last}|{kid}|{ed_sig}|{pq_sig}", prev.unwrap_or("")))
}

/// The text of one witness-journal line before it is hashed with SHA-512. `kind` is a short lowercase word; `body` may not contain a line break (a journal line is one line).
pub fn journal_text(prev: Option<&str>, seq: u64, at: i64, kind: &str, body: &str) -> Option<String> {
    if let Some(p) = prev { if !is_hex_len(p, 128) { return None; } }
    if seq == 0 || at < 0 || kind.is_empty() || kind.len() > 40 || !kind.bytes().all(|c| c.is_ascii_lowercase() || c == b'_' || c == b'.') || body.contains('\n') || body.contains('\r') { return None; }
    Some(format!("{JOURNAL_TAG}|{}|{seq}|{at}|{kind}|{body}", prev.unwrap_or("")))
}

/// Does a company need a new head now? Yes when enough lines are unsigned, or the oldest unsigned line is old enough. Nothing unsigned = never.
pub fn due(unsigned_lines: i64, oldest_unsigned_age_s: Option<i64>, min_age_s: i64, max_lines: i64) -> bool {
    unsigned_lines > 0 && (unsigned_lines >= max_lines.max(1) || oldest_unsigned_age_s.is_some_and(|a| a >= min_age_s.max(0)))
}

/// Is a witness time acceptable? The window is symmetrical (a clock a little fast or slow is fine, ten minutes is not).
pub fn within_skew(now: i64, t: i64) -> bool {
    (now - t).abs() <= MAX_SKEW_S
}

/// What a witness does with a new head, given the last (size, root) it saw for the same company. This is the whole witness rule of C2SP in four cases.
#[derive(Debug, PartialEq, Eq, Clone, Copy)]
pub enum Verdict {
    /// Never saw this company: pin it. Nothing to compare, but both signatures must still verify.
    First,
    /// Same size, same root: the server did not hear our cosignature; sign again.
    Resend,
    /// Larger size: sign ONLY after the RFC 9162 consistency proof from the old root to the new root verifies.
    Advance,
    /// Smaller size than we saw: never sign (a log may not shrink).
    Rollback,
    /// Same size, different root: two signed heads for one size = the log owner (or someone with his key) is showing different histories. Never sign; keep both as evidence.
    Equivocation,
}

pub fn witness_decide(prev: Option<(u64, &str)>, size: u64, root: &str) -> Verdict {
    match prev {
        None => Verdict::First,
        Some((ps, pr)) if size < ps => { let _ = pr; Verdict::Rollback }
        Some((ps, pr)) if size == ps => if pr == root { Verdict::Resend } else { Verdict::Equivocation },
        Some(_) => Verdict::Advance,
    }
}

/// Seconds to wait before the next poll: the base interval when all is well, doubling with every failure in a row up to ten minutes.
pub fn poll_delay_s(base_s: u64, failures: u32) -> u64 {
    let b = base_s.clamp(5, 3600);
    b.saturating_mul(1u64 << failures.min(10)).min(600).max(b.min(600))
}

#[cfg(test)]
mod tests {
    use super::*;
    const ORG: &str = "aaaaaaaa-bbbb-cccc-dddd-eeeeeeeeeeee";
    const ROOT: &str = "0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef";
    const LAST: &str = "fedcba9876543210fedcba9876543210fedcba9876543210fedcba9876543210";

    #[test]
    fn hex_is_strict_lowercase_only() {
        assert_eq!(hex_encode(&[0, 15, 16, 255]), "000f10ff");
        assert_eq!(hex_decode("000f10ff"), Some(vec![0, 15, 16, 255]));
        assert_eq!(hex_decode("000F10ff"), None, "upper case");
        assert_eq!(hex_decode("abc"), None, "odd length");
        assert_eq!(hex_decode("zz"), None);
        assert!(is_hex_len("ab", 2) && !is_hex_len("AB", 2) && !is_hex_len("abc", 2));
    }

    #[test]
    fn shapes_of_ids_names_and_tokens() {
        assert!(is_uuid(ORG) && !is_uuid("AAAAAAAA-bbbb-cccc-dddd-eeeeeeeeeeee") && !is_uuid("aaaaaaaabbbbccccddddeeeeeeeeeeee") && !is_uuid(""));
        assert!(kid_ok("0123456789abcdef") && !kid_ok("0123456789abcde") && !kid_ok("0123456789abcdeg"));
        for good in ["witness-a.anexomail.com", "w1", "abc", "u123456.your-storagebox.de", "a_b:c-d.e"] { if good.len() >= 3 { assert!(witness_name_ok(good), "{good}"); } }
        assert!(!witness_name_ok("w1") , "two characters are too short");
        for bad in ["", "-abc", ".abc", "ABC", "a b c", "a/b/c", "abc\n", &"a".repeat(81)] { assert!(!witness_name_ok(bad), "{bad:?}"); }
        let tok = format!("wt1.{}", "ab".repeat(32));
        assert!(token_ok(&tok) && !token_ok(&tok.to_uppercase()) && !token_ok("wt1.abcd") && !token_ok(&format!("wt2.{}", "ab".repeat(32))) && !token_ok(&"ab".repeat(32)));
    }

    #[test]
    fn constant_time_equality() {
        assert!(ct_eq(b"abc", b"abc") && !ct_eq(b"abc", b"abd") && !ct_eq(b"abc", b"abcd") && ct_eq(b"", b""));
    }

    #[test]
    fn head_message_is_exact_and_refuses_bad_values() {
        let m = head_message(ORG, 7, ROOT, LAST, "0011223344556677").unwrap();
        assert_eq!(m, format!("anexo-awam-orghead-v1\norg {ORG}\nsize 7\nroot {ROOT}\nlast {LAST}\nkid 0011223344556677\n"));
        assert!(head_message(ORG, 0, ROOT, LAST, "0011223344556677").is_none(), "size 0");
        assert!(head_message(ORG, MAX_CHAIN + 1, ROOT, LAST, "0011223344556677").is_none(), "size above the ceiling");
        assert!(head_message("not-a-uuid", 7, ROOT, LAST, "0011223344556677").is_none());
        assert!(head_message(ORG, 7, &ROOT.to_uppercase(), LAST, "0011223344556677").is_none(), "upper case root");
        assert!(head_message(ORG, 7, "ab", LAST, "0011223344556677").is_none());
        assert!(head_message(ORG, 7, ROOT, LAST, "xx").is_none());
        // a changed byte anywhere gives different text
        let other = head_message(ORG, 8, ROOT, LAST, "0011223344556677").unwrap();
        assert_ne!(m, other);
    }

    #[test]
    fn cosig_message_is_exact_and_binds_the_witness_the_time_and_the_origin() {
        let m = cosig_message("witness-a.anexomail.com", 1_797_000_000, ORG, 7, ROOT).unwrap();
        assert_eq!(m, format!("anexo-awam-orgcosig-v1\nwitness witness-a.anexomail.com\ntime 1797000000\norigin anexomail.com/org/{ORG}\nsize 7\nroot {ROOT}\n"));
        assert!(cosig_message("witness-a.anexomail.com", 0, ORG, 7, ROOT).is_none(), "time 0");
        assert!(cosig_message("Bad Name", 1, ORG, 7, ROOT).is_none());
        assert_ne!(m, cosig_message("witness-b.anexomail.com", 1_797_000_000, ORG, 7, ROOT).unwrap(), "another witness");
        assert_ne!(m, cosig_message("witness-a.anexomail.com", 1_797_000_001, ORG, 7, ROOT).unwrap(), "another second");
        assert_ne!(head_message(ORG, 7, ROOT, LAST, "0011223344556677").unwrap(), m, "a head text can never pass for a cosignature text");
    }

    #[test]
    fn seal_text_matches_the_sql_layout() {
        let ed = "e1".repeat(64);
        let pq = "f2".repeat(3309);
        let first = seal_text(None, ORG, 1, ROOT, LAST, "0011223344556677", &ed, &pq).unwrap();
        assert_eq!(first, format!("anexo-org-seal512-v1||{ORG}|1|{ROOT}|{LAST}|0011223344556677|{ed}|{pq}"));
        let prev = "ab".repeat(64);
        let second = seal_text(Some(&prev), ORG, 7, ROOT, LAST, "0011223344556677", &ed, &pq).unwrap();
        assert!(second.starts_with(&format!("anexo-org-seal512-v1|{prev}|{ORG}|7|")));
        assert!(seal_text(Some("short"), ORG, 7, ROOT, LAST, "0011223344556677", &ed, &pq).is_none(), "a bad previous seal");
        assert!(seal_text(None, ORG, 7, ROOT, LAST, "0011223344556677", "ab", &pq).is_none(), "a short signature");
    }

    #[test]
    fn journal_text_is_one_line_with_a_chain() {
        let t = journal_text(None, 1, 1_797_000_000, "pinned", "kid=0011").unwrap();
        assert_eq!(t, "anexo-witness-journal-v1||1|1797000000|pinned|kid=0011");
        let prev = "cd".repeat(64);
        assert!(journal_text(Some(&prev), 2, 5, "cosigned", "org=x size=7").unwrap().starts_with("anexo-witness-journal-v1|"));
        assert!(journal_text(None, 0, 1, "pinned", "x").is_none(), "seq 0");
        assert!(journal_text(None, 1, -1, "pinned", "x").is_none(), "negative time");
        assert!(journal_text(None, 1, 1, "Pinned", "x").is_none(), "kind with a capital");
        assert!(journal_text(None, 1, 1, "pinned", "two\nlines").is_none(), "a line break would forge a second line");
        assert!(journal_text(Some("zz"), 2, 1, "pinned", "x").is_none());
    }

    #[test]
    fn when_a_head_is_due() {
        assert!(!due(0, None, 120, 50), "nothing unsigned");
        assert!(!due(3, Some(10), 120, 50), "few and young");
        assert!(due(3, Some(120), 120, 50), "old enough");
        assert!(due(50, Some(1), 120, 50), "enough lines");
        assert!(due(1, Some(500), 0, 50), "min age 0 signs at once");
        assert!(!due(5, None, 120, 50), "no age known and few lines");
    }

    #[test]
    fn the_witness_rule_of_four_cases() {
        assert_eq!(witness_decide(None, 7, ROOT), Verdict::First);
        assert_eq!(witness_decide(Some((7, ROOT)), 7, ROOT), Verdict::Resend);
        assert_eq!(witness_decide(Some((7, ROOT)), 7, LAST), Verdict::Equivocation);
        assert_eq!(witness_decide(Some((7, ROOT)), 9, LAST), Verdict::Advance);
        assert_eq!(witness_decide(Some((7, ROOT)), 3, LAST), Verdict::Rollback);
        assert_eq!(witness_decide(Some((7, ROOT)), 3, ROOT), Verdict::Rollback, "a smaller size is a rollback even with the same root text");
    }

    #[test]
    fn skew_is_symmetric_and_poll_delay_backs_off() {
        assert!(within_skew(1000, 1000) && within_skew(1000, 1600) && within_skew(1600, 1000) && !within_skew(1000, 1601) && !within_skew(1601, 1000));
        assert_eq!(poll_delay_s(30, 0), 30);
        assert_eq!(poll_delay_s(30, 1), 60);
        assert_eq!(poll_delay_s(30, 3), 240);
        assert_eq!(poll_delay_s(30, 10), 600, "capped at ten minutes");
        assert_eq!(poll_delay_s(1, 0), 5, "never faster than 5 seconds");
        assert_eq!(poll_delay_s(100_000, 0), 600, "the base is capped too");
    }
}
