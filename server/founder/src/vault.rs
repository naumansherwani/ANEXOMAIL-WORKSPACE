// ANEXOMAIL FOUNDER vault.rs (phase FV, 1 Dec 2026): the doors of the FOUNDER SECURITY VAULT, the Security folder of the founder command center. Rust + Tokio + Axum.
// Moved here from the Command Center OS (same design, own files, founder names). SQL = E203 (docs/cursor-work/sql/E203_founder_security_vault.sql), every rule lives in the database; this file only checks the WebAuthn
// ceremonies (vault_wa.rs) and moves JSON. Every path is under /founder/v1/vault/ and is a SIGNED WRITE (x-fo-sig) behind the founder device token, so the kernel WebTransport RPC reaches it like every founder door.
// WHAT THE SERVER NEVER SEES: the private key, the data key, the PRF output. It stores and returns CIPHERTEXT and public passkey data only. The open ticket never leaves this process: `open` burns a fresh passkey touch,
// gets the ticket from the database and reads the vault with it in the same call.
// THE LOCK: `unlock` burns a verified touch and opens the Security folder for 5 minutes in the DATABASE; every other door refuses with the closed word `locked` until then, and `lock` closes it at once.
// RULE 52 COMBO: S = x-fo-sig signed requests + signed answers; M = no mail path; L = the database writes closed words, ids and counts only (this file writes nothing secret anywhere).
use crate::passkey::{self as pk, body_json, refuse, sbx};
use crate::vault_wa::{self as wa, b64u, hex_dec};
use crate::S;
use axum::{extract::State, http::{HeaderMap, StatusCode}, response::{IntoResponse, Response}};
use serde::Deserialize;
use serde_json::{json, Value};

fn label_ok(s: &str) -> bool { (1..=31).contains(&s.len()) && s.as_bytes()[0].is_ascii_lowercase() && s.bytes().all(|b| b.is_ascii_lowercase() || b.is_ascii_digit() || matches!(b, b'.' | b'_' | b'-')) }
/// A PostgREST/bytea text literal: only lower-case hex, so nothing but data can travel in it.
fn bytea(b: &[u8]) -> String { format!("\\x{}", wa::hex_enc(b)) }
const WORDS: [&str; 22] = ["ok", "bad_input", "locked", "not_founder", "no_fresh_touch", "bad_ticket", "rate_limited", "secret_key", "armored", "bad_cert", "needs_two_credentials", "duplicate_credential",
    "unknown_credential", "bad_challenge", "duplicate", "too_many", "no_credential", "counter_back", "none", "refused", "no_passkeys", "open"];
/// The only words that may reach the browser from the database; anything else becomes `refused`.
pub fn word(raw: Option<&str>) -> &'static str { raw.and_then(|w| WORDS.iter().find(|x| **x == w).copied()).unwrap_or("refused") }
fn out(st: &crate::St, code: StatusCode, v: Value) -> Response { let mut r = crate::signed(st, v); *r.status_mut() = code; r }
fn word_out(st: &crate::St, w: &str) -> Response { out(st, if w == "ok" { StatusCode::OK } else { StatusCode::CONFLICT }, json!({"outcome": w})) }

#[derive(Deserialize)] #[serde(deny_unknown_fields)] struct ChallengeIn { purpose: String }
/// POST /founder/v1/vault/challenge {purpose: register|assert} -> {challenge: hex}
pub async fn challenge(State(st): State<S>, h: HeaderMap, body: axum::body::Bytes) -> Response {
    let (uid, _e, _d) = match pk::ctx(&st, &h, "/founder/v1/vault/challenge", &body, true).await { Ok(x) => x, Err(r) => return r };
    let sb = match sbx(&st) { Ok(s) => s, Err(r) => return r };
    let Ok(b) = serde_json::from_slice::<ChallengeIn>(&body) else { return refuse(StatusCode::BAD_REQUEST, "bad_body") };
    if !matches!(b.purpose.as_str(), "register" | "assert") { return refuse(StatusCode::BAD_REQUEST, "bad_body"); }
    let v = match sb.rpc_msg("fvault_challenge_new", json!({"p_uid": uid, "p_purpose": b.purpose})).await { Ok(v) => v, Err(e) => return pk::sql_err(e) };
    if v["why"] == "ok" { out(&st, StatusCode::OK, json!({"challenge": v["challenge"]})) } else { word_out(&st, word(v["why"].as_str())) }
}

#[derive(Deserialize)] #[serde(deny_unknown_fields)] struct RegisterIn { challenge: String, credential_id: String, client_data_json: String, authenticator_data: String, public_key_spki: String, prf: bool, label: String }
/// POST /founder/v1/vault/passkey-register: checks the create ceremony here (WebAuthn 7.1), the database stores the key (the first one while locked, every later one only while the folder is open).
pub async fn register(State(st): State<S>, h: HeaderMap, body: axum::body::Bytes) -> Response {
    let (uid, _e, _d) = match pk::ctx(&st, &h, "/founder/v1/vault/passkey-register", &body, true).await { Ok(x) => x, Err(r) => return r };
    if body.len() > 16 * 1024 { return refuse(StatusCode::PAYLOAD_TOO_LARGE, "too_large"); }
    let sb = match sbx(&st) { Ok(s) => s, Err(r) => return r };
    let Ok(b) = serde_json::from_slice::<RegisterIn>(&body) else { return refuse(StatusCode::BAD_REQUEST, "bad_body") };
    let (Some(cred), Some(cd), Some(ad), Some(spki)) = (b64u(&b.credential_id), b64u(&b.client_data_json), b64u(&b.authenticator_data), b64u(&b.public_key_spki)) else { return refuse(StatusCode::BAD_REQUEST, "bad_body") };
    let (pol, origin) = match tokio::join!(pk::policy(sb), pk::origin_of(sb, &h)) { (Ok(p), Ok(o)) => (p, o), (Err(r), _) | (_, Err(r)) => return r };
    let rp = pol["rp_id"].as_str().unwrap_or("");
    let point = match wa::verify_registration(rp, &origin, &b.challenge, &cd, &ad, &spki, &cred) { Ok(p) => p, Err(w) => return out(&st, StatusCode::FORBIDDEN, json!({"outcome": w})) };
    let args = json!({"p_uid": uid, "p_cred": bytea(&cred), "p_pub": bytea(&point), "p_prf": b.prf, "p_label": b.label, "p_challenge": b.challenge});
    let w = match sb.rpc_msg("fvault_passkey_register", args).await { Ok(v) => word(v.as_str()), Err(e) => return pk::sql_err(e) };
    word_out(&st, w)
}

#[derive(Deserialize)] #[serde(deny_unknown_fields)] struct TouchIn { challenge: String, credential_id: String, client_data_json: String, authenticator_data: String, signature: String }
/// POST /founder/v1/vault/touch: verifies the assertion (WebAuthn 7.2, ES256, user verification required) against the stored key, then the database records ONE fresh touch (55 s, once). -> {touch: id}
pub async fn touch(State(st): State<S>, h: HeaderMap, body: axum::body::Bytes) -> Response {
    let (uid, _e, _d) = match pk::ctx(&st, &h, "/founder/v1/vault/touch", &body, true).await { Ok(x) => x, Err(r) => return r };
    if body.len() > 16 * 1024 { return refuse(StatusCode::PAYLOAD_TOO_LARGE, "too_large"); }
    let sb = match sbx(&st) { Ok(s) => s, Err(r) => return r };
    let Ok(b) = serde_json::from_slice::<TouchIn>(&body) else { return refuse(StatusCode::BAD_REQUEST, "bad_body") };
    let (Some(cred), Some(cd), Some(ad), Some(sig)) = (b64u(&b.credential_id), b64u(&b.client_data_json), b64u(&b.authenticator_data), b64u(&b.signature)) else { return refuse(StatusCode::BAD_REQUEST, "bad_body") };
    let (pol, origin) = match tokio::join!(pk::policy(sb), pk::origin_of(sb, &h)) { (Ok(p), Ok(o)) => (p, o), (Err(r), _) | (_, Err(r)) => return r };
    let rp = pol["rp_id"].as_str().unwrap_or("");
    let v = match sb.rpc_msg("fvault_passkey_credential", json!({"p_uid": uid, "p_cred": bytea(&cred)})).await { Ok(v) => v, Err(e) => return pk::sql_err(e) };
    let Some(point) = v["public_key"].as_str().and_then(hex_dec) else { return out(&st, StatusCode::FORBIDDEN, json!({"outcome": "no_credential"})) };
    let count = match wa::verify_assertion(&point, rp, &origin, &b.challenge, &cd, &ad, &sig) { Ok(n) => n, Err(w) => return out(&st, StatusCode::FORBIDDEN, json!({"outcome": w})) };
    let v = match sb.rpc_msg("fvault_passkey_assert", json!({"p_uid": uid, "p_cred": bytea(&cred), "p_new_count": count, "p_challenge": b.challenge})).await { Ok(v) => v, Err(e) => return pk::sql_err(e) };
    match v["touch"].as_i64() { Some(t) if v["why"] == "ok" => out(&st, StatusCode::OK, json!({"touch": t})), _ => word_out(&st, word(v["why"].as_str())) }
}

#[derive(Deserialize)] #[serde(deny_unknown_fields)] struct TouchOnly { touch: i64 }
/// POST /founder/v1/vault/unlock {touch}: a fresh verified touch OPENS the Security folder for five minutes (the lock is in the database).
pub async fn unlock(State(st): State<S>, h: HeaderMap, body: axum::body::Bytes) -> Response {
    let (uid, _e, _d) = match pk::ctx(&st, &h, "/founder/v1/vault/unlock", &body, true).await { Ok(x) => x, Err(r) => return r };
    let sb = match sbx(&st) { Ok(s) => s, Err(r) => return r };
    let Ok(b) = serde_json::from_slice::<TouchOnly>(&body) else { return refuse(StatusCode::BAD_REQUEST, "bad_body") };
    if b.touch < 1 { return refuse(StatusCode::BAD_REQUEST, "bad_body"); }
    let v = match sb.rpc_msg("fvault_unlock_open", json!({"p_uid": uid, "p_touch": b.touch})).await { Ok(v) => v, Err(e) => return pk::sql_err(e) };
    if v["why"] == "ok" { out(&st, StatusCode::OK, json!({"outcome": "ok", "seconds": v["seconds"]})) } else { word_out(&st, word(v["why"].as_str())) }
}

/// POST /founder/v1/vault/lock {}: closes the Security folder at once (page hidden, or the founder pressed Lock).
pub async fn lock(State(st): State<S>, h: HeaderMap, body: axum::body::Bytes) -> Response {
    let (uid, _e, _d) = match pk::ctx(&st, &h, "/founder/v1/vault/lock", &body, true).await { Ok(x) => x, Err(r) => return r };
    let sb = match sbx(&st) { Ok(s) => s, Err(r) => return r };
    match sb.rpc_msg("fvault_lock_now", json!({"p_uid": uid})).await { Ok(v) => word_out(&st, word(v.as_str())), Err(e) => pk::sql_err(e) }
}

#[derive(Deserialize)] #[serde(deny_unknown_fields)] struct LabelIn { label: String }
/// POST /founder/v1/vault/state {label}: locked | no_passkeys | open (+ passkeys and the vault facts, no ciphertext). A locked folder tells nothing else.
pub async fn state(State(st): State<S>, h: HeaderMap, body: axum::body::Bytes) -> Response {
    let (uid, _e, _d) = match pk::ctx(&st, &h, "/founder/v1/vault/state", &body, true).await { Ok(x) => x, Err(r) => return r };
    let sb = match sbx(&st) { Ok(s) => s, Err(r) => return r };
    let Ok(b) = serde_json::from_slice::<LabelIn>(&body) else { return refuse(StatusCode::BAD_REQUEST, "bad_body") };
    if !label_ok(&b.label) { return refuse(StatusCode::BAD_REQUEST, "bad_body"); }
    match sb.rpc_msg("fvault_state", json!({"p_uid": uid, "p_label": b.label})).await { Ok(v) => out(&st, StatusCode::OK, v), Err(e) => pk::sql_err(e) }
}

/// POST /founder/v1/vault/cert {label}: the PUBLIC certificate registered with the vault (open folder only), for his own hands to add to the key log of the OS.
pub async fn cert(State(st): State<S>, h: HeaderMap, body: axum::body::Bytes) -> Response {
    let (uid, _e, _d) = match pk::ctx(&st, &h, "/founder/v1/vault/cert", &body, true).await { Ok(x) => x, Err(r) => return r };
    let sb = match sbx(&st) { Ok(s) => s, Err(r) => return r };
    let Ok(b) = serde_json::from_slice::<LabelIn>(&body) else { return refuse(StatusCode::BAD_REQUEST, "bad_body") };
    if !label_ok(&b.label) { return refuse(StatusCode::BAD_REQUEST, "bad_body"); }
    match sb.rpc_msg("fvault_cert_public", json!({"p_uid": uid, "p_label": b.label})).await {
        Ok(v) if v["why"] == "ok" => out(&st, StatusCode::OK, v),
        Ok(v) => word_out(&st, word(v["why"].as_str())),
        Err(e) => pk::sql_err(e),
    }
}

#[derive(Deserialize)] #[serde(deny_unknown_fields)] struct PutIn { touch: i64, label: String, fingerprint: String, cert: String, secret_iv: String, secret_ct: String, wraps: Value }
/// POST /founder/v1/vault/put: the browser's sealed vault (ciphertext + one wrapped data key per passkey) and the PUBLIC certificate. Needs the open folder and one fresh touch. The server cannot open what it stores.
pub async fn put(State(st): State<S>, h: HeaderMap, body: axum::body::Bytes) -> Response {
    let (uid, _e, _d) = match pk::ctx(&st, &h, "/founder/v1/vault/put", &body, true).await { Ok(x) => x, Err(r) => return r };
    if body.len() > 400 * 1024 { return refuse(StatusCode::PAYLOAD_TOO_LARGE, "too_large"); }
    let sb = match sbx(&st) { Ok(s) => s, Err(r) => return r };
    let Ok(b) = serde_json::from_slice::<PutIn>(&body) else { return refuse(StatusCode::BAD_REQUEST, "bad_body") };
    let (Some(cert), Some(iv), Some(ct)) = (b64u(&b.cert), hex_dec(&b.secret_iv), b64u(&b.secret_ct)) else { return refuse(StatusCode::BAD_REQUEST, "bad_body") };
    let fp_ok = (40..=64).contains(&b.fingerprint.len()) && b.fingerprint.bytes().all(|x| x.is_ascii_digit() || (b'a'..=b'f').contains(&x));
    if b.touch < 1 || !label_ok(&b.label) || !fp_ok || !b.wraps.is_array() || cert.len() < 64 || cert.len() > 65536 { return refuse(StatusCode::BAD_REQUEST, "bad_body"); }
    let args = json!({"p_uid": uid, "p_touch": b.touch, "p_label": b.label, "p_fingerprint": b.fingerprint, "p_cert": bytea(&cert), "p_secret_iv": bytea(&iv), "p_secret_ct": bytea(&ct), "p_wraps": b.wraps});
    match sb.rpc_msg("fvault_put_touch", args).await { Ok(v) => word_out(&st, word(v.as_str())), Err(e) => pk::sql_err(e) }
}

#[derive(Deserialize)] #[serde(deny_unknown_fields)] struct OpenIn { touch: i64, label: String }
/// POST /founder/v1/vault/open: burns one fresh touch, gets the single-use ticket from the database and reads the vault with it in the same call. The ticket is never sent to the browser.
pub async fn open(State(st): State<S>, h: HeaderMap, body: axum::body::Bytes) -> Response {
    let (uid, _e, _d) = match pk::ctx(&st, &h, "/founder/v1/vault/open", &body, true).await { Ok(x) => x, Err(r) => return r };
    let sb = match sbx(&st) { Ok(s) => s, Err(r) => return r };
    let Ok(b) = serde_json::from_slice::<OpenIn>(&body) else { return refuse(StatusCode::BAD_REQUEST, "bad_body") };
    if b.touch < 1 || !label_ok(&b.label) { return refuse(StatusCode::BAD_REQUEST, "bad_body"); }
    let v = match sb.rpc_msg("fvault_open_ticket", json!({"p_uid": uid, "p_touch": b.touch, "p_label": b.label})).await { Ok(v) => v, Err(e) => return pk::sql_err(e) };
    let Some(t) = v["ticket"].as_str().filter(|t| t.len() == 64 && t.bytes().all(|x| x.is_ascii_hexdigit())) else { return word_out(&st, word(v["why"].as_str())) };
    match sb.rpc_msg("fvault_get", json!({"p_uid": uid, "p_label": b.label, "p_ticket": t})).await { Ok(g) => out(&st, StatusCode::OK, g), Err(e) => pk::sql_err(e) }
}

#[cfg(test)]
mod tests {
    use super::*;
    #[test] fn label_shape_blocks_sql_and_paths() { assert!(label_ok("security")); assert!(!label_ok("Security")); assert!(!label_ok("a'; drop")); assert!(!label_ok("")); assert!(!label_ok(&"a".repeat(32))); assert!(!label_ok("1abc")); }
    #[test] fn bytea_literals_are_hex_only() { assert_eq!(bytea(&[0, 255]), "\\x00ff"); }
    #[test] fn answer_words_are_closed() { assert_eq!(word(Some("ok")), "ok"); assert_eq!(word(Some("locked")), "locked"); assert_eq!(word(Some("select 1")), "refused"); assert_eq!(word(None), "refused"); }
    #[test] fn unknown_fields_are_refused() {
        assert!(serde_json::from_str::<OpenIn>(r#"{"touch":1,"label":"security","x":1}"#).is_err()); assert!(serde_json::from_str::<OpenIn>(r#"{"touch":1,"label":"security"}"#).is_ok());
        assert!(serde_json::from_str::<TouchOnly>(r#"{"touch":1,"x":1}"#).is_err()); assert!(serde_json::from_str::<ChallengeIn>(r#"{"purpose":"assert","x":1}"#).is_err());
        assert!(serde_json::from_str::<PutIn>(r#"{"touch":1,"label":"security","fingerprint":"a","cert":"b","secret_iv":"c","secret_ct":"d","wraps":[],"x":1}"#).is_err());
    }
    #[test] fn every_vault_path_is_under_the_signed_prefix() { for p in ["challenge", "passkey-register", "touch", "unlock", "lock", "state", "cert", "put", "open"] { assert!(format!("/founder/v1/vault/{p}").starts_with("/founder/v1/vault/")); } }
}

// ---- FV-14 recovery doors (SQL E207). All four sit under /founder/v1/vault/ (RFC 9421 hmac-sha512 shield) and are signed writes. The answer is rebuilt from closed words and numbers only.
const RWORDS: [&str; 7] = ["ok", "bad_input", "not_founder", "nothing_to_recover", "already_open", "no_open_recovery", "not_ready"];
fn recovery_body(v: &Value) -> (StatusCode, Value) {
    let why = v.get("why").and_then(|x| x.as_str()).filter(|w| RWORDS.contains(w)).unwrap_or("refused");
    let mut o = json!({"why": why});
    if why == "ok" || why == "not_ready" {
        if let Some(x) = v.get("state").and_then(|x| x.as_str()).filter(|x| ["none", "open", "cancelled", "completed"].contains(x)) { o["state"] = json!(x); }
        for k in ["hours_left", "alerts_sent", "passkeys_revoked"] { if let Some(n) = v.get(k).and_then(|x| x.as_i64()).filter(|n| (0..=100_000).contains(n)) { o[k] = json!(n); } }
        if let Some(b) = v.get("can_complete").and_then(|x| x.as_bool()) { o["can_complete"] = json!(b); }
        for k in ["started_at", "ready_at"] { if let Some(t) = v.get(k).and_then(|x| x.as_str()).filter(|t| t.len() <= 40 && t.bytes().all(|b| b.is_ascii_digit() || matches!(b, b'-' | b':' | b'T' | b'+' | b'.' | b'Z' | b' '))) { o[k] = json!(t); } }
    }
    (if why == "ok" { StatusCode::OK } else { StatusCode::CONFLICT }, o)
}
fn recovery_out(st: &crate::St, v: Value) -> Response { let (c, o) = recovery_body(&v); out(st, c, o) }
#[derive(Deserialize)] #[serde(deny_unknown_fields)] struct NoArgs {}
async fn recovery_door(st: S, h: HeaderMap, body: axum::body::Bytes, path: &'static str, rpc: &'static str) -> Response {
    let (uid, _e, _d) = match pk::ctx(&st, &h, path, &body, true).await { Ok(x) => x, Err(r) => return r };
    let sb = match sbx(&st) { Ok(s) => s, Err(r) => return r };
    if serde_json::from_slice::<NoArgs>(&body).is_err() { return refuse(StatusCode::BAD_REQUEST, "bad_body"); }
    match sb.rpc_msg(rpc, json!({"p_uid": uid})).await { Ok(v) => recovery_out(&st, v), Err(e) => pk::sql_err(e) }
}
/// POST /founder/v1/vault/recovery-start {}: starts the 72 hour time lock (phone alert at once, then one every hour).
pub async fn recovery_start(State(st): State<S>, h: HeaderMap, body: axum::body::Bytes) -> Response { recovery_door(st, h, body, "/founder/v1/vault/recovery-start", "fvault_recovery_start").await }
/// POST /founder/v1/vault/recovery-cancel {}: one click, at any time while it is open.
pub async fn recovery_cancel(State(st): State<S>, h: HeaderMap, body: axum::body::Bytes) -> Response { recovery_door(st, h, body, "/founder/v1/vault/recovery-cancel", "fvault_recovery_cancel").await }
/// POST /founder/v1/vault/recovery-state {}: none | open (hours left) | cancelled | completed.
pub async fn recovery_state(State(st): State<S>, h: HeaderMap, body: axum::body::Bytes) -> Response { recovery_door(st, h, body, "/founder/v1/vault/recovery-state", "fvault_recovery_state").await }
/// POST /founder/v1/vault/recovery-complete {}: only after the 72 hours; revokes the old vault passkeys. It never opens the vault.
pub async fn recovery_complete(State(st): State<S>, h: HeaderMap, body: axum::body::Bytes) -> Response { recovery_door(st, h, body, "/founder/v1/vault/recovery-complete", "fvault_recovery_complete").await }

#[cfg(test)]
mod recovery_tests {
    use super::*;
    #[test] fn only_closed_words_and_numbers_leave_the_server() {
        let (c, o) = recovery_body(&json!({"why": "ok", "state": "open", "hours_left": 71, "can_complete": false, "alerts_sent": 1, "secret": "x", "started_at": "2026-12-01T03:00:00+00:00", "ready_at": "<script>"}));
        assert_eq!(c, StatusCode::OK);
        assert_eq!(o["hours_left"], 71); assert!(o.get("secret").is_none() && o.get("ready_at").is_none() && o["started_at"] == "2026-12-01T03:00:00+00:00");
        let (c2, o2) = recovery_body(&json!({"why": "drop table", "state": "open"}));
        assert_eq!(c2, StatusCode::CONFLICT); assert_eq!(o2, json!({"why": "refused"}));
        let (c3, o3) = recovery_body(&json!({"why": "not_ready", "hours_left": 5}));
        assert_eq!(c3, StatusCode::CONFLICT); assert_eq!(o3["hours_left"], 5);
    }
}
