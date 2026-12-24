// photox_core — the pure rules of the awam profile photo vault (SQL E272). std only, so the installer can test it alone with rustc --test.
//   His words 24 Dec 2026 07:00 PKT: "HUB WALA CODE COPY NAHI HUWA HAI PICTURE KE PIXCELS PHAD JATE HAIN ... YEH LEVEL HAI HUB KA LEKIN YEH MAINAY AB MAX KE USER KO DAINA HAI";
//   "FACBOOK JITNI BADI PROMINENT LAGY PHOTO. IS MAIN DESIGNATION ADD KERO".
// The Resolution Hub keeps 512 + 96 px (read for the PATTERN ONLY, nothing imported). Awam goes further: BIG 720 x 720 (a 176 px display on a phone with three pixels per point
// needs about 528 px, so 720 stays sharp with room) and SMALL 192 x 192 (the account button). Both are re-drawn in the browser, so no location or phone detail leaves the device,
// and both are read again HERE as untrusted bytes: the real picture size from the bytes themselves (WebP VP8 / VP8L / VP8X, JPEG SOF), never from what the browser says.

pub const BIG_PX: u32 = 720;
pub const SMALL_PX: u32 = 192;
pub const BIG_MAX: usize = 491_520; // equal to the SQL E272 CHECK
pub const SMALL_MAX: usize = 49_152; // equal to the SQL E272 CHECK
pub const MIN_BYTES: usize = 100;
pub const DESIGNATION_MAX: usize = 60;

pub const PROCS: &[&str] = &[
    "me.photo.put",
    "me.photo.remove",
    "me.photo.get",
    "me.photo.meta",
    "me.photo.team",
    "me.photo.receipt",
    "me.photo.history",
    "me.photo.export",
    "me.designation.set",
    "me.designation.history",
];

pub fn owns_name(p: &str) -> bool {
    PROCS.contains(&p)
}

#[derive(Debug, PartialEq, Eq, Clone, Copy)]
pub enum Refusal {
    BadInput,
    TooBig,
    NotAPicture,
    WrongSize,
}

impl Refusal {
    pub fn code(self) -> &'static str {
        match self {
            Refusal::BadInput => "bad_input",
            Refusal::TooBig => "too_big",
            Refusal::NotAPicture => "not_a_picture",
            Refusal::WrongSize => "wrong_size",
        }
    }
}

/// A request id the browser makes once per save (so a retry never saves twice): 16 to 64 of [A-Za-z0-9_-].
pub fn request_id_ok(s: &str) -> bool {
    (16..=64).contains(&s.len()) && s.bytes().all(|b| b.is_ascii_alphanumeric() || b == b'_' || b == b'-')
}

/// A person id is a lowercase uuid (8-4-4-4-12 hex).
pub fn uuid_ok(s: &str) -> bool {
    let b = s.as_bytes();
    b.len() == 36
        && b.iter().enumerate().all(|(i, c)| match i {
            8 | 13 | 18 | 23 => *c == b'-',
            _ => c.is_ascii_digit() || (b'a'..=b'f').contains(c),
        })
}

/// Standard base64 (with padding) to bytes; anything else = None. Own decoder so the pure rules stay std only.
pub fn b64_decode(s: &str) -> Option<Vec<u8>> {
    let s = s.as_bytes();
    if s.is_empty() || s.len() % 4 != 0 {
        return None;
    }
    fn val(c: u8) -> Option<u32> {
        Some(match c {
            b'A'..=b'Z' => (c - b'A') as u32,
            b'a'..=b'z' => (c - b'a' + 26) as u32,
            b'0'..=b'9' => (c - b'0' + 52) as u32,
            b'+' => 62,
            b'/' => 63,
            _ => return None,
        })
    }
    let mut out = Vec::with_capacity(s.len() / 4 * 3);
    for (ci, chunk) in s.chunks(4).enumerate() {
        let last = ci == s.len() / 4 - 1;
        let pad = chunk.iter().rev().take_while(|c| **c == b'=').count();
        if pad > 2 || (pad > 0 && !last) || chunk[..4 - pad].iter().any(|c| *c == b'=') {
            return None;
        }
        let mut n: u32 = 0;
        for (i, c) in chunk.iter().enumerate() {
            let v = if i >= 4 - pad { 0 } else { val(*c)? };
            n |= v << (18 - 6 * i as u32);
        }
        out.push((n >> 16) as u8);
        if pad < 2 {
            out.push((n >> 8) as u8);
        }
        if pad < 1 {
            out.push(n as u8);
        }
    }
    Some(out)
}

fn le16(b: &[u8], i: usize) -> Option<u32> {
    Some(*b.get(i)? as u32 | (*b.get(i + 1)? as u32) << 8)
}
fn le24(b: &[u8], i: usize) -> Option<u32> {
    Some(le16(b, i)? | (*b.get(i + 2)? as u32) << 16)
}
fn le32(b: &[u8], i: usize) -> Option<u32> {
    Some(le24(b, i)? | (*b.get(i + 3)? as u32) << 24)
}

/// The real size of a picture, read from its own bytes: ("image/webp" | "image/jpeg", width, height). An animated WebP, a broken file or any other format = None.
pub fn picture_size(b: &[u8]) -> Option<(&'static str, u32, u32)> {
    if b.len() >= 30 && &b[0..4] == b"RIFF" && &b[8..12] == b"WEBP" {
        if le32(b, 4)? as usize + 8 != b.len() {
            return None; // the RIFF length must be the real length
        }
        let fourcc = &b[12..16];
        return match fourcc {
            b"VP8 " => {
                // key frame start code 9d 01 2a, then 14-bit width and height
                if b.get(23..26)? != [0x9d, 0x01, 0x2a] {
                    return None;
                }
                Some(("image/webp", le16(b, 26)? & 0x3fff, le16(b, 28)? & 0x3fff))
            }
            b"VP8L" => {
                if *b.get(20)? != 0x2f {
                    return None;
                }
                let bits = le32(b, 21)?;
                Some(("image/webp", (bits & 0x3fff) + 1, ((bits >> 14) & 0x3fff) + 1))
            }
            b"VP8X" => {
                let flags = *b.get(20)?;
                if flags & 0x02 != 0 {
                    return None; // animated
                }
                Some(("image/webp", le24(b, 24)? + 1, le24(b, 27)? + 1))
            }
            _ => None,
        };
    }
    if b.len() >= 4 && b[0] == 0xff && b[1] == 0xd8 && b[2] == 0xff {
        let mut i = 2usize;
        while i + 9 < b.len() {
            if b[i] != 0xff {
                return None;
            }
            let m = b[i + 1];
            if m == 0xff {
                i += 1;
                continue;
            }
            if m == 0xd9 || m == 0xda {
                return None; // end of image or start of scan before any frame header
            }
            let len = ((b[i + 2] as usize) << 8) | b[i + 3] as usize;
            if len < 2 {
                return None;
            }
            if matches!(m, 0xc0 | 0xc1 | 0xc2) {
                let h = ((b[i + 5] as u32) << 8) | b[i + 6] as u32;
                let w = ((b[i + 7] as u32) << 8) | b[i + 8] as u32;
                return Some(("image/jpeg", w, h));
            }
            i += 2 + len;
        }
        return None;
    }
    None
}

/// Both sizes of one save: the stated type, the real sizes, the same format, the byte bounds.
pub fn check_pair(mime: &str, big: &[u8], small: &[u8]) -> Result<(), Refusal> {
    if mime != "image/webp" && mime != "image/jpeg" {
        return Err(Refusal::BadInput);
    }
    if big.len() > BIG_MAX || small.len() > SMALL_MAX {
        return Err(Refusal::TooBig);
    }
    if big.len() < MIN_BYTES || small.len() < MIN_BYTES {
        return Err(Refusal::NotAPicture);
    }
    let (bm, bw, bh) = picture_size(big).ok_or(Refusal::NotAPicture)?;
    let (sm, sw, sh) = picture_size(small).ok_or(Refusal::NotAPicture)?;
    if bm != mime || sm != mime {
        return Err(Refusal::NotAPicture);
    }
    if (bw, bh) != (BIG_PX, BIG_PX) || (sw, sh) != (SMALL_PX, SMALL_PX) {
        return Err(Refusal::WrongSize);
    }
    Ok(())
}

/// The designation, folded exactly like SQL account_designation_clean272: Some("") removes it, None = refused (markup, a control character, more than 60 characters).
pub fn designation_clean(s: &str) -> Option<String> {
    if s.chars().any(|c| c.is_control() || matches!(c, '<' | '>' | '{' | '}' | '`' | '\\')) {
        return None;
    }
    let folded = s.split_whitespace().collect::<Vec<_>>().join(" ");
    if folded.chars().count() > DESIGNATION_MAX {
        return None;
    }
    Some(folded)
}

/// HTTP status for a refusal reason of SQL E272 (a reason not in the list is a server fault, never a success).
pub fn why_status(why: &str) -> u16 {
    match why {
        "bad_input" | "bad_designation" | "wrong_size" | "not_a_picture" => 400,
        "too_big" => 413,
        "idempotency_conflict" => 409,
        "slow_down" => 429,
        "not_scanned" | "scanner_unavailable" => 503,
        "infected" => 422,
        "no_profile" | "not_found" => 404,
        _ => 500,
    }
}

/// Plain words for every refusal (shown as they are; no technology word).
pub fn why_words(why: &str) -> &'static str {
    match why {
        "bad_input" => "That photo could not be read. Please choose it again.",
        "bad_designation" => "Use up to 60 letters for the designation, without < > { } or `.",
        "wrong_size" | "not_a_picture" => "That file is not a photo we can use. Please choose a JPG, PNG or WebP photo.",
        "too_big" => "That photo is too large after cropping. Please zoom in a little and save again.",
        "idempotency_conflict" => "This save was already used for another photo. Please try once more.",
        "slow_down" => "You have changed your photo many times this hour. Please wait a little and try again.",
        "not_scanned" | "scanner_unavailable" => "Photos cannot be checked for safety right now, so nothing was saved. Please try again in a few minutes.",
        "infected" => "This photo was refused because the safety check found something harmful in it.",
        "no_profile" => "Your account is not ready yet. Please sign in again.",
        "not_found" => "That record does not exist.",
        _ => "Something went wrong. Please try again.",
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn webp_vp8(w: u32, h: u32, extra: usize) -> Vec<u8> {
        let mut b = Vec::new();
        b.extend_from_slice(b"RIFF\0\0\0\0WEBPVP8 ");
        b.extend_from_slice(&[0, 0, 0, 0, 0x10, 0x02, 0x00, 0x9d, 0x01, 0x2a]);
        b.extend_from_slice(&(w as u16).to_le_bytes());
        b.extend_from_slice(&(h as u16).to_le_bytes());
        b.extend(std::iter::repeat(7u8).take(extra));
        let n = (b.len() - 8) as u32;
        b[4..8].copy_from_slice(&n.to_le_bytes());
        b
    }

    fn jpeg(w: u16, h: u16, extra: usize) -> Vec<u8> {
        let mut b = vec![0xff, 0xd8, 0xff, 0xe0, 0x00, 0x10];
        b.extend_from_slice(b"JFIF\0\x01\x01\0\0\x01\0\x01\0\0");
        b.extend_from_slice(&[0xff, 0xc0, 0x00, 0x11, 0x08]);
        b.extend_from_slice(&h.to_be_bytes());
        b.extend_from_slice(&w.to_be_bytes());
        b.extend(std::iter::repeat(0u8).take(extra));
        b
    }

    #[test]
    fn sizes_are_read_from_the_bytes() {
        assert_eq!(picture_size(&webp_vp8(720, 720, 200)), Some(("image/webp", 720, 720)));
        assert_eq!(picture_size(&jpeg(192, 192, 200)), Some(("image/jpeg", 192, 192)));
        let mut lying = webp_vp8(720, 720, 200);
        lying.push(0);
        assert_eq!(picture_size(&lying), None, "a RIFF length that lies is refused");
        assert_eq!(picture_size(b"<svg xmlns='http://www.w3.org/2000/svg' onload='x'/>"), None);
        assert_eq!(picture_size(b"GIF89a................................"), None);
        let mut anim = b"RIFF\0\0\0\0WEBPVP8X\x0a\0\0\0\x02\0\0\0\xcf\x02\0\xcf\x02\0".to_vec();
        anim.extend(std::iter::repeat(0u8).take(10));
        let n = (anim.len() - 8) as u32;
        anim[4..8].copy_from_slice(&n.to_le_bytes());
        assert_eq!(picture_size(&anim), None, "an animated WebP is refused");
    }

    #[test]
    fn the_pair_rule() {
        let big = webp_vp8(720, 720, 400);
        let small = webp_vp8(192, 192, 200);
        assert_eq!(check_pair("image/webp", &big, &small), Ok(()));
        assert_eq!(check_pair("image/jpeg", &big, &small), Err(Refusal::NotAPicture), "the label must equal the bytes");
        assert_eq!(check_pair("image/webp", &small, &big), Err(Refusal::WrongSize));
        assert_eq!(check_pair("image/webp", &webp_vp8(512, 512, 400), &small), Err(Refusal::WrongSize), "the Hub's 512 is not enough here");
        assert_eq!(check_pair("image/gif", &big, &small), Err(Refusal::BadInput));
        assert_eq!(check_pair("image/webp", &webp_vp8(720, 720, BIG_MAX), &small), Err(Refusal::TooBig));
        assert_eq!(check_pair("image/jpeg", &jpeg(720, 720, 300), &jpeg(192, 192, 150)), Ok(()));
        assert_eq!(check_pair("image/webp", &big, &jpeg(192, 192, 150)), Err(Refusal::NotAPicture), "both sizes in one format");
    }

    #[test]
    fn base64_and_ids() {
        assert_eq!(b64_decode("aGVsbG8="), Some(b"hello".to_vec()));
        assert_eq!(b64_decode("aGVsbG8h"), Some(b"hello!".to_vec()));
        assert_eq!(b64_decode("aGk="), Some(b"hi".to_vec()));
        assert_eq!(b64_decode("aGk"), None);
        assert_eq!(b64_decode("a=Gk"), None);
        assert_eq!(b64_decode("aG!k"), None);
        assert_eq!(b64_decode(""), None);
        assert!(request_id_ok("req-e272-aaaaaaaaaaaa"));
        assert!(!request_id_ok("short"));
        assert!(!request_id_ok("req e272 aaaaaaaaaaaa"));
        assert!(uuid_ok("e2720000-0000-4000-8000-000000000001"));
        assert!(!uuid_ok("E2720000-0000-4000-8000-000000000001"));
        assert!(!uuid_ok("e2720000-0000-4000-8000-00000000000"));
    }

    #[test]
    fn designation_equals_the_sql_rule() {
        assert_eq!(designation_clean("  Head   of  Finance "), Some("Head of Finance".into()));
        assert_eq!(designation_clean(""), Some("".into()));
        assert_eq!(designation_clean("<b>CEO</b>"), None);
        assert_eq!(designation_clean(&"x".repeat(61)), None);
        assert_eq!(designation_clean("مدیر مالیات"), Some("مدیر مالیات".into()));
        assert_eq!(designation_clean("tab\there"), None);
    }

    #[test]
    fn every_refusal_has_a_status_and_plain_words() {
        for w in ["bad_input", "bad_designation", "wrong_size", "not_a_picture", "too_big", "idempotency_conflict", "slow_down", "not_scanned", "scanner_unavailable", "infected", "no_profile", "not_found"] {
            assert_ne!(why_status(w), 500, "{w}");
            let words = why_words(w);
            for tech in ["ClamAV", "SHA", "SQL", "Rust", "RIFF", "base64", "idempotency"] {
                assert!(!words.contains(tech), "{w}: {words}");
            }
        }
        assert_eq!(why_status("anything else"), 500);
        assert!(owns_name("me.photo.put") && owns_name("me.designation.set") && !owns_name("me.profile.update"));
    }
}
