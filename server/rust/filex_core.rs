// filex_core — P7.1 (P7 wave D), the file engine doors, pure rules (std only, no I/O).
// His word (25 Dec 2026 00:27 PKT): "P7.1 SHURU KERO CODES ... ONE GO MAIN P7.1 KO GREEN KERO. LOOPHOLE AUTO FIX KERO."
// Spec: lovable-gold/awam/server/routes/files.ts (frozen, 11 routes). The old Rust arms in main.rs passed every input straight into the
// database (an empty id gave HTTP 500 with the raw PostgreSQL text), had no upper bound on chunk_size and no shape check on names, hashes
// or ids. These rules are the one place that decides what may reach SQL; filex_glue.rs owns the procedures before the old arms.

/// The ten JSON doors this module owns (the two byte roads /file/chunk and /file/download stay in main.rs; they already check their input).
pub const PROCS: [&str; 10] = [
    "file.state",
    "file.begin",
    "file.transfer.state",
    "file.transfer.mark",
    "file.commit",
    "file.versions",
    "file.truth",
    "file.evidence",
    "file.safety.state",
    "file.download.ack",
];

pub fn owns_name(proc: &str) -> bool {
    PROCS.contains(&proc)
}

/// Lowercase canonical UUID, 36 characters, hyphens in the RFC 9562 places.
pub fn uuid_ok(s: &str) -> bool {
    let b = s.as_bytes();
    if b.len() != 36 {
        return false;
    }
    b.iter().enumerate().all(|(i, &c)| match i {
        8 | 13 | 18 | 23 => c == b'-',
        _ => c.is_ascii_hexdigit() && !c.is_ascii_uppercase(),
    })
}

/// SHA-256 as 64 lowercase hex characters.
pub fn sha256_ok(s: &str) -> bool {
    s.len() == 64 && s.bytes().all(|c| c.is_ascii_digit() || (b'a'..=b'f').contains(&c))
}

/// A file name: 1..=255 characters, no control character, no path separator, never "." or "..",
/// no bidirectional override characters (a name like "invoice\u{202E}fdp.exe" would show as "invoice.exe.pdf").
pub fn name_ok(s: &str) -> bool {
    let n = s.chars().count();
    if n == 0 || n > 255 || s == "." || s == ".." || s.trim().is_empty() {
        return false;
    }
    !s.chars().any(|c| {
        c.is_control() || c == '/' || c == '\\' || matches!(c, '\u{202A}'..='\u{202E}' | '\u{2066}'..='\u{2069}' | '\u{200E}' | '\u{200F}')
    })
}

/// A media type "type/subtype" (RFC 6838: token characters, each part at most 127), at most 255 bytes; anything else becomes application/octet-stream.
pub fn content_type(s: &str) -> String {
    let s = s.trim().to_ascii_lowercase();
    let tok = |p: &str| !p.is_empty() && p.len() <= 127 && p.bytes().all(|c| c.is_ascii_alphanumeric() || b"!#$&^_.+-".contains(&c));
    match s.split_once('/') {
        Some((a, b)) if s.len() <= 255 && tok(a) && tok(b) => s,
        _ => "application/octet-stream".to_string(),
    }
}

pub const CHUNK_MIN: i64 = 1_048_576; // 1 MiB, the SQL floor
pub const CHUNK_MAX: i64 = 16_777_216; // 16 MiB, the body limit of the chunk road
pub const CHUNK_DEFAULT: i64 = 8_388_608;
/// The largest file any package allows is 10 GiB (Business Max, E201); 1 TiB is the outer sanity bound, the database decides the real cap.
pub const BYTES_MAX: i64 = 1_099_511_627_776;

pub fn chunk_size(v: Option<i64>) -> i64 {
    v.unwrap_or(CHUNK_DEFAULT).clamp(CHUNK_MIN, CHUNK_MAX)
}

pub fn bytes_ok(v: Option<i64>) -> Option<i64> {
    match v {
        Some(b) if (0..=BYTES_MAX).contains(&b) => Some(b),
        _ => None,
    }
}

/// The transfer states the SQL door accepts (phase13_15 file_transfer_mark).
pub fn mark_state_ok(s: &str) -> bool {
    matches!(s, "active" | "paused" | "failed")
}

/// A short word (device name, transport, evidence state): 1..=64 printable ASCII without spaces at the ends; else the given default.
pub fn word(s: &str, default: &str) -> String {
    let t = s.trim();
    if !t.is_empty() && t.len() <= 64 && t.bytes().all(|c| (0x21..=0x7e).contains(&c) || c == b' ') {
        t.to_string()
    } else {
        default.to_string()
    }
}

/// The error text of a failed mark is kept short and plain (no line break reaches the database).
pub fn error_text(s: Option<&str>) -> Option<String> {
    let t: String = s?.chars().filter(|c| !c.is_control()).take(240).collect();
    let t = t.trim().to_string();
    if t.is_empty() { None } else { Some(t) }
}

/// Plain words for every refusal; never a database message, never a technology word.
pub fn words(code: &str) -> &'static str {
    match code {
        "unauthorized" => "Please sign in again.",
        "not_in_plan" => "File sharing is not part of your plan.",
        "transfer_id_required" => "This upload could not be found. Please start it again.",
        "file_id_required" => "This file could not be found.",
        "version_id_required" => "This version of the file could not be found.",
        "conversation_id_bad" => "This conversation could not be found.",
        "name_bad" => "The file name is not allowed. Please rename the file and try again.",
        "bytes_bad" => "The file size could not be read.",
        "sha256_bad" => "The file check value is not valid.",
        "state_bad" => "This upload state is not known.",
        "detail_too_large" => "The upload note is too long.",
        "not_ready" => "File sharing is not ready yet. Please try again in a minute.",
        _ => "Files could not be reached right now. Please try again.",
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn uuid_shape_is_strict() {
        assert!(uuid_ok("00000000-0000-4000-8000-000000000000"));
        assert!(!uuid_ok(""));
        assert!(!uuid_ok("00000000-0000-4000-8000-00000000000"));
        assert!(!uuid_ok("00000000-0000-4000-8000-00000000000G"));
        assert!(!uuid_ok("00000000-0000-4000-8000-00000000000A"), "uppercase is refused, one canonical form only");
        assert!(!uuid_ok("00000000x0000-4000-8000-000000000000"));
        assert!(!uuid_ok("' or 1=1 --                         "));
    }

    #[test]
    fn names_hashes_and_types() {
        assert!(name_ok("report 2026.pdf") && name_ok("صورة.png"));
        assert!(!name_ok("") && !name_ok(".") && !name_ok("..") && !name_ok("   "));
        assert!(!name_ok("a/b.pdf") && !name_ok("a\\b.pdf") && !name_ok("a\nb") && !name_ok("invoice\u{202E}fdp.exe"));
        assert!(!name_ok(&"x".repeat(256)) && name_ok(&"x".repeat(255)));
        assert!(sha256_ok(&"a".repeat(64)) && !sha256_ok(&"A".repeat(64)) && !sha256_ok(&"a".repeat(63)));
        assert_eq!(content_type("image/PNG"), "image/png");
        assert_eq!(content_type("text/html; charset=utf-8"), "application/octet-stream");
        assert_eq!(content_type("nonsense"), "application/octet-stream");
        let pptx = "application/vnd.openxmlformats-officedocument.presentationml.presentation";
        assert_eq!(content_type(pptx), pptx, "a long real Office type keeps its name");
    }

    #[test]
    fn sizes_are_bounded() {
        assert_eq!(chunk_size(None), CHUNK_DEFAULT);
        assert_eq!(chunk_size(Some(1)), CHUNK_MIN);
        assert_eq!(chunk_size(Some(10_737_418_240)), CHUNK_MAX, "a 10 GB chunk can never be asked for");
        assert_eq!(bytes_ok(Some(-1)), None);
        assert_eq!(bytes_ok(Some(BYTES_MAX + 1)), None);
        assert_eq!(bytes_ok(Some(0)), Some(0));
    }

    #[test]
    fn closed_lists_and_words() {
        assert!(mark_state_ok("paused") && !mark_state_ok("ready") && !mark_state_ok(""));
        assert_eq!(word("", "rust"), "rust");
        assert_eq!(word("a\nb", "rust"), "rust");
        assert_eq!(word("Chrome on Windows", "x"), "Chrome on Windows");
        assert_eq!(error_text(Some("bad\nline")).as_deref(), Some("badline"));
        assert_eq!(error_text(Some("  ")), None);
        for c in ["unauthorized", "not_in_plan", "name_bad", "x"] {
            let w = words(c);
            assert!(!w.contains("SQL") && !w.contains("Rust") && !w.contains("Postgre") && !w.contains("HTTP"));
        }
        assert_eq!(PROCS.len(), 10);
        assert!(owns_name("file.versions") && !owns_name("file.context.card") && !owns_name("file."));
    }
}
