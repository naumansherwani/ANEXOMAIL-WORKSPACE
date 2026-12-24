// ============================================================================
// dbscx_glue.rs — DEVICE BOUND SESSIONS on the awam site: the two doors and the offer on a sign-in answer (P7-AUTH AW-SIGNIN, sub-phase T7, 14 Dec 2026).
//
//   offer(resp, token)   a sign-in answer gets   Secure-Session-Registration   (only while AWAM_DBSC is observe or enforce)
//   dbsc.start           the browser's first proof: ES256 over the challenge with the device key  -> the key is bound to the sign-in session (SQL E239, FIRST KEY WINS),
//                        the server signs a RECEIPT of the binding with Ed25519 AND ML-DSA-65 (the answer keys) and stores it on the ledger
//   dbsc.refresh         the browser proves the key again (verified against the STORED key only)   -> a new ten-minute bound cookie
//
// Rules of this file:
//   * OFF by default (AWAM_DBSC unset): no header, both doors answer 404. OBSERVE: sessions are bound and recorded, NOBODY is refused anywhere else.
//     Firefox and Safari never see anything: they simply stay "not bound".
//   * ES256 only; "none" and RS256 are refused; a private key inside a proof is refused; a key inside a REFRESH proof is refused.
//   * a challenge belongs to its step and its subject, lives two minutes and is used once (the database keeps its SHA-256).
//   * the MAC key is 32 bytes from /dev/urandom, made at first use in /var/lib/anexomail/dbsc-keys (mode 600); never printed, never in the repo.
//   * no token, no address and no key ever goes into a log line or a ledger line.
// Child module of the crate root: uses crate::sb_rpc, crate::err, crate::sessx_core, crate::ansign_glue::sign_statement.
// ============================================================================

use crate::dbscx_core as dc;
use crate::sessx_core as sc;
use axum::{
    http::{header, HeaderMap, HeaderValue, StatusCode},
    response::IntoResponse,
};
use hmac::{Hmac, Mac};
use serde_json::{json, Value};
use sha2::{Digest, Sha256};
use std::io::Read;
use std::sync::OnceLock;

type Resp = axum::response::Response;

pub fn public_owns(proc: &str) -> bool {
    matches!(proc, "dbsc.start" | "dbsc.refresh")
}
pub fn owns(_proc: &str) -> bool {
    false
}
pub async fn dispatch(_proc: &str, _token: &str, _input: &Value) -> Resp {
    crate::err(StatusCode::NOT_FOUND, "unknown_proc", "unknown proc").into_response()
}

static MAC_KEY: OnceLock<Option<[u8; 32]>> = OnceLock::new();

// ---- the MAC (HMAC-SHA256 with the server key), the challenge hash, the proof reader, the session instructions -------------------------------------------

fn mac_hex(key: &[u8], msg: &str) -> Option<String> {
    let mut m = <Hmac<Sha256> as Mac>::new_from_slice(key).ok()?;
    m.update(msg.as_bytes());
    Some(dc::hex(&m.finalize().into_bytes()))
}

/// Constant-time check of a hex MAC (the hmac crate compares in constant time).
fn mac_ok(key: &[u8], msg: &str, mac_hex_text: &str) -> bool {
    if mac_hex_text.len() != 64 || !mac_hex_text.bytes().all(|c| c.is_ascii_hexdigit()) {
        return false;
    }
    let want: Vec<u8> = (0..64).step_by(2).filter_map(|i| u8::from_str_radix(&mac_hex_text[i..i + 2], 16).ok()).collect();
    let Ok(mut m) = <Hmac<Sha256> as Mac>::new_from_slice(key) else { return false };
    m.update(msg.as_bytes());
    m.verify_slice(&want).is_ok()
}

pub fn authz_make(key: &[u8], sid: &str, now: i64) -> Option<String> {
    dc::authz_make(&|m| mac_hex(key, m), sid, now)
}
pub fn authz_check(key: &[u8], v: &str, now: i64) -> Option<String> {
    dc::authz_check(&|m, mac| mac_ok(key, m, mac), v, now)
}
pub fn challenge_make(key: &[u8], step: char, subject: &str, now: i64, nonce: &str) -> Option<String> {
    dc::challenge_make(&|m| mac_hex(key, m), step, subject, now, nonce)
}
pub fn challenge_check(key: &[u8], v: &str, step: char, subject: &str, now: i64) -> bool {
    dc::challenge_check(&|m, mac| mac_ok(key, m, mac), v, step, subject, now)
}
pub fn cookie_make(key: &[u8], bid: &str, now: i64) -> Option<String> {
    dc::cookie_make(&|m| mac_hex(key, m), bid, now)
}
pub fn cookie_check(key: &[u8], v: &str, now: i64) -> Option<String> {
    dc::cookie_check(&|m, mac| mac_ok(key, m, mac), v, now)
}

/// The SHA-256 of a challenge, lower hex: what the database keeps so that a challenge is used once.
pub fn jti_hash(challenge: &str) -> String {
    dc::hex(&Sha256::digest(challenge.as_bytes()))
}

/// The session instructions the browser keeps: which cookie is bound, where to prove the key again. The scope is the site's own origin (no other site).
pub fn session_config(bid: &str) -> Value {
    json!({
        "session_identifier": bid,
        "refresh_url": dc::REFRESH_PATH,
        "scope": { "include_site": false },
        "credentials": [ { "type": "cookie", "name": dc::COOKIE, "attributes": "Path=/; Secure; HttpOnly; SameSite=Strict" } ]
    })
}

/// The standard's way to end a device bound session.
pub fn session_end(bid: &str) -> Value {
    json!({ "session_identifier": bid, "continue": false })
}

#[derive(Debug, Clone, PartialEq, Eq)]
pub struct Proof {
    /// the public key (x, y; base64url, 43 characters each) when the proof carries one
    pub jwk: Option<(String, String)>,
    /// the challenge the browser answers
    pub jti: String,
    pub authorization: Option<String>,
    /// the exact bytes that were signed: header.payload
    pub signed: Vec<u8>,
    /// the raw signature: r || s, 64 bytes
    pub sig: Vec<u8>,
}

/// A key is accepted only as a PUBLIC P-256 key: kty EC, crv P-256, x and y of 32 bytes, and NO private member.
fn jwk_of(v: &Value) -> Result<Option<(String, String)>, &'static str> {
    let Some(o) = v.as_object() else { return Ok(None) };
    if o.contains_key("d") {
        return Err("private_key_in_proof");
    }
    if o.get("kty").and_then(|x| x.as_str()) != Some("EC") || o.get("crv").and_then(|x| x.as_str()) != Some("P-256") {
        return Err("key_not_p256");
    }
    let (Some(x), Some(y)) = (o.get("x").and_then(|x| x.as_str()), o.get("y").and_then(|x| x.as_str())) else { return Err("key_not_p256") };
    if !dc::coord_ok(x) || !dc::coord_ok(y) {
        return Err("key_not_p256");
    }
    Ok(Some((x.to_string(), y.to_string())))
}

/// Reads a DBSC proof. Refuses: a wrong shape, any algorithm but ES256 (so "none" and RS256), a wrong typ, a private key, a signature that is not 64 bytes.
/// The key is read from the header (the standard), and for older browsers from the payload members jwk or key. The signature is NOT checked here.
pub fn parse_proof(jwt: &str) -> Result<Proof, &'static str> {
    let jwt = jwt.trim();
    if jwt.is_empty() || jwt.len() > dc::MAX_PROOF {
        return Err("proof_size");
    }
    let parts: Vec<&str> = jwt.split('.').collect();
    if parts.len() != 3 {
        return Err("proof_shape");
    }
    let head: Value = serde_json::from_slice(&dc::b64url_decode(parts[0]).ok_or("proof_shape")?).map_err(|_| "proof_shape")?;
    let body: Value = serde_json::from_slice(&dc::b64url_decode(parts[1]).ok_or("proof_shape")?).map_err(|_| "proof_shape")?;
    if !head.is_object() || !body.is_object() {
        return Err("proof_shape");
    }
    if head.get("alg").and_then(|x| x.as_str()) != Some("ES256") {
        return Err("alg_not_allowed");
    }
    if head.get("typ").and_then(|x| x.as_str()) != Some("dbsc+jwt") {
        return Err("typ_not_dbsc");
    }
    let mut jwk = match head.get("jwk") {
        Some(v) => jwk_of(v)?,
        None => None,
    };
    if jwk.is_none() {
        for name in ["jwk", "key"] {
            if let Some(v) = body.get(name) {
                jwk = jwk_of(v)?;
                if jwk.is_some() {
                    break;
                }
            }
        }
    }
    let jti = body.get("jti").and_then(|x| x.as_str()).filter(|s| !s.is_empty() && s.len() <= 200).ok_or("no_challenge")?.to_string();
    let authorization = body.get("authorization").and_then(|x| x.as_str()).filter(|s| s.len() <= 200).map(|s| s.to_string());
    let sig = dc::b64url_decode(parts[2]).ok_or("proof_shape")?;
    if sig.len() != 64 {
        return Err("signature_size");
    }
    Ok(Proof { jwk, jti, authorization, signed: format!("{}.{}", parts[0], parts[1]).into_bytes(), sig })
}



fn key_dir() -> std::path::PathBuf {
    std::env::var("ANEXO_DBSC_KEY_DIR").ok().filter(|s| !s.is_empty()).map(Into::into).unwrap_or_else(|| "/var/lib/anexomail/dbsc-keys".into())
}

/// 32 bytes from mac.key (64 hex characters); a missing file is made from /dev/urandom with mode 600. Any problem => None (device binding stays off), never a guess.
fn load_key_from(dir: &std::path::Path) -> Option<[u8; 32]> {
    let path = dir.join("mac.key");
    if let Ok(txt) = std::fs::read_to_string(&path) {
        let t = txt.trim();
        if t.len() != 64 || !t.bytes().all(|b| b.is_ascii_hexdigit()) {
            return None;
        }
        let mut out = [0u8; 32];
        for (i, o) in out.iter_mut().enumerate() {
            *o = u8::from_str_radix(&t[i * 2..i * 2 + 2], 16).ok()?;
        }
        return Some(out);
    }
    use std::io::Write;
    use std::os::unix::fs::{DirBuilderExt, OpenOptionsExt};
    let _ = std::fs::DirBuilder::new().recursive(true).mode(0o700).create(dir);
    let mut out = [0u8; 32];
    std::fs::File::open("/dev/urandom").ok()?.read_exact(&mut out).ok()?;
    let mut f = std::fs::OpenOptions::new().write(true).create_new(true).mode(0o600).open(&path).ok()?;
    f.write_all(format!("{}\n", dc::hex(&out)).as_bytes()).ok()?;
    Some(out)
}

fn key() -> Option<&'static [u8; 32]> {
    MAC_KEY.get_or_init(|| load_key_from(&key_dir())).as_ref()
}

fn now_s() -> i64 {
    std::time::SystemTime::now().duration_since(std::time::UNIX_EPOCH).map(|d| d.as_secs() as i64).unwrap_or(0)
}

fn nonce_hex() -> Option<String> {
    let mut b = [0u8; 16];
    std::fs::File::open("/dev/urandom").ok()?.read_exact(&mut b).ok()?;
    Some(dc::hex(&b))
}

pub fn mode() -> dc::Mode {
    dc::mode_of(std::env::var("AWAM_DBSC").ok().as_deref())
}

/// The registration header for the sign-in session of this (already verified) token. Pure in its inputs, so it is tested without a clock or a file.
pub fn offer_value(key: &[u8], token: &str, now: i64, nonce: &str) -> Option<String> {
    let sid = sc::token_sid(token)?;
    let challenge = challenge_make(key, 'r', &sid, now, nonce)?;
    let authorization = authz_make(key, &sid, now)?;
    dc::registration_header(&challenge, &authorization)
}

/// A sign-in answer is offered device binding. OFF = the answer is returned untouched. A browser without DBSC ignores the header.
pub(crate) fn offer(mut resp: Resp, token: &str) -> Resp {
    if mode() == dc::Mode::Off || !resp.status().is_success() {
        return resp;
    }
    let value = key().and_then(|k| nonce_hex().and_then(|n| offer_value(k, token, now_s(), &n)));
    if let Some(hv) = value.and_then(|v| HeaderValue::from_str(&v).ok()) {
        resp.headers_mut().insert("secure-session-registration", hv);
    }
    resp
}

fn hdr<'a>(h: &'a HeaderMap, k: &str) -> Option<&'a str> {
    h.get(k).and_then(|v| v.to_str().ok()).map(|s| s.trim()).filter(|s| !s.is_empty())
}

/// The proof header. The standard's name first; the name of older Chrome versions is accepted too. A structured-field string keeps its quotes off.
fn proof_of(h: &HeaderMap) -> Option<String> {
    let v = hdr(h, "secure-session-response").or_else(|| hdr(h, "sec-session-response"))?;
    Some(v.trim_matches('"').to_string())
}

fn refuse(status: u16, code: &str) -> Resp {
    let st = StatusCode::from_u16(status).unwrap_or(StatusCode::BAD_REQUEST);
    let mut r = (st, axum::Json(json!({ "ok": false, "error": { "code": code, "message": code } }))).into_response();
    r.headers_mut().insert(header::CACHE_CONTROL, HeaderValue::from_static("no-store"));
    r
}

/// The plain JSON the browser itself reads (session instructions), never cached, with the bound cookie when there is one.
fn instructions(body: Value, cookie: Option<String>, next_challenge: Option<String>) -> Resp {
    let mut r = (StatusCode::OK, axum::Json(body)).into_response();
    let h = r.headers_mut();
    h.insert(header::CACHE_CONTROL, HeaderValue::from_static("no-store"));
    if let Some(c) = cookie.and_then(|c| HeaderValue::from_str(&c).ok()) {
        h.insert(header::SET_COOKIE, c);
    }
    if let Some(c) = next_challenge.and_then(|c| HeaderValue::from_str(&c).ok()) {
        h.insert("secure-session-challenge", c);
    }
    r
}

/// 403 + a fresh challenge: the standard's "prove it again".
fn ask_again(key: &[u8], bid: &str) -> Resp {
    let ch = nonce_hex().and_then(|n| challenge_make(key, 'f', bid, now_s(), &n)).and_then(|c| dc::challenge_header(&c, bid));
    let mut r = refuse(403, "prove_again");
    if let Some(hv) = ch.and_then(|c| HeaderValue::from_str(&c).ok()) {
        r.headers_mut().insert("secure-session-challenge", hv);
    }
    r
}

/// ECDSA P-256 with SHA-256, raw r || s (the JWS form), over the exact signed bytes.
pub fn verify_es256(x: &str, y: &str, signed: &[u8], sig: &[u8]) -> bool {
    let Some(point) = dc::point_of(x, y) else { return false };
    ring::signature::UnparsedPublicKey::new(&ring::signature::ECDSA_P256_SHA256_FIXED, point).verify(signed, sig).is_ok()
}

/// One log line per failed database door: its name and a short reason; never the request, never a key.
fn log_door(func: &str, e: &str) {
    let short: String = e.chars().filter(|c| !c.is_control()).take(120).collect();
    eprintln!("dbscx: door {func} failed: {short}");
}

async fn door(func: &str, body: Value) -> Option<Value> {
    match crate::sb_rpc(func, body).await {
        Ok(v) => Some(v),
        Err(e) => {
            log_door(func, &e);
            None
        }
    }
}

fn s<'a>(v: &'a Value, k: &str) -> &'a str {
    v.get(k).and_then(|x| x.as_str()).unwrap_or("")
}

/// The receipt of a binding: the server signs the receipt text of SQL E239 (binding, both thumbprints, the ledger line with both hashes) with Ed25519 AND ML-DSA-65.
/// A binding without a receipt stays valid and is counted by the census (keys_without_receipt), so a missing answer key never blocks a sign-in.
async fn give_receipt(bid: &str, thumb256: &str, text: Option<&str>) {
    let text = match text {
        Some(t) if !t.is_empty() => t.to_string(),
        _ => match door("dbsc_receipt_text239", json!({ "p_bid": bid })).await.and_then(|v| v.as_str().map(|s| s.to_string())) {
            Some(t) => t,
            None => return,
        },
    };
    let Some(nonce) = dc::receipt_nonce(thumb256) else { return };
    if let Some(sig) = crate::ansign_glue::sign_statement(&dc::receipt_path(bid), &nonce, text.as_bytes()) {
        let _ = door("dbsc_receipt239", json!({ "p_bid": bid, "p_receipt": sig })).await;
    }
}

/// dbsc.start: the browser's first proof for a sign-in session.
async fn start(h: &HeaderMap) -> Resp {
    let Some(k) = key() else { return refuse(503, "binding_unavailable") };
    let Some(jwt) = proof_of(h) else { return refuse(400, "proof_required") };
    let proof = match parse_proof(&jwt) {
        Ok(p) => p,
        Err(code) => return refuse(400, code),
    };
    let now = now_s();
    let Some(sid) = proof.authorization.as_deref().and_then(|a| authz_check(k, a, now)) else { return refuse(400, "authorization_invalid") };
    if !challenge_check(k, &proof.jti, 'r', &sid, now) {
        return refuse(400, "challenge_invalid");
    }
    let Some((x, y)) = proof.jwk.clone() else { return refuse(400, "key_required") };
    if !verify_es256(&x, &y, &proof.signed, &proof.sig) {
        let _ = door("dbsc_refused239", json!({ "p_bid": Value::Null, "p_sid": sid, "p_why": "bad_signature" })).await;
        return refuse(400, "signature_invalid");
    }
    let agent = hdr(h, "user-agent").map(sc::clean_ua);
    let Some(j) = door("dbsc_register239", json!({ "p_sid": sid, "p_x": x, "p_y": y, "p_jti_hash": jti_hash(&proof.jti), "p_agent": agent })).await else {
        return refuse(503, "binding_unavailable");
    };
    if j.get("ok").and_then(|b| b.as_bool()) != Some(true) {
        let code = s(&j, "error");
        return refuse(dc::register_status(code), if code.is_empty() { "binding_refused" } else { code });
    }
    let bid = s(&j, "bid").to_string();
    if !dc::is_uuid(&bid) {
        return refuse(503, "binding_unavailable");
    }
    if j.get("has_receipt").and_then(|b| b.as_bool()) != Some(true) {
        give_receipt(&bid, s(&j, "thumb256"), j.get("receipt_text").and_then(|t| t.as_str())).await;
    }
    let next = nonce_hex().and_then(|n| challenge_make(k, 'f', &bid, now, &n)).and_then(|c| dc::challenge_header(&c, &bid));
    instructions(session_config(&bid), cookie_make(k, &bid, now).map(|v| dc::set_cookie(&v)), next)
}

/// dbsc.refresh: the browser proves the stored key again and gets a new bound cookie. A session that ended is closed the standard's way (continue false).
async fn refresh(h: &HeaderMap) -> Resp {
    let Some(k) = key() else { return refuse(503, "binding_unavailable") };
    let Some(bid) = hdr(h, "sec-secure-session-id").and_then(dc::parse_session_id) else { return refuse(400, "session_id_required") };
    let Some(row) = door("dbsc_key239", json!({ "p_bid": bid })).await else { return refuse(503, "binding_unavailable") };
    if row.get("ok").and_then(|b| b.as_bool()) != Some(true) {
        // unknown, revoked or its sign-in session is gone: the device bound session ends, the cookie is cleared
        return instructions(session_end(&bid), Some(dc::clear_cookie()), None);
    }
    let Some(jwt) = proof_of(h) else { return ask_again(k, &bid) };
    let proof = match parse_proof(&jwt) {
        Ok(p) => p,
        Err(code) => {
            let _ = door("dbsc_refused239", json!({ "p_bid": bid, "p_sid": Value::Null, "p_why": "bad_proof" })).await;
            return refuse(400, code);
        }
    };
    if proof.jwk.is_some() {
        // a refresh is checked against the STORED key; a proof that brings its own key is an attempt to swap it
        let _ = door("dbsc_refused239", json!({ "p_bid": bid, "p_sid": Value::Null, "p_why": "key_in_refresh" })).await;
        return refuse(400, "key_in_refresh");
    }
    let now = now_s();
    if !challenge_check(k, &proof.jti, 'f', &bid, now) {
        return ask_again(k, &bid);
    }
    if !verify_es256(s(&row, "x"), s(&row, "y"), &proof.signed, &proof.sig) {
        let _ = door("dbsc_refused239", json!({ "p_bid": bid, "p_sid": Value::Null, "p_why": "bad_signature" })).await;
        return refuse(400, "signature_invalid");
    }
    let Some(j) = door("dbsc_refresh239", json!({ "p_bid": bid, "p_jti_hash": jti_hash(&proof.jti) })).await else { return refuse(503, "binding_unavailable") };
    if j.get("ok").and_then(|b| b.as_bool()) != Some(true) {
        return match s(&j, "error") {
            "challenge_replayed" => ask_again(k, &bid),
            _ => instructions(session_end(&bid), Some(dc::clear_cookie()), None),
        };
    }
    let next = nonce_hex().and_then(|n| challenge_make(k, 'f', &bid, now, &n)).and_then(|c| dc::challenge_header(&c, &bid));
    instructions(session_config(&bid), cookie_make(k, &bid, now).map(|v| dc::set_cookie(&v)), next)
}

pub async fn public(proc: &str, _input: &Value, headers: &HeaderMap) -> Resp {
    if mode() == dc::Mode::Off {
        return crate::err(StatusCode::NOT_FOUND, "unknown_proc", "unknown proc").into_response();
    }
    match proc {
        "dbsc.start" => start(headers).await,
        "dbsc.refresh" => refresh(headers).await,
        _ => crate::err(StatusCode::NOT_FOUND, "unknown_proc", "unknown proc").into_response(),
    }
}

/// The sign-in sessions of this account that are bound to a device (for the Devices list). An engine without E239 answers an empty list.
pub(crate) async fn bound_sids(uid: &str) -> Vec<String> {
    match crate::sb_rpc("dbsc_bound239", json!({ "p_user": uid })).await {
        Ok(Value::Array(a)) => a.into_iter().filter_map(|v| v.as_str().map(|s| s.to_ascii_lowercase())).filter(|s| dc::is_uuid(s)).collect(),
        _ => Vec::new(),
    }
}

/// ENFORCE (SQL E273 4j): may this sign-in session renew its sign-in from the place this request came from? Some(why) = refuse.
/// Only in Mode::Enforce; only a session Chrome bound to a device can ever be refused; the database decides and counts. An engine without E273, a database
/// that does not answer or an unreadable answer => None (nobody is signed out on a guess).
pub(crate) async fn enforce_refresh(sid: &str, headers: &HeaderMap) -> Option<&'static str> {
    if mode() != dc::Mode::Enforce || !dc::is_uuid(sid) {
        return None;
    }
    let cookie_bid = key().and_then(|k| {
        headers.get_all(axum::http::header::COOKIE).iter().filter_map(|v| v.to_str().ok()).find_map(dc::cookie_from_header).and_then(|v| cookie_check(k, v, now_s()))
    });
    let from = std::env::var("AWAM_DBSC_ENFORCE_FROM").ok();
    let from = from.as_deref().and_then(dc::enforce_from_ok);
    let v = crate::sb_rpc("dbsc_enforce_check273", json!({ "p_sid": sid, "p_cookie_bid": cookie_bid, "p_from": from })).await.ok()?;
    dc::enforce_refused(v.get("verdict").and_then(|x| x.as_str()), v.get("why").and_then(|x| x.as_str()))
}

#[cfg(test)]
mod tests {
    use super::*;
    use ring::signature::KeyPair;

    const K: &[u8] = b"0123456789abcdef0123456789abcdef";
    const N: &str = "00112233445566778899aabbccddeeff";

    fn b64(b: &[u8]) -> String {
        const A: &[u8] = b"ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-_";
        let mut s = String::new();
        for ch in b.chunks(3) {
            let n = (ch[0] as u32) << 16 | (*ch.get(1).unwrap_or(&0) as u32) << 8 | *ch.get(2).unwrap_or(&0) as u32;
            s.push(A[(n >> 18) as usize & 63] as char);
            s.push(A[(n >> 12) as usize & 63] as char);
            if ch.len() > 1 {
                s.push(A[(n >> 6) as usize & 63] as char);
            }
            if ch.len() > 2 {
                s.push(A[n as usize & 63] as char);
            }
        }
        s
    }
    fn token(sid: &str) -> String {
        format!("{}.{}.sig", b64(b"{\"alg\":\"HS256\"}"), b64(format!("{{\"sub\":\"u\",\"session_id\":\"{sid}\"}}").as_bytes()))
    }
    /// A real P-256 key, as a device would hold it; returns (key pair, x, y).
    fn device_key() -> (ring::signature::EcdsaKeyPair, String, String) {
        let rng = ring::rand::SystemRandom::new();
        let doc = ring::signature::EcdsaKeyPair::generate_pkcs8(&ring::signature::ECDSA_P256_SHA256_FIXED_SIGNING, &rng).unwrap();
        let kp = ring::signature::EcdsaKeyPair::from_pkcs8(&ring::signature::ECDSA_P256_SHA256_FIXED_SIGNING, doc.as_ref(), &rng).unwrap();
        let p = kp.public_key().as_ref().to_vec();
        (kp, b64(&p[1..33]), b64(&p[33..65]))
    }
    fn sign(kp: &ring::signature::EcdsaKeyPair, head: &str, body: &str) -> String {
        let signed = format!("{}.{}", b64(head.as_bytes()), b64(body.as_bytes()));
        let sig = kp.sign(&ring::rand::SystemRandom::new(), signed.as_bytes()).unwrap();
        format!("{signed}.{}", b64(sig.as_ref()))
    }

    fn x43() -> String {
        "A".repeat(43)
    }
    fn raw_jwt(head: &str, body: &str, sig: &[u8]) -> String {
        format!("{}.{}.{}", b64(head.as_bytes()), b64(body.as_bytes()), b64(sig))
    }

    #[test]
    fn the_real_mac_is_hmac_sha256_and_binds_key_session_step_and_time() {
        // RFC 4231 test case 2: HMAC-SHA256("Jefe", "what do ya want for nothing?")
        assert_eq!(mac_hex(b"Jefe", "what do ya want for nothing?").unwrap(), "5bdcc146bf60754e6a042426089575c75a003f089d2739839dec58b964ec3843");
        assert!(mac_ok(b"Jefe", "what do ya want for nothing?", "5bdcc146bf60754e6a042426089575c75a003f089d2739839dec58b964ec3843"));
        assert!(!mac_ok(b"Jefe", "what do ya want for nothing?", "5bdcc146bf60754e6a042426089575c75a003f089d2739839dec58b964ec3842"));
        assert!(!mac_ok(b"Jefe", "x", "zz"));
        let sid = "11111111-2222-3333-4444-555555555555";
        let a = authz_make(K, sid, 1000).unwrap();
        assert_eq!(authz_check(K, &a, 1200).as_deref(), Some(sid));
        assert_eq!(authz_check(K, &a, 1301), None);
        assert_eq!(authz_check(b"another key another key another k", &a, 1200), None);
        let c = challenge_make(K, 'r', sid, 1000, N).unwrap();
        assert!(challenge_check(K, &c, 'r', sid, 1100) && !challenge_check(K, &c, 'f', sid, 1100) && !challenge_check(K, &c, 'r', sid, 1121));
        let ck = cookie_make(K, sid, 1000).unwrap();
        assert_eq!(cookie_check(K, &ck, 1600).as_deref(), Some(sid));
        assert_eq!(cookie_check(K, &ck, 1601), None);
        assert_eq!(jti_hash("abc"), "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad");
    }

    #[test]
    fn session_instructions_bind_one_cookie_on_this_site_only() {
        let bid = "aaaaaaaa-bbbb-cccc-dddd-eeeeeeeeeeee";
        let j = session_config(bid);
        assert_eq!(j["session_identifier"], bid);
        assert_eq!(j["refresh_url"], "/rpc/dbsc.refresh");
        assert_eq!(j["scope"]["include_site"], false);
        assert_eq!(j["credentials"][0]["name"], "__Host-anx_dbsc");
        assert_eq!(j["credentials"].as_array().unwrap().len(), 1);
        assert_eq!(session_end(bid)["continue"], false);
    }

    #[test]
    fn refusals_of_a_proof() {
        let ok_body = "{\"jti\":\"c\"}";
        let s = [7u8; 64];
        assert_eq!(parse_proof(""), Err("proof_size"));
        assert_eq!(parse_proof(&"a".repeat(dc::MAX_PROOF + 1)), Err("proof_size"));
        assert_eq!(parse_proof("a.b"), Err("proof_shape"));
        assert_eq!(parse_proof("!!.!!.!!"), Err("proof_shape"));
        for alg in ["none", "RS256", "HS256", "ES384"] {
            assert_eq!(parse_proof(&raw_jwt(&format!("{{\"alg\":\"{alg}\",\"typ\":\"dbsc+jwt\"}}"), ok_body, &s)), Err("alg_not_allowed"), "{alg}");
        }
        assert_eq!(parse_proof(&raw_jwt("{\"typ\":\"dbsc+jwt\"}", ok_body, &s)), Err("alg_not_allowed"));
        assert_eq!(parse_proof(&raw_jwt("{\"alg\":\"ES256\",\"typ\":\"JWT\"}", ok_body, &s)), Err("typ_not_dbsc"));
        assert_eq!(parse_proof(&raw_jwt("{\"alg\":\"ES256\",\"typ\":\"dbsc+jwt\"}", "{}", &s)), Err("no_challenge"));
        assert_eq!(parse_proof(&raw_jwt("{\"alg\":\"ES256\",\"typ\":\"dbsc+jwt\"}", ok_body, &[7u8; 63])), Err("signature_size"));
        assert_eq!(parse_proof(&raw_jwt("{\"alg\":\"ES256\",\"typ\":\"dbsc+jwt\"}", "[1]", &s)), Err("proof_shape"));
        let x = x43();
        let private = format!("{{\"alg\":\"ES256\",\"typ\":\"dbsc+jwt\",\"jwk\":{{\"kty\":\"EC\",\"crv\":\"P-256\",\"x\":\"{x}\",\"y\":\"{x}\",\"d\":\"{x}\"}}}}");
        assert_eq!(parse_proof(&raw_jwt(&private, ok_body, &s)), Err("private_key_in_proof"));
        let p384 = format!("{{\"alg\":\"ES256\",\"typ\":\"dbsc+jwt\",\"jwk\":{{\"kty\":\"EC\",\"crv\":\"P-384\",\"x\":\"{x}\",\"y\":\"{x}\"}}}}");
        assert_eq!(parse_proof(&raw_jwt(&p384, ok_body, &s)), Err("key_not_p256"));
        let rsa = "{\"alg\":\"ES256\",\"typ\":\"dbsc+jwt\",\"jwk\":{\"kty\":\"RSA\",\"n\":\"x\",\"e\":\"AQAB\"}}";
        assert_eq!(parse_proof(&raw_jwt(rsa, ok_body, &s)), Err("key_not_p256"));
        // an older browser puts the key into the payload; a refresh proof has none
        let body = format!("{{\"jti\":\"c\",\"key\":{{\"kty\":\"EC\",\"crv\":\"P-256\",\"x\":\"{x}\",\"y\":\"{x}\"}}}}");
        assert!(parse_proof(&raw_jwt("{\"alg\":\"ES256\",\"typ\":\"dbsc+jwt\"}", &body, &s)).unwrap().jwk.is_some());
        assert!(parse_proof(&raw_jwt("{\"alg\":\"ES256\",\"typ\":\"dbsc+jwt\"}", ok_body, &s)).unwrap().jwk.is_none());
    }

    #[test]
    fn the_offer_names_the_session_of_the_token_and_nothing_else() {
        let sid = "11111111-2222-3333-4444-555555555555";
        let v = offer_value(K, &token(sid), 1000, N).unwrap();
        assert!(v.starts_with("(ES256);path=\"/rpc/dbsc.start\";challenge=\"c1.r.1120."));
        assert!(v.contains(&format!("authorization=\"a1.{sid}.1300.")));
        assert!(!v.contains("sig") && !v.contains('@'), "no token and no address in the header");
        assert_eq!(offer_value(K, "not.a.token", 1000, N), None);
        assert_eq!(offer_value(K, &token("not-a-uuid"), 1000, N), None);
    }

    #[test]
    fn a_real_device_key_binds_and_refreshes_and_a_thief_does_not() {
        let sid = "11111111-2222-3333-4444-555555555555";
        let bid = "aaaaaaaa-bbbb-cccc-dddd-eeeeeeeeeeee";
        let (kp, x, y) = device_key();
        let ch = challenge_make(K, 'r', sid, 1000, N).unwrap();
        let az = authz_make(K, sid, 1000).unwrap();
        // registration: the proof carries the key, the challenge and the copied authorization
        let head = format!("{{\"alg\":\"ES256\",\"typ\":\"dbsc+jwt\",\"jwk\":{{\"kty\":\"EC\",\"crv\":\"P-256\",\"x\":\"{x}\",\"y\":\"{y}\"}}}}");
        let jwt = sign(&kp, &head, &format!("{{\"jti\":\"{ch}\",\"authorization\":\"{az}\"}}"));
        let p = parse_proof(&jwt).unwrap();
        assert_eq!(authz_check(K, p.authorization.as_deref().unwrap(), 1001).as_deref(), Some(sid));
        assert!(challenge_check(K, &p.jti, 'r', sid, 1001));
        let (px, py) = p.jwk.clone().unwrap();
        assert!(verify_es256(&px, &py, &p.signed, &p.sig), "the device's own signature verifies");
        // one changed byte of the signed text
        let mut bad = p.signed.clone();
        bad[5] ^= 1;
        assert!(!verify_es256(&px, &py, &bad, &p.sig));
        // refresh: no key in the proof, verified against the STORED key
        let fch = challenge_make(K, 'f', bid, 2000, N).unwrap();
        let rjwt = sign(&kp, "{\"alg\":\"ES256\",\"typ\":\"dbsc+jwt\"}", &format!("{{\"jti\":\"{fch}\"}}"));
        let rp = parse_proof(&rjwt).unwrap();
        assert!(rp.jwk.is_none() && challenge_check(K, &rp.jti, 'f', bid, 2001));
        assert!(verify_es256(&x, &y, &rp.signed, &rp.sig));
        // a thief with his own key: his signature does not verify against the stored key
        let (thief, tx, ty) = device_key();
        let tjwt = sign(&thief, "{\"alg\":\"ES256\",\"typ\":\"dbsc+jwt\"}", &format!("{{\"jti\":\"{fch}\"}}"));
        let tp = parse_proof(&tjwt).unwrap();
        assert!(!verify_es256(&x, &y, &tp.signed, &tp.sig), "another device's key is refused");
        assert!(verify_es256(&tx, &ty, &tp.signed, &tp.sig), "(the thief's proof is well formed; only the key is wrong)");
        // a refresh challenge can not be used to register, nor for another binding
        assert!(!challenge_check(K, &rp.jti, 'r', bid, 2001));
        assert!(!challenge_check(K, &rp.jti, 'f', sid, 2001));
        // garbage coordinates never verify
        assert!(!verify_es256("AA", "AA", &rp.signed, &rp.sig));
    }

    #[test]
    fn the_mac_key_file_is_made_once_with_mode_600_and_a_damaged_file_switches_binding_off() {
        use std::os::unix::fs::PermissionsExt;
        let dir = std::env::temp_dir().join(format!("dbscx-test-{}-{}", std::process::id(), now_s()));
        let k1 = load_key_from(&dir).unwrap();
        let k2 = load_key_from(&dir).unwrap();
        assert_eq!(k1, k2, "the same key is read again");
        let meta = std::fs::metadata(dir.join("mac.key")).unwrap();
        assert_eq!(meta.permissions().mode() & 0o777, 0o600);
        std::fs::write(dir.join("mac.key"), "damaged").unwrap();
        assert_eq!(load_key_from(&dir), None, "a damaged key file is never replaced by a guess");
        let _ = std::fs::remove_dir_all(&dir);
    }

    #[test]
    fn answers_are_never_cached_and_403_carries_a_challenge_for_this_binding() {
        let bid = "aaaaaaaa-bbbb-cccc-dddd-eeeeeeeeeeee";
        let r = ask_again(K, bid);
        assert_eq!(r.status(), StatusCode::FORBIDDEN);
        let ch = r.headers().get("secure-session-challenge").unwrap().to_str().unwrap().to_string();
        assert!(ch.starts_with("\"c1.f.") && ch.ends_with(&format!(";id=\"{bid}\"")));
        assert_eq!(r.headers().get(header::CACHE_CONTROL).unwrap(), "no-store");
        let ok = instructions(session_config(bid), cookie_make(K, bid, 1).map(|v| dc::set_cookie(&v)), None);
        assert!(ok.headers().get(header::SET_COOKIE).unwrap().to_str().unwrap().starts_with("__Host-anx_dbsc=k1."));
        let end = instructions(session_end(bid), Some(dc::clear_cookie()), None);
        assert!(end.headers().get(header::SET_COOKIE).unwrap().to_str().unwrap().contains("Max-Age=0"));
        assert_eq!(refuse(409, "already_bound").status(), StatusCode::CONFLICT);
    }

    #[test]
    fn off_is_the_default() {
        // the test process has no AWAM_DBSC; the offer leaves an answer untouched
        if std::env::var("AWAM_DBSC").is_err() {
            assert_eq!(mode(), dc::Mode::Off);
            let r = offer((StatusCode::OK, "x").into_response(), &token("11111111-2222-3333-4444-555555555555"));
            assert!(r.headers().get("secure-session-registration").is_none());
        }
    }
}
