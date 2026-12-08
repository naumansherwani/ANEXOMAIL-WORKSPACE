// ANEXOMAIL ADMIN DESK photo.rs (BL-29CC1-D5C part 3f PROFILE PHOTO, SIDE: RESOLUTION HUB, 8 Dec 2026): the doors of the profile photo of every employee.
// Rust + Axum + Tokio. Same sealed router as every Desk door (Rule 52: the kernel MAC, the RFC 9421 hybrid signature and the RFC 9530 Content-Digest over the bytes are checked by signed::guard before any of this runs, over HTTP/3 only) + a live Desk session + DBSC.
// The BROWSER shrinks the picture (square crop, 512 and 96 px, EXIF and location gone, WebP or JPEG); this file checks it AGAIN as untrusted input (OWASP File Upload Cheat Sheet): the format magic bytes, the RIFF length, the picture header size (exactly 512 x 512 and 96 x 96, no animation), the byte sizes, then the virus scanner
// (ClamAV clamd INSTREAM, same code as the mail door; FAIL CLOSED: no scanner answer = no photo), then SQL AD74 checks the bytes against the SHA-256 and stores them under a random id (never a name). A picture is only ever handed out through the signed doors below: there is no public photo address.
// Doors: POST /desk/v1/photo/put | remove | get | meta. The app role has no table right; only the SECURITY DEFINER doors of AD74. Desk-only: no founder or awam code.
use crate::bridge::owner;
use crate::door::{lit, rows};
use axum::{body::Bytes, http::{header, HeaderMap, StatusCode}, response::{IntoResponse, Response}};
use base64::{engine::general_purpose::STANDARD as B64, Engine};
use serde::Deserialize;
use sha2::{Digest, Sha256};

pub const BIG_PX: u32 = 512;
pub const SMALL_PX: u32 = 96;
pub const BIG_MAX: usize = 262_144;
pub const SMALL_MAX: usize = 32_768;
pub const MIN_BYTES: usize = 100;

fn out(status: StatusCode, body: String) -> Response { (status, [(header::CONTENT_TYPE, "application/json"), (header::CACHE_CONTROL, "no-store"), (header::HeaderName::from_static("x-content-type-options"), "nosniff")], body).into_response() }
fn err(status: StatusCode, e: &str) -> Response { out(status, serde_json::json!({"error": e}).to_string()) }
fn unavailable() -> Response { err(StatusCode::SERVICE_UNAVAILABLE, "data_unavailable") }
fn valid_request_id(s: &str) -> bool { (16..=64).contains(&s.len()) && s.bytes().all(|b| b.is_ascii_alphanumeric() || b == b'_' || b == b'-') }
fn uuid_ok(s: &str) -> bool { s.len() == 36 && s.bytes().all(|b| b.is_ascii_hexdigit() || b == b'-') }
fn hex(b: &[u8]) -> String { b.iter().map(|x| format!("{x:02x}")).collect() }

/// The picture header size of a WebP (VP8, VP8L, VP8X) or a JPEG (SOF0/1/2), read by hand from the bytes: (mime, width, height). None = not a picture of a format we accept, or animated, or a broken header.
pub fn picture_size(b: &[u8]) -> Option<(&'static str, u32, u32)> {
    if b.len() >= 30 && &b[0..4] == b"RIFF" && &b[8..12] == b"WEBP" {
        let riff = u32::from_le_bytes([b[4], b[5], b[6], b[7]]) as usize;
        if riff + 8 != b.len() { return None; }
        let le24 = |i: usize| (b[i] as u32) | ((b[i + 1] as u32) << 8) | ((b[i + 2] as u32) << 16);
        return match &b[12..16] {
            b"VP8 " => { if b[23..26] != [0x9d, 0x01, 0x2a] { return None; } Some(("image/webp", (u16::from_le_bytes([b[26], b[27]]) & 0x3fff) as u32, (u16::from_le_bytes([b[28], b[29]]) & 0x3fff) as u32)) }
            b"VP8L" => { if b[20] != 0x2f { return None; } let v = u32::from_le_bytes([b[21], b[22], b[23], b[24]]); Some(("image/webp", (v & 0x3fff) + 1, ((v >> 14) & 0x3fff) + 1)) }
            b"VP8X" => { if b[20] & 0x02 != 0 { return None; } Some(("image/webp", le24(24) + 1, le24(27) + 1)) }   // bit 1 = animation: refused
            _ => None,
        };
    }
    if b.len() >= 12 && b[0..3] == [0xff, 0xd8, 0xff] {
        let mut i = 2usize;
        while i + 4 <= b.len() {
            if b[i] != 0xff { return None; }
            let m = b[i + 1];
            if m == 0xff { i += 1; continue; }
            if (0xd0..=0xd9).contains(&m) || m == 0x01 { i += 2; continue; }
            let len = u16::from_be_bytes([b[i + 2], b[i + 3]]) as usize;
            if len < 2 { return None; }
            if matches!(m, 0xc0 | 0xc1 | 0xc2) { if i + 9 > b.len() { return None; } return Some(("image/jpeg", u16::from_be_bytes([b[i + 7], b[i + 8]]) as u32, u16::from_be_bytes([b[i + 5], b[i + 6]]) as u32)); }
            i += 2 + len;
        }
    }
    None
}

#[derive(Debug, PartialEq)] pub enum Refusal { BadInput, TooBig, NotAPicture, WrongSize }
impl Refusal { fn word(&self) -> &'static str { match self { Refusal::BadInput => "bad_input", Refusal::TooBig => "too_big", Refusal::NotAPicture => "not_a_picture", Refusal::WrongSize => "wrong_size" } } }

/// The whole shape check of an upload (no database, no scanner): both pictures decode, same format, exactly the two sizes, inside the byte bounds.
pub fn check_pair(mime: &str, big: &[u8], small: &[u8]) -> Result<(), Refusal> {
    if !matches!(mime, "image/webp" | "image/jpeg") { return Err(Refusal::BadInput); }
    if big.len() < MIN_BYTES || small.len() < MIN_BYTES { return Err(Refusal::NotAPicture); }
    if big.len() > BIG_MAX || small.len() > SMALL_MAX { return Err(Refusal::TooBig); }
    let (Some((m1, w1, ht1)), Some((m2, w2, ht2))) = (picture_size(big), picture_size(small)) else { return Err(Refusal::NotAPicture) };
    if m1 != mime || m2 != mime { return Err(Refusal::NotAPicture); }
    if (w1, ht1) != (BIG_PX, BIG_PX) || (w2, ht2) != (SMALL_PX, SMALL_PX) { return Err(Refusal::WrongSize); }
    Ok(())
}

#[derive(Deserialize)] #[serde(deny_unknown_fields)] struct PutIn { request_id: String, mime: String, big_b64: String, small_b64: String }
#[derive(Deserialize)] #[serde(deny_unknown_fields)] struct RemoveIn { request_id: String }
#[derive(Deserialize)] #[serde(deny_unknown_fields)] struct GetIn { owner: String, size: String }

/// One answer of a SQL door: NULL = not allowed (403), a "why" = the database said no (400 / 422 / 429 / 409), else 200 with the JSON.
async fn ask(c: &tokio_postgres::Client, sql: String, what: &str) -> Response {
    match tokio::time::timeout(std::time::Duration::from_secs(8), rows(c, &sql)).await {
        Ok(Ok(v)) => match v.first().and_then(|r| r.get(0)) {
            None => err(StatusCode::FORBIDDEN, "not_allowed"),
            Some(j) => {
                let st = match serde_json::from_str::<serde_json::Value>(j).ok().and_then(|x| x.get("why").and_then(|w| w.as_str().map(str::to_string))) {
                    None => StatusCode::OK,
                    Some(w) => match w.as_str() { "bad_input" => StatusCode::BAD_REQUEST, "slow_down" => StatusCode::TOO_MANY_REQUESTS, "idempotency_conflict" | "digest_mismatch" | "not_a_picture" | "too_big" | "not_scanned" => StatusCode::UNPROCESSABLE_ENTITY, _ => StatusCode::CONFLICT },
                };
                out(st, j.to_string())
            }
        },
        Ok(Err(e)) => { eprintln!("desk photo {what}: db: {e}"); unavailable() }
        Err(_) => unavailable(),
    }
}

/// POST /desk/v1/photo/put {request_id, mime, big_b64, small_b64}.
pub async fn put(h: HeaderMap, body: Bytes) -> Response {
    let (c, o) = match owner(&h).await { Ok(x) => x, Err(r) => return r };
    if body.len() > 500_000 { return err(StatusCode::PAYLOAD_TOO_LARGE, "too_large"); }
    let Ok(b) = serde_json::from_slice::<PutIn>(&body) else { return err(StatusCode::BAD_REQUEST, "bad_body") };
    if !valid_request_id(&b.request_id) { return err(StatusCode::BAD_REQUEST, "bad_body"); }
    let (Ok(big), Ok(small)) = (B64.decode(b.big_b64.as_bytes()), B64.decode(b.small_b64.as_bytes())) else { return err(StatusCode::BAD_REQUEST, "bad_body") };
    if let Err(r) = check_pair(&b.mime, &big, &small) { return err(if r == Refusal::TooBig { StatusCode::PAYLOAD_TOO_LARGE } else { StatusCode::UNPROCESSABLE_ENTITY }, r.word()); }
    // the virus scan, fail closed: no answer from the scanner = no photo
    let addr = std::env::var("DESK_CLAMD").unwrap_or_else(|_| "127.0.0.1:3310".into());
    let mut clean = true;
    for pic in [&big, &small] {
        match crate::lmtp::clamd_scan(&addr, pic).await {
            Ok(crate::lmtp::Scan::Clean) => {}
            Ok(crate::lmtp::Scan::Infected) => { clean = false; }
            Err(e) => { eprintln!("desk photo: scanner: {e}"); return err(StatusCode::SERVICE_UNAVAILABLE, "scanner_unavailable"); }
        }
    }
    let scanned = if clean { "'clamav_clean'" } else { "NULL" };
    let (bs, ss) = (Sha256::digest(&big), Sha256::digest(&small));
    let r = ask(&c, format!("select desk.fadm_photo_put('{o}'::uuid, {}, {}, '\\x{}'::bytea, '\\x{}'::bytea, '\\x{}'::bytea, '\\x{}'::bytea, {scanned})::text", lit(&b.request_id), lit(&b.mime), hex(&big), hex(&small), hex(&bs), hex(&ss)), "put").await;
    r
}
/// POST /desk/v1/photo/remove {request_id}.
pub async fn remove(h: HeaderMap, body: Bytes) -> Response {
    let (c, o) = match owner(&h).await { Ok(x) => x, Err(r) => return r };
    if body.len() > 256 { return err(StatusCode::PAYLOAD_TOO_LARGE, "too_large"); }
    let Ok(b) = serde_json::from_slice::<RemoveIn>(&body) else { return err(StatusCode::BAD_REQUEST, "bad_body") };
    if !valid_request_id(&b.request_id) { return err(StatusCode::BAD_REQUEST, "bad_body"); }
    ask(&c, format!("select desk.fadm_photo_remove('{o}'::uuid, {})::text", lit(&b.request_id)), "remove").await
}
/// POST /desk/v1/photo/get {owner, size: small | big}: a colleague's current picture as base64 with its SHA-256 (the kernel checks it).
pub async fn get(h: HeaderMap, body: Bytes) -> Response {
    let (c, o) = match owner(&h).await { Ok(x) => x, Err(r) => return r };
    if body.len() > 256 { return err(StatusCode::PAYLOAD_TOO_LARGE, "too_large"); }
    let Ok(b) = serde_json::from_slice::<GetIn>(&body) else { return err(StatusCode::BAD_REQUEST, "bad_body") };
    if !uuid_ok(&b.owner) || !matches!(b.size.as_str(), "small" | "big") { return err(StatusCode::BAD_REQUEST, "bad_body"); }
    ask(&c, format!("select desk.fadm_photo_get('{o}'::uuid, {}::uuid, {})::text", lit(&b.owner), lit(&b.size)), "get").await
}
/// The SAME answer as POST /desk/v1/photo/get, for the WebTransport photo stream (wt::photo_session): the session token is looked up on every request, the database decides who may see whom.
/// Ok = the JSON text of desk.fadm_photo_get, Err = the HTTP-style status of a refusal.
pub async fn wt_get(token: &str, of: &str, size: &str) -> Result<String, u16> {
    if !uuid_ok(of) || !matches!(size, "small" | "big") { return Err(400); }
    let mut h = HeaderMap::new();
    h.insert(header::AUTHORIZATION, format!("Bearer {token}").parse().map_err(|_| 401u16)?);
    let (c, o) = match owner(&h).await { Ok(x) => x, Err(r) => return Err(r.status().as_u16()) };
    match tokio::time::timeout(std::time::Duration::from_secs(8), rows(&c, &format!("select desk.fadm_photo_get('{o}'::uuid, {}::uuid, {})::text", lit(of), lit(size)))).await {
        Ok(Ok(v)) => v.first().and_then(|r| r.get(0)).map(str::to_string).ok_or(403),
        _ => Err(503),
    }
}
/// POST /desk/v1/photo/meta {}: who has a photo and which version (no picture bytes).
pub async fn meta(h: HeaderMap, body: Bytes) -> Response {
    let (c, o) = match owner(&h).await { Ok(x) => x, Err(r) => return r };
    if body.len() > 64 { return err(StatusCode::PAYLOAD_TOO_LARGE, "too_large"); }
    ask(&c, format!("select desk.fadm_photo_meta('{o}'::uuid)::text"), "meta").await
}

#[cfg(test)]
mod tests {
    use super::*;
    fn vp8l(w: u32, h: u32, total: usize) -> Vec<u8> {
        let mut v = b"RIFF".to_vec(); v.extend_from_slice(&((total - 8) as u32).to_le_bytes()); v.extend_from_slice(b"WEBPVP8L"); v.extend_from_slice(&((total - 20) as u32).to_le_bytes());
        v.push(0x2f); let bits = (w - 1) | ((h - 1) << 14); v.extend_from_slice(&bits.to_le_bytes()); v.resize(total, 7); v
    }
    fn vp8x(w: u32, h: u32, anim: bool, total: usize) -> Vec<u8> {
        let mut v = b"RIFF".to_vec(); v.extend_from_slice(&((total - 8) as u32).to_le_bytes()); v.extend_from_slice(b"WEBPVP8X"); v.extend_from_slice(&10u32.to_le_bytes());
        v.push(if anim { 0x02 } else { 0 }); v.extend_from_slice(&[0, 0, 0]); v.extend_from_slice(&(w - 1).to_le_bytes()[..3]); v.extend_from_slice(&(h - 1).to_le_bytes()[..3]); v.resize(total, 7); v
    }
    fn vp8(w: u16, h: u16, total: usize) -> Vec<u8> {
        let mut v = b"RIFF".to_vec(); v.extend_from_slice(&((total - 8) as u32).to_le_bytes()); v.extend_from_slice(b"WEBPVP8 "); v.extend_from_slice(&((total - 20) as u32).to_le_bytes());
        v.extend_from_slice(&[0x10, 0x02, 0x00, 0x9d, 0x01, 0x2a]); v.extend_from_slice(&w.to_le_bytes()); v.extend_from_slice(&h.to_le_bytes()); v.resize(total, 7); v
    }
    fn jpeg(w: u16, h: u16, total: usize) -> Vec<u8> {
        let mut v = vec![0xff, 0xd8, 0xff, 0xe0, 0x00, 0x10]; v.extend_from_slice(b"JFIF\0\x01\x01\0\0\x01\0\x01\0\0"); // APP0, 16 bytes
        v.extend_from_slice(&[0xff, 0xc0, 0x00, 0x11, 0x08]); v.extend_from_slice(&h.to_be_bytes()); v.extend_from_slice(&w.to_be_bytes()); v.extend_from_slice(&[3, 1, 0x22, 0, 2, 0x11, 1, 3, 0x11, 1]); v.resize(total, 7); v
    }
    #[test] fn webp_sizes_are_read_by_hand() {
        assert_eq!(picture_size(&vp8l(512, 512, 400)), Some(("image/webp", 512, 512)));
        assert_eq!(picture_size(&vp8x(96, 96, false, 300)), Some(("image/webp", 96, 96)));
        assert_eq!(picture_size(&vp8(512, 512, 400)), Some(("image/webp", 512, 512)));
        assert_eq!(picture_size(&vp8x(96, 96, true, 300)), None);                  // animated: refused
        let mut bad = vp8l(512, 512, 400); bad[4] = bad[4].wrapping_add(1); assert_eq!(picture_size(&bad), None);   // RIFF length lies
    }
    #[test] fn jpeg_sizes_are_read_by_hand() { assert_eq!(picture_size(&jpeg(512, 512, 400)), Some(("image/jpeg", 512, 512))); assert_eq!(picture_size(&jpeg(96, 96, 300)), Some(("image/jpeg", 96, 96))); }
    #[test] fn not_pictures_are_refused() {
        assert_eq!(picture_size(b"MZ\x90\0this is an exe, not a picture at all, long enough to pass any length test"), None);
        assert_eq!(picture_size(b"GIF89a....................................."), None);
        assert_eq!(picture_size(&[]), None); assert_eq!(picture_size(b"RIFF"), None);
        assert_eq!(picture_size(b"<svg xmlns='http://www.w3.org/2000/svg'><script>alert(1)</script></svg>"), None);   // SVG is never accepted
    }
    #[test] fn the_pair_check_is_strict() {
        assert_eq!(check_pair("image/webp", &vp8l(512, 512, 400), &vp8l(96, 96, 300)), Ok(()));
        assert_eq!(check_pair("image/jpeg", &jpeg(512, 512, 400), &jpeg(96, 96, 300)), Ok(()));
        assert_eq!(check_pair("image/jpeg", &vp8l(512, 512, 400), &vp8l(96, 96, 300)), Err(Refusal::NotAPicture));   // the label lies
        assert_eq!(check_pair("image/gif", &vp8l(512, 512, 400), &vp8l(96, 96, 300)), Err(Refusal::BadInput));
        assert_eq!(check_pair("image/webp", &vp8l(500, 512, 400), &vp8l(96, 96, 300)), Err(Refusal::WrongSize));
        assert_eq!(check_pair("image/webp", &vp8l(512, 512, 400), &vp8l(96, 95, 300)), Err(Refusal::WrongSize));
        assert_eq!(check_pair("image/webp", &vp8l(512, 512, BIG_MAX + 1), &vp8l(96, 96, 300)), Err(Refusal::TooBig));
        assert_eq!(check_pair("image/webp", &vp8l(512, 512, 400), &vp8l(96, 96, SMALL_MAX + 1)), Err(Refusal::TooBig));
        assert_eq!(check_pair("image/webp", &[1, 2, 3], &vp8l(96, 96, 300)), Err(Refusal::NotAPicture));
        assert_eq!(check_pair("image/webp", &vp8l(512, 512, 400), &vp8x(96, 96, true, 300)), Err(Refusal::NotAPicture));
    }
    #[test] fn bodies_are_closed_and_ids_are_checked() {
        assert!(serde_json::from_str::<PutIn>(r#"{"request_id":"req-aaaaaaaaaaaaaaaa","mime":"image/webp","big_b64":"AA==","small_b64":"AA==","owner":"x"}"#).is_err());
        assert!(serde_json::from_str::<PutIn>(r#"{"request_id":"req-aaaaaaaaaaaaaaaa","mime":"image/webp","big_b64":"AA==","small_b64":"AA=="}"#).is_ok());
        assert!(serde_json::from_str::<GetIn>(r#"{"owner":"x","size":"small","extra":1}"#).is_err());
        assert!(valid_request_id("req-aaaaaaaaaaaaaaaa")); assert!(!valid_request_id("short")); assert!(!valid_request_id("req aaaaaaaaaaaaaaaaaa"));
        assert!(uuid_ok("123e4567-e89b-12d3-a456-426614174000")); assert!(!uuid_ok("123e4567"));
    }
    #[test] fn sha_hex_matches() { assert_eq!(hex(&Sha256::digest(b"abc")), "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad"); }
}
