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

// ---- The byte roads (P7.1, his 25 Dec 2026 00:44 word: the Lovable fallback is archived only after the conversion is advanced) ----

/// The WebTransport road for one chunk: one QUIC stream per chunk inside one session per upload.
pub const WT_PATH: &str = "/wt/filechunk";
pub const WT_STREAMS: usize = 6;
pub const WT_HEADER_MAX: usize = 8 * 1024;

pub fn wt_path(path: &str) -> bool {
    path == WT_PATH
}

/// The exact length chunk `idx` must have: every chunk is `size` long except the last, which holds the rest.
/// None = the index is outside the file (before, such a chunk was still written to storage and counted in the upload ledger).
pub fn chunk_len(idx: i64, count: i64, size: i64, total: i64) -> Option<i64> {
    if count <= 0 || size <= 0 || total <= 0 || idx < 0 || idx >= count {
        return None;
    }
    if idx < count - 1 {
        return Some(size);
    }
    let last = total - size * (count - 1);
    if last > 0 && last <= size { Some(last) } else { None }
}

/// Only an open upload takes chunks.
pub fn transfer_open(state: &str) -> bool {
    matches!(state, "active" | "paused")
}

/// A chunk is written only while the server still wants it (missing or corrupt). A chunk that is already verified answers "done"
/// without touching storage or the upload ledger (before, sending the same chunk again counted its bytes again).
pub fn wanted(idx: i64, missing: &[i64], corrupt: &[i64]) -> bool {
    missing.contains(&idx) || corrupt.contains(&idx)
}

/// The storage folder comes from the database only; this is a second lock on its shape: <workspace>/<file>/v<n>.
pub fn prefix_ok(p: &str) -> bool {
    let parts: Vec<&str> = p.split('/').collect();
    parts.len() == 3
        && uuid_ok(parts[0])
        && uuid_ok(parts[1])
        && parts[2].len() >= 2
        && parts[2].len() <= 8
        && parts[2].starts_with('v')
        && parts[2][1..].bytes().all(|b| b.is_ascii_digit())
}

/// The media type a download is sent with. A type a browser could run (a page, a picture made of script, script itself) is sent as
/// plain bytes; the download also carries nosniff and a sandbox, so a stored file can never act as a page of this site.
pub fn served_type(stored: &str) -> String {
    let t = content_type(stored);
    let base = t.split(';').next().unwrap_or("").trim().to_ascii_lowercase();
    let active = [
        "text/html", "application/xhtml+xml", "image/svg+xml", "text/xml", "application/xml", "text/javascript",
        "application/javascript", "application/ecmascript", "text/ecmascript", "application/x-javascript", "text/xsl",
        "application/wasm", "multipart/x-mixed-replace",
    ];
    if active.contains(&base.as_str()) { "application/octet-stream".to_string() } else { t }
}

/// RFC 6266 Content-Disposition: an ASCII fallback name and the real name in UTF-8 (filename*), so a name in Urdu, Arabic or Chinese
/// is kept (before, every letter outside ASCII became "_").
pub fn disposition(name: &str) -> String {
    let clean: String = name.chars().filter(|ch| !ch.is_control() && !BIDI.contains(ch) && *ch != '/' && *ch != '\\').collect();
    let clean = clean.trim();
    let clean = if clean.is_empty() || clean == "." || clean == ".." { "file" } else { clean };
    let ascii: String = clean
        .chars()
        .map(|ch| if ch.is_ascii_alphanumeric() || ".-_ ".contains(ch) { ch } else { '_' })
        .collect();
    let mut star = String::new();
    for b in clean.bytes() {
        if b.is_ascii_alphanumeric() || b"!#$&+-.^_`|~".contains(&b) {
            star.push(b as char);
        } else {
            star.push_str(&format!("%{b:02X}"));
        }
    }
    format!("attachment; filename=\"{ascii}\"; filename*=UTF-8''{star}")
}

const BIDI: [char; 11] = [
    '\u{202A}', '\u{202B}', '\u{202C}', '\u{202D}', '\u{202E}', '\u{2066}', '\u{2067}', '\u{2068}', '\u{2069}', '\u{200E}', '\u{200F}',
];

/// A reason code from the database, kept only if it is a plain word (it travels back to the screen as a code, never as text).
pub fn reason_code(s: &str) -> String {
    let t: String = s.chars().take(40).filter(|ch| ch.is_ascii_alphanumeric() || *ch == '_').collect();
    if t.is_empty() { "not_available".to_string() } else { t }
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
        "chunk_bad" => "A part of this file did not arrive correctly. It is being sent again.",
        "chunk_index_bad" => "A part of this file does not belong to this upload.",
        "transfer_closed" => "This upload is already finished or stopped. Please start it again.",
        "too_large" => "This part of the file is too large.",
        "not_found" => "This file could not be found.",
        "not_available" => "This file is not ready to download yet.",
        "blocked" => "This file was blocked by the safety check and cannot be downloaded.",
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

    #[test]
    fn byte_road_rules() {
        assert!(wt_path("/wt/filechunk") && !wt_path("/wt/upload") && !wt_path("/wt/filechunks"));
        let m = 8_388_608;
        assert_eq!(chunk_len(0, 3, m, 2 * m + 5), Some(m));
        assert_eq!(chunk_len(2, 3, m, 2 * m + 5), Some(5), "the last chunk holds the rest");
        assert_eq!(chunk_len(3, 3, m, 2 * m + 5), None, "outside the file");
        assert_eq!(chunk_len(-1, 3, m, 2 * m + 5), None);
        assert_eq!(chunk_len(1, 2, m, 3 * m), None, "a last chunk longer than one chunk is a broken plan");
        assert_eq!(chunk_len(0, 0, m, 0), None);
        assert!(transfer_open("active") && transfer_open("paused") && !transfer_open("complete") && !transfer_open("failed"));
        assert!(wanted(2, &[1, 2], &[]) && wanted(4, &[], &[4]) && !wanted(0, &[1], &[2]));
        let w = "11111111-2222-4333-8444-555555555555";
        assert!(prefix_ok(&format!("{w}/{w}/v3")));
        assert!(!prefix_ok(&format!("{w}/../v3")) && !prefix_ok(&format!("/{w}/{w}/v3")) && !prefix_ok(&format!("{w}/{w}/v3/x")));
        assert!(!prefix_ok(&format!("{w}/{w}/va")));
    }

    #[test]
    fn download_headers_are_safe() {
        assert_eq!(served_type("text/html"), "application/octet-stream");
        assert_eq!(served_type("image/svg+xml"), "application/octet-stream");
        assert_eq!(served_type("Text/HTML; charset=utf-8"), "application/octet-stream");
        assert_eq!(served_type("application/pdf"), "application/pdf");
        assert_eq!(served_type("nonsense"), "application/octet-stream");
        let d = disposition("رپورٹ 2026.pdf");
        assert!(d.starts_with("attachment; filename=\""), "{d}");
        assert!(d.contains("filename*=UTF-8''%D8%B1"), "{d}");
        assert!(!disposition("a\"b.pdf").contains("a\"b"), "a quote never breaks the header");
        assert!(!disposition("x\r\nSet-Cookie: y").contains('\n'));
        assert!(disposition("\u{202E}fdp.exe").contains("fdp.exe") && !disposition("\u{202E}fdp.exe").contains('\u{202E}'));
        assert_eq!(disposition(".."), "attachment; filename=\"file\"; filename*=UTF-8''file");
        assert_eq!(reason_code("blocked"), "blocked");
        assert_eq!(reason_code("x\"; drop"), "xdrop");
        assert_eq!(reason_code(""), "not_available");
    }
}
