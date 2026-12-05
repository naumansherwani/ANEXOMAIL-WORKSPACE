// ANEXOMAIL ADMIN DESK vault.rs (B12 sealed vault, 30 Nov 2026): the doors of the SEALED VAULT of a restricted mailbox (security@). Rust + Axum + Tokio, Rule 52 (sealed router, live Desk session, DBSC).
// SQL: AD49 (ciphertext tables) + AD50 (passkey challenge, touch, doors). Every path is under /desk/v1/vault/, so the guard (signed.rs) REQUIRES the literal RFC 9421 signature with hmac-sha512 (http_sig.rs).
// WHAT THE SERVER NEVER SEES: the private key, the data key, the PRF output. It stores and returns CIPHERTEXT and public passkey data only. The open ticket never leaves this process: `open` burns a fresh passkey touch,
// gets the ticket from the database and uses it in the same call.
// RULE 52 COMBO: S = sha512 signed requests + sealed answers; M = no mail path; L = the database writes ids and counts only (this file writes nothing secret to the log).
use crate::bridge::owner;
use crate::door::{lit, rows};
use crate::passkey::{self, hex_dec, hex_enc, b64u};
use axum::{body::Bytes, http::{header, HeaderMap, StatusCode}, response::{IntoResponse, Response}};
use serde::Deserialize;

fn out(status: StatusCode, body: String) -> Response { (status, [(header::CONTENT_TYPE, "application/json"), (header::CACHE_CONTROL, "no-store")], body).into_response() }
fn err(status: StatusCode, e: &str) -> Response { out(status, serde_json::json!({"error": e}).to_string()) }
fn local_ok(s: &str) -> bool { (1..=40).contains(&s.len()) && s.bytes().all(|b| b.is_ascii_lowercase() || b.is_ascii_digit() || matches!(b, b'.' | b'_' | b'-')) }
fn bytea(b: &[u8]) -> String { format!("'\\x{}'::bytea", hex_enc(b)) }
const PUT_WORDS: [&str; 11] = ["ok", "bad_input", "no_such_address", "not_restricted", "no_matching_key", "needs_two_credentials", "duplicate_credential", "no_fresh_touch", "bad_ticket", "rate_limited", "refused"];
pub fn word(raw: Option<&str>) -> &'static str { raw.and_then(|w| PUT_WORDS.iter().find(|x| **x == w).copied()).unwrap_or("refused") }
async fn one(c: &tokio_postgres::Client, q: &str) -> Option<String> { rows(c, q).await.ok().and_then(|v| v.first().and_then(|r| r.get(0)).map(str::to_string)) }
fn parse(body: &Bytes) -> Option<serde_json::Value> { if body.len() > 60 * 1024 { None } else { serde_json::from_slice(body).ok() } }

#[derive(Deserialize)] #[serde(deny_unknown_fields)] struct ChallengeIn { purpose: String }
/// POST /desk/v1/vault/challenge {purpose: register|assert} -> {challenge: hex}
pub async fn challenge(h: HeaderMap, body: Bytes) -> Response {
    let (c, o) = match owner(&h).await { Ok(x) => x, Err(r) => return r };
    let Ok(b) = serde_json::from_slice::<ChallengeIn>(&body) else { return err(StatusCode::BAD_REQUEST, "bad_body") };
    if !matches!(b.purpose.as_str(), "register" | "assert") { return err(StatusCode::BAD_REQUEST, "bad_body"); }
    let Some(j) = one(&c, &format!("select desk.passkey_challenge('{o}'::uuid, {})::text", lit(&b.purpose))).await else { return err(StatusCode::SERVICE_UNAVAILABLE, "data_unavailable") };
    let v: serde_json::Value = serde_json::from_str(&j).unwrap_or_default();
    if v["why"] == "ok" { out(StatusCode::OK, serde_json::json!({"challenge": v["challenge"]}).to_string()) } else { out(StatusCode::CONFLICT, serde_json::json!({"outcome": v["why"].as_str().filter(|w| matches!(*w, "rate_limited" | "not_owner" | "bad_input")).unwrap_or("refused")}).to_string()) }
}

#[derive(Deserialize)] #[serde(deny_unknown_fields)] struct RegisterIn { challenge: String, credential_id: String, client_data_json: String, authenticator_data: String, public_key_spki: String, prf: bool, label: String }
/// POST /desk/v1/vault/passkey-register: checks the create ceremony here (WebAuthn 7.1), the database stores the key.
pub async fn register(h: HeaderMap, body: Bytes) -> Response {
    let (c, o) = match owner(&h).await { Ok(x) => x, Err(r) => return r };
    if body.len() > 16 * 1024 { return err(StatusCode::PAYLOAD_TOO_LARGE, "too_large"); }
    let Ok(b) = serde_json::from_slice::<RegisterIn>(&body) else { return err(StatusCode::BAD_REQUEST, "bad_body") };
    let (Some(cred), Some(cd), Some(ad), Some(spki)) = (b64u(&b.credential_id), b64u(&b.client_data_json), b64u(&b.authenticator_data), b64u(&b.public_key_spki)) else { return err(StatusCode::BAD_REQUEST, "bad_body") };
    let point = match passkey::verify_registration(passkey::rp_id(), &passkey::origin(), &b.challenge, &cd, &ad, &spki, &cred) { Ok(p) => p, Err(w) => return out(StatusCode::FORBIDDEN, serde_json::json!({"outcome": w}).to_string()) };
    let q = format!("select desk.passkey_register('{o}'::uuid, {}, {}, {}, {}, {})", bytea(&cred), bytea(&point), b.prf, lit(&b.label), lit(&b.challenge));
    let w = one(&c, &q).await;
    let w = match w.as_deref() { Some("ok") => "ok", Some("duplicate") => "duplicate", Some("too_many") => "too_many", Some("bad_challenge") => "bad_challenge", Some("bad_input") => "bad_input", Some("not_owner") => "not_owner", _ => "refused" };
    out(if w == "ok" { StatusCode::OK } else { StatusCode::CONFLICT }, serde_json::json!({"outcome": w}).to_string())
}

#[derive(Deserialize)] #[serde(deny_unknown_fields)] struct TouchIn { challenge: String, credential_id: String, client_data_json: String, authenticator_data: String, signature: String }
/// POST /desk/v1/vault/touch: verifies the assertion (WebAuthn 7.2, ES256) against the stored key, then the database records ONE fresh touch (55 s, once). -> {touch: id}
pub async fn touch(h: HeaderMap, body: Bytes) -> Response {
    let (c, o) = match owner(&h).await { Ok(x) => x, Err(r) => return r };
    if body.len() > 16 * 1024 { return err(StatusCode::PAYLOAD_TOO_LARGE, "too_large"); }
    let Ok(b) = serde_json::from_slice::<TouchIn>(&body) else { return err(StatusCode::BAD_REQUEST, "bad_body") };
    let (Some(cred), Some(cd), Some(ad), Some(sig)) = (b64u(&b.credential_id), b64u(&b.client_data_json), b64u(&b.authenticator_data), b64u(&b.signature)) else { return err(StatusCode::BAD_REQUEST, "bad_body") };
    let Some(j) = one(&c, &format!("select desk.passkey_credential('{o}'::uuid, {})::text", bytea(&cred))).await else { return err(StatusCode::SERVICE_UNAVAILABLE, "data_unavailable") };
    let v: serde_json::Value = serde_json::from_str(&j).unwrap_or_default();
    let Some(point) = v["public_key"].as_str().and_then(hex_dec) else { return out(StatusCode::FORBIDDEN, r#"{"outcome":"no_credential"}"#.into()) };
    let count = match passkey::verify_assertion(&point, passkey::rp_id(), &passkey::origin(), &b.challenge, &cd, &ad, &sig) { Ok(n) => n, Err(w) => return out(StatusCode::FORBIDDEN, serde_json::json!({"outcome": w}).to_string()) };
    let Some(j) = one(&c, &format!("select desk.passkey_assert('{o}'::uuid, {}, {count}, {})::text", bytea(&cred), lit(&b.challenge))).await else { return err(StatusCode::SERVICE_UNAVAILABLE, "data_unavailable") };
    let v: serde_json::Value = serde_json::from_str(&j).unwrap_or_default();
    match v["touch"].as_i64() { Some(t) if v["why"] == "ok" => out(StatusCode::OK, serde_json::json!({"touch": t}).to_string()), _ => out(StatusCode::CONFLICT, serde_json::json!({"outcome": v["why"].as_str().filter(|w| matches!(*w, "bad_challenge" | "no_credential" | "counter_back" | "bad_input")).unwrap_or("refused")}).to_string()) }
}

#[derive(Deserialize)] #[serde(deny_unknown_fields)] struct StateIn { local: String }
/// POST /desk/v1/vault/state {local}: the vault state (none | active, version, number of passkeys, AAD) + this owner's passkeys (credential id, PRF flag, label) so the browser can ask the right authenticators.
pub async fn state(h: HeaderMap, body: Bytes) -> Response {
    let (c, o) = match owner(&h).await { Ok(x) => x, Err(r) => return r };
    let Ok(b) = serde_json::from_slice::<StateIn>(&body) else { return err(StatusCode::BAD_REQUEST, "bad_body") };
    if !local_ok(&b.local) { return err(StatusCode::BAD_REQUEST, "bad_body"); }
    let (Some(v), Some(p)) = (one(&c, &format!("select desk.key_vault_state({})::text", lit(&b.local))).await, one(&c, &format!("select desk.passkey_list('{o}'::uuid)::text")).await) else { return err(StatusCode::SERVICE_UNAVAILABLE, "data_unavailable") };
    out(StatusCode::OK, format!("{{\"vault\":{v},\"passkeys\":{p}}}"))
}

#[derive(Deserialize)] #[serde(deny_unknown_fields)] struct PutIn { touch: i64, local: String, cert_sha256: String, secret_iv: String, secret_ct: String, wraps: serde_json::Value }
/// POST /desk/v1/vault/put: the browser's sealed vault (ciphertext + one wrapped data key per passkey). Needs one fresh touch. The server cannot open what it stores.
pub async fn put(h: HeaderMap, body: Bytes) -> Response {
    let (c, o) = match crate::vault_gate::require_open(&h).await { Ok(x) => x, Err(r) => return r };
    let Some(v) = parse(&body) else { return err(StatusCode::BAD_REQUEST, "bad_body") };
    let Ok(b) = serde_json::from_value::<PutIn>(v) else { return err(StatusCode::BAD_REQUEST, "bad_body") };
    let (Some(sha), Some(iv), Some(ct)) = (hex_dec(&b.cert_sha256), hex_dec(&b.secret_iv), b64u(&b.secret_ct)) else { return err(StatusCode::BAD_REQUEST, "bad_body") };
    if b.touch < 1 || !local_ok(&b.local) || !b.wraps.is_array() { return err(StatusCode::BAD_REQUEST, "bad_body"); }
    let q = format!("select desk.key_vault_put_touch('{o}'::uuid, {}, {}, {}, {}, {}, {}::jsonb)", b.touch, lit(&b.local), bytea(&sha), bytea(&iv), bytea(&ct), lit(&b.wraps.to_string()));
    let w = word(one(&c, &q).await.as_deref());
    out(if w == "ok" { StatusCode::OK } else { StatusCode::CONFLICT }, serde_json::json!({"outcome": w}).to_string())
}

#[derive(Deserialize)] #[serde(deny_unknown_fields)] struct PublishIn { touch: i64, local: String, fingerprint: String, cert: String }
/// POST /desk/v1/vault/publish: one fresh touch publishes the PUBLIC certificate of a restricted mailbox in the key log (AD51 + AD48 refuse secret packets and armor), then the Desk signs the new key log head (classic + ML-DSA).
pub async fn publish(h: HeaderMap, body: Bytes) -> Response {
    let (c, o) = match crate::vault_gate::require_open(&h).await { Ok(x) => x, Err(r) => return r };
    let Ok(b) = serde_json::from_slice::<PublishIn>(&body) else { return err(StatusCode::BAD_REQUEST, "bad_body") };
    let Some(cert) = b64u(&b.cert) else { return err(StatusCode::BAD_REQUEST, "bad_body") };
    if b.touch < 1 || !local_ok(&b.local) || b.fingerprint.len() != 64 || !b.fingerprint.bytes().all(|x| x.is_ascii_digit() || (b'a'..=b'f').contains(&x)) || cert.len() < 64 || cert.len() > 200_000 { return err(StatusCode::BAD_REQUEST, "bad_body"); }
    let q = format!("select desk.key_vault_publish_touch('{o}'::uuid, {}, {}, {}, {})", b.touch, lit(&b.local), lit(&b.fingerprint), bytea(&cert));
    let w = publish_word(one(&c, &q).await.as_deref());
    if w != "ok" { return out(StatusCode::CONFLICT, serde_json::json!({"outcome": w}).to_string()); }
    let Some(s) = crate::signed::signer() else { return out(StatusCode::OK, serde_json::json!({"outcome": "ok", "head": "unsigned"}).to_string()) };
    let (line, code) = crate::wkd::head_both(&c, s).await;
    out(StatusCode::OK, serde_json::json!({"outcome": "ok", "head": if code == 0 { "signed" } else { "owed" }, "note": line.chars().take(120).collect::<String>()}).to_string())
}
const PUBLISH_WORDS: [&str; 9] = ["ok", "bad_input", "no_such_address", "not_restricted", "no_fresh_touch", "secret_key", "armored", "already_published", "refused"];
pub fn publish_word(raw: Option<&str>) -> &'static str { raw.and_then(|w| PUBLISH_WORDS.iter().find(|x| **x == w).copied()).unwrap_or("refused") }

#[derive(Deserialize)] #[serde(deny_unknown_fields)] struct RenewIn { touch: i64, local: String, fingerprint: String, cert: String }
/// POST /desk/v1/vault/renew (BL-R3A0-MIGRATE MIG-4d part 2, SQL AD63): when no key of the served address can open the sealed vault, ONE fresh touch retires the old key (rotate event in the key log) so a NEW vault can be sealed on this address. Open Vault gate first; a working vault is refused.
pub async fn renew(h: HeaderMap, body: Bytes) -> Response {
    let (c, o) = match crate::vault_gate::require_open(&h).await { Ok(x) => x, Err(r) => return r };
    let Ok(b) = serde_json::from_slice::<RenewIn>(&body) else { return err(StatusCode::BAD_REQUEST, "bad_body") };
    let Some(cert) = b64u(&b.cert) else { return err(StatusCode::BAD_REQUEST, "bad_body") };
    if b.touch < 1 || !local_ok(&b.local) || b.fingerprint.len() != 64 || !b.fingerprint.bytes().all(|x| x.is_ascii_digit() || (b'a'..=b'f').contains(&x)) || cert.len() < 64 || cert.len() > 200_000 { return err(StatusCode::BAD_REQUEST, "bad_body"); }
    let q = format!("select desk.fadm_vault_renew_touch('{o}'::uuid, {}, {}, {}, {})", b.touch, lit(&b.local), lit(&b.fingerprint), bytea(&cert));
    let w = renew_word(tokio::time::timeout(std::time::Duration::from_secs(10), one(&c, &q)).await.ok().flatten().as_deref());
    if w != "ok" { return out(StatusCode::CONFLICT, serde_json::json!({"outcome": w}).to_string()); }
    let Some(s) = crate::signed::signer() else { return out(StatusCode::OK, serde_json::json!({"outcome": "ok", "head": "unsigned"}).to_string()) };
    let (line, code) = crate::wkd::head_both(&c, s).await;
    out(StatusCode::OK, serde_json::json!({"outcome": "ok", "head": if code == 0 { "signed" } else { "owed" }, "note": line.chars().take(120).collect::<String>()}).to_string())
}
const RENEW_WORDS: [&str; 14] = ["ok", "bad_input", "not_owner", "no_such_address", "not_restricted", "no_active_key", "no_vault", "vault_openable_here", "needs_two_keys", "no_fresh_touch", "same_key", "secret_key", "armored", "refused"];
pub fn renew_word(raw: Option<&str>) -> &'static str { raw.and_then(|w| RENEW_WORDS.iter().find(|x| **x == w).copied()).unwrap_or("refused") }

#[derive(Deserialize)] #[serde(deny_unknown_fields)] struct RenewStatusIn { local: String }
/// POST /desk/v1/vault/renew/status {local}: what the Vault screen must do next on the served address (openable, needs_keys, renew, no_vault, no_key): words and counts only, never a key.
pub async fn renew_status(h: HeaderMap, body: Bytes) -> Response {
    let (c, o) = match crate::vault_gate::require_open(&h).await { Ok(x) => x, Err(r) => return r };
    let Ok(b) = serde_json::from_slice::<RenewStatusIn>(&body) else { return err(StatusCode::BAD_REQUEST, "bad_body") };
    if !local_ok(&b.local) { return err(StatusCode::BAD_REQUEST, "bad_body"); }
    let Some(j) = tokio::time::timeout(std::time::Duration::from_secs(5), one(&c, &format!("select desk.fadm_vault_renew_status('{o}'::uuid, {})::text", lit(&b.local)))).await.ok().flatten() else { return err(StatusCode::SERVICE_UNAVAILABLE, "data_unavailable") };
    let v: serde_json::Value = serde_json::from_str(&j).unwrap_or_default();
    if v["why"] != "ok" { return out(StatusCode::CONFLICT, serde_json::json!({"outcome": renew_word(v["why"].as_str())}).to_string()); }
    let st = v["state"].as_str().filter(|s| matches!(*s, "no_key" | "no_vault" | "openable" | "needs_keys" | "renew")).unwrap_or("refused");
    out(StatusCode::OK, serde_json::json!({"state": st, "served": v["served"], "keys_here": v["keys_here"], "wrapped_here": v["wrapped_here"], "vault_version": v["vault_version"], "needs_keys": v["needs_keys"]}).to_string())
}

#[derive(Deserialize)] #[serde(deny_unknown_fields)] struct RenewHistoryIn { local: String }
/// POST /desk/v1/vault/renew/history {local} (BL-R3A0-MIGRATE MIG-4d part 3, SQL AD64): pending = a renewal was left half-finished (the screen shows Finish making your vault); rows = the last 20 renewals,
/// each with its UTC time, the served address, the last 8 characters of the old and new key and whether the new key got its sealed vault. Open Vault gate first; closed shape, never a whole key.
pub async fn renew_history(h: HeaderMap, body: Bytes) -> Response {
    let (c, o) = match crate::vault_gate::require_open(&h).await { Ok(x) => x, Err(r) => return r };
    let Ok(b) = serde_json::from_slice::<RenewHistoryIn>(&body) else { return err(StatusCode::BAD_REQUEST, "bad_body") };
    if !local_ok(&b.local) { return err(StatusCode::BAD_REQUEST, "bad_body"); }
    let Some(j) = tokio::time::timeout(std::time::Duration::from_secs(5), one(&c, &format!("select desk.fadm_vault_renew_history('{o}'::uuid, {})::text", lit(&b.local)))).await.ok().flatten() else { return err(StatusCode::SERVICE_UNAVAILABLE, "data_unavailable") };
    let v: serde_json::Value = serde_json::from_str(&j).unwrap_or_default();
    if v["why"] != "ok" { return out(StatusCode::CONFLICT, serde_json::json!({"outcome": renew_word(v["why"].as_str())}).to_string()); }
    out(StatusCode::OK, serde_json::json!({"pending": v["pending"].as_bool() == Some(true), "rows": history_rows(&v["rows"])}).to_string())
}
/// Closed shape of one history row: anything that does not fit is dropped, never passed through.
pub fn history_rows(rows: &serde_json::Value) -> Vec<serde_json::Value> {
    let hex8 = |s: &str| s.len() == 8 && s.bytes().all(|x| x.is_ascii_digit() || (b'a'..=b'f').contains(&x));
    let host = |s: &str| !s.is_empty() && s.len() <= 253 && s.bytes().all(|x| x.is_ascii_lowercase() || x.is_ascii_digit() || x == b'.' || x == b'-');
    let at = |s: &str| s.len() == 20 && s.ends_with('Z') && s.as_bytes().get(10) == Some(&b'T');
    rows.as_array().map(|a| a.iter().take(20).filter_map(|r| {
        let (t, sv, oe, ne) = (r["at"].as_str()?, r["served"].as_str()?, r["old_end"].as_str()?, r["new_end"].as_str()?);
        if !at(t) || !host(sv) || !hex8(oe) || !hex8(ne) { return None; }
        let ov = r["old_version"].as_i64().filter(|x| *x >= 1 && *x < 1_000_000)?;
        Some(serde_json::json!({"at": t, "served": sv, "old_end": oe, "new_end": ne, "old_version": ov, "sealed": r["sealed"].as_bool() == Some(true)}))
    }).collect()).unwrap_or_default()
}

#[derive(Deserialize)] #[serde(deny_unknown_fields)] struct OpenIn { touch: i64, local: String }
/// POST /desk/v1/vault/open: burns one fresh touch, gets the single-use ticket from the database and reads the vault with it in the same call. The ticket is never sent to the browser.
pub async fn open(h: HeaderMap, body: Bytes) -> Response {
    let (c, o) = match crate::vault_gate::require_open(&h).await { Ok(x) => x, Err(r) => return r };
    let Ok(b) = serde_json::from_slice::<OpenIn>(&body) else { return err(StatusCode::BAD_REQUEST, "bad_body") };
    if b.touch < 1 || !local_ok(&b.local) { return err(StatusCode::BAD_REQUEST, "bad_body"); }
    let Some(j) = one(&c, &format!("select desk.key_vault_open_ticket('{o}'::uuid, {}, {})::text", b.touch, lit(&b.local))).await else { return err(StatusCode::SERVICE_UNAVAILABLE, "data_unavailable") };
    let v: serde_json::Value = serde_json::from_str(&j).unwrap_or_default();
    let Some(t) = v["ticket"].as_str().filter(|t| t.len() == 64 && t.bytes().all(|b| b.is_ascii_hexdigit())) else {
        return out(StatusCode::CONFLICT, serde_json::json!({"outcome": word(v["why"].as_str())}).to_string());
    };
    match one(&c, &format!("select desk.key_vault_get({}, {})::text", lit(&b.local), lit(t))).await {
        Some(g) => out(StatusCode::OK, g),
        None => err(StatusCode::SERVICE_UNAVAILABLE, "data_unavailable"),
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    #[test] fn local_part_shape_blocks_sql_and_paths() { assert!(local_ok("security")); assert!(!local_ok("Security")); assert!(!local_ok("a'; drop")); assert!(!local_ok("")); assert!(!local_ok(&"a".repeat(41))); }
    #[test] fn bytea_literals_are_hex_only() { assert_eq!(bytea(&[0, 255]), "'\\x00ff'::bytea"); }
    #[test] fn publish_words_are_closed() { assert_eq!(publish_word(Some("secret_key")), "secret_key"); assert_eq!(publish_word(Some("drop table")), "refused"); assert_eq!(publish_word(None), "refused"); }
    #[test] fn publish_body_refuses_unknown_fields() { assert!(serde_json::from_str::<PublishIn>(r#"{"touch":1,"local":"security","fingerprint":"a","cert":"b","x":1}"#).is_err()); }
    #[test] fn history_rows_keep_only_the_closed_shape() {
        let v = serde_json::json!([{"at":"2026-12-06T10:00:00Z","served":"commandcenteros.anexomail.com","old_end":"a1b2c3d4","new_end":"00ff00ff","old_version":3,"sealed":true,"extra":"x"},
            {"at":"2026-12-06T10:00:00Z","served":"commandcenteros.anexomail.com","old_end":"a1b2c3d4e5","new_end":"00ff00ff","old_version":3,"sealed":true},
            {"at":"bad","served":"x","old_end":"a1b2c3d4","new_end":"00ff00ff","old_version":1}]);
        let r = history_rows(&v); assert_eq!(r.len(), 1); assert!(r[0].get("extra").is_none()); assert_eq!(r[0]["sealed"], true);
        assert!(history_rows(&serde_json::json!("x")).is_empty());
        assert!(serde_json::from_str::<RenewHistoryIn>(r#"{"local":"security","x":1}"#).is_err());
    }
    #[test] fn renew_words_are_closed() { assert_eq!(renew_word(Some("vault_openable_here")), "vault_openable_here"); assert_eq!(renew_word(Some("needs_two_keys")), "needs_two_keys"); assert_eq!(renew_word(Some("x; drop")), "refused"); assert_eq!(renew_word(None), "refused"); }
    #[test] fn renew_body_refuses_unknown_fields() { assert!(serde_json::from_str::<RenewIn>(r#"{"touch":1,"local":"security","fingerprint":"a","cert":"b","x":1}"#).is_err()); assert!(serde_json::from_str::<RenewStatusIn>(r#"{"local":"security","x":1}"#).is_err()); }
    #[test] fn answer_words_are_closed() { assert_eq!(word(Some("ok")), "ok"); assert_eq!(word(Some("no_fresh_touch")), "no_fresh_touch"); assert_eq!(word(Some("select 1")), "refused"); assert_eq!(word(None), "refused"); }
    #[test] fn unknown_fields_are_refused() { assert!(serde_json::from_str::<OpenIn>(r#"{"touch":1,"local":"security","x":1}"#).is_err()); assert!(serde_json::from_str::<OpenIn>(r#"{"touch":1,"local":"security"}"#).is_ok()); }
}
