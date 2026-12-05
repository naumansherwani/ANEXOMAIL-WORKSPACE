// ANEXOMAIL ADMIN DESK vault_gate.rs (SV-3, 1 Dec 2026): the LOCK of the Security Vault folder. Rust + Axum + Tokio, Rule 52 (sealed router, RFC 9421 hmac-sha512 on every path under /desk/v1/vault/, DBSC session).
// SQL: AD52 (owner gate, 5 minute open rows, ML-DSA key table, ledger words). ONLY the owner role ever gets an answer: any other role gets 404 "not_found" (the folder does not exist for an employee), never 403.
// UNLOCK = HYBRID AND: (1) the WebAuthn hardware assertion is verified here (passkey.rs, ES256, classical) AND (2) an ML-DSA-65 signature (FIPS 204, post-quantum) over the same one-time challenge, made in the browser kernel from the passkey PRF;
// the database then burns the touch, checks two passkeys and records the open (5 minutes, bound to this session). LAYERS NOTE: the ML-DSA seed is software-derived, no hardware runs ML-DSA today, so the strength is the layers joined by AND.
// WHAT THE SERVER NEVER SEES: the PRF output, the ML-DSA private key. It stores only the 1952-byte public key. RULE 52 COMBO: S = sha512 signed requests; M = no mail path; L = ids and closed words only in the ledger.
use crate::auth;
use crate::bridge::owner;
use crate::door::{lit, rows, token_of};
use crate::passkey::{self, b64u, hex_dec, hex_enc};
use crate::pq;
use axum::{body::Bytes, http::{header, HeaderMap, StatusCode}, response::{IntoResponse, Response}};
use serde::Deserialize;

pub const CTX_UNLOCK: &[u8] = b"anexo-desk-vault-unlock-v1";
pub const CTX_POP: &[u8] = b"anexo-desk-vault-pop-v1";
const WORDS: [&str; 13] = ["ok", "not_owner", "no_session", "rate_limited", "needs_two_keys", "needs_pq_key", "bad_pq", "needs_dbsc", "no_fresh_touch", "bad_input", "locked", "open", "refused"];

fn out(status: StatusCode, body: String) -> Response { (status, [(header::CONTENT_TYPE, "application/json"), (header::CACHE_CONTROL, "no-store")], body).into_response() }
fn err(status: StatusCode, e: &str) -> Response { out(status, serde_json::json!({"error": e}).to_string()) }
/// The folder does not exist for anyone but the owner: the same answer as an unknown path.
fn hidden() -> Response { err(StatusCode::NOT_FOUND, "not_found") }
pub fn word(raw: Option<&str>) -> &'static str { raw.and_then(|w| WORDS.iter().find(|x| **x == w).copied()).unwrap_or("refused") }
fn bytea(b: &[u8]) -> String { format!("'\\x{}'::bytea", hex_enc(b)) }
async fn one(c: &tokio_postgres::Client, q: &str) -> Option<String> { rows(c, q).await.ok().and_then(|v| v.first().and_then(|r| r.get(0)).map(str::to_string)) }
fn th_of(h: &HeaderMap) -> Option<String> { token_of(h).map(|t| hex_enc(&auth::token_hash(&t))) }
/// The message an unlock signature covers (the same bytes the browser kernel signs: vault_lock.rs unlock_msg).
pub fn unlock_msg(challenge: &[u8]) -> Vec<u8> { let mut v = b"unlock|".to_vec(); v.extend_from_slice(challenge); v }
pub fn pop_msg(touch: i64) -> Vec<u8> { let mut v = b"register|".to_vec(); v.extend_from_slice(&touch.to_be_bytes()); v }

/// True only for an owner whose session has an open, unexpired, unlocked vault right now. Used by every door that serves Security Vault content (health, key log, sealed vault).
pub async fn open_for(c: &tokio_postgres::Client, o: &str, h: &HeaderMap) -> bool {
    let Some(th) = th_of(h) else { return false };
    one(c, &format!("select desk.fadm_vault_gate('{o}'::uuid, '\\x{th}'::bytea)::text")).await.as_deref() == Some("true")
}
/// The door guard: Err(404) for a non-owner or an unknown caller, Err(423 Locked) for the owner while the vault is closed.
pub async fn require_open(h: &HeaderMap) -> Result<(std::sync::Arc<tokio_postgres::Client>, String), Response> {
    let (c, o) = owner(h).await?;
    let Some(th) = th_of(h) else { return Err(hidden()) };
    let Some(s) = one(&c, &format!("select desk.fadm_vault_status('{o}'::uuid, '\\x{th}'::bytea)::text")).await else { return Err(err(StatusCode::SERVICE_UNAVAILABLE, "data_unavailable")) };
    let v: serde_json::Value = serde_json::from_str(&s).unwrap_or_default();
    if v["owner"] != true { return Err(hidden()); }
    if v["open"] != true { return Err(err(StatusCode::LOCKED, "locked")); }
    // BL-29CC1-EXECWORD step 2: every door behind the vault also asks the hierarchy (AD60). The fixed owner role AND the chairman level must both say yes; a silent database keeps the door shut.
    match crate::level::can(&c, &o, "vault.open").await { Some(true) => {} Some(false) => return Err(hidden()), None => return Err(err(StatusCode::SERVICE_UNAVAILABLE, "data_unavailable")) }
    Ok((c, o))
}

/// POST /desk/v1/vault/lock/status {} -> {owner, open, seconds_left, keys, needs_keys, pq_key}. A non-owner gets 404.
pub async fn status(h: HeaderMap, _b: Bytes) -> Response {
    let (c, o) = match owner(&h).await { Ok(x) => x, Err(r) => return r };
    let Some(th) = th_of(&h) else { return hidden() };
    let Some(s) = one(&c, &format!("select desk.fadm_vault_status('{o}'::uuid, '\\x{th}'::bytea)::text")).await else { return err(StatusCode::SERVICE_UNAVAILABLE, "data_unavailable") };
    let v: serde_json::Value = serde_json::from_str(&s).unwrap_or_default();
    if v["owner"] != true { return hidden(); }
    out(StatusCode::OK, v.to_string())
}

#[derive(Deserialize)] #[serde(deny_unknown_fields)] struct PqRegIn { touch: i64, pq_public: String, pop: String }
/// POST /desk/v1/vault/lock/pq-register {touch, pq_public hex, pop hex}: the owner registers the ML-DSA-65 public key. Proof of possession (the key signs the touch id) is checked here, the database burns the touch and keeps the key.
pub async fn pq_register(h: HeaderMap, body: Bytes) -> Response {
    let (c, o) = match owner(&h).await { Ok(x) => x, Err(r) => return r };
    let Some(th) = th_of(&h) else { return hidden() };
    if body.len() > 16 * 1024 { return err(StatusCode::PAYLOAD_TOO_LARGE, "too_large"); }
    let Ok(b) = serde_json::from_slice::<PqRegIn>(&body) else { return err(StatusCode::BAD_REQUEST, "bad_body") };
    let (Some(pk), Some(pop)) = (hex_dec(&b.pq_public), hex_dec(&b.pop)) else { return err(StatusCode::BAD_REQUEST, "bad_body") };
    if b.touch < 1 { return err(StatusCode::BAD_REQUEST, "bad_body"); }
    if !pq::verify_ctx(&pk, &pop_msg(b.touch), &pop, CTX_POP) { return out(StatusCode::FORBIDDEN, r#"{"outcome":"bad_pq"}"#.into()); }
    let q = format!("select (desk.fadm_vault_pq_register('{o}'::uuid, {}, '\\x{th}'::bytea, {})) ->> 'why'", b.touch, bytea(&pk));
    let w = word(one(&c, &q).await.as_deref());
    if w == "not_owner" { return hidden(); }
    out(if w == "ok" { StatusCode::OK } else { StatusCode::CONFLICT }, serde_json::json!({"outcome": w}).to_string())
}

#[derive(Deserialize)] #[serde(deny_unknown_fields)] struct UnlockIn { challenge: String, credential_id: String, client_data_json: String, authenticator_data: String, signature: String, pq_sig: String, #[serde(default)] keep: bool }
/// POST /desk/v1/vault/unlock: WebAuthn assertion AND ML-DSA-65 signature over the same challenge. Both must be valid; the database decides the rest (two keys, rate limit, session, one fresh touch).
pub async fn unlock(h: HeaderMap, body: Bytes) -> Response {
    let (c, o) = match owner(&h).await { Ok(x) => x, Err(r) => return r };
    let Some(th) = th_of(&h) else { return hidden() };
    if body.len() > 32 * 1024 { return err(StatusCode::PAYLOAD_TOO_LARGE, "too_large"); }
    let Ok(b) = serde_json::from_slice::<UnlockIn>(&body) else { return err(StatusCode::BAD_REQUEST, "bad_body") };
    let (Some(cred), Some(cd), Some(ad), Some(sig), Some(pqsig), Some(ch)) = (b64u(&b.credential_id), b64u(&b.client_data_json), b64u(&b.authenticator_data), b64u(&b.signature), hex_dec(&b.pq_sig), hex_dec(&b.challenge)) else { return err(StatusCode::BAD_REQUEST, "bad_body") };
    let Some(st) = one(&c, &format!("select desk.fadm_vault_status('{o}'::uuid, '\\x{th}'::bytea)::text")).await else { return err(StatusCode::SERVICE_UNAVAILABLE, "data_unavailable") };
    if serde_json::from_str::<serde_json::Value>(&st).unwrap_or_default()["owner"] != true { return hidden(); }
    // (1) classical half: the hardware assertion
    let Some(j) = one(&c, &format!("select desk.passkey_credential('{o}'::uuid, {})::text", bytea(&cred))).await else { return err(StatusCode::SERVICE_UNAVAILABLE, "data_unavailable") };
    let v: serde_json::Value = serde_json::from_str(&j).unwrap_or_default();
    let Some(point) = v["public_key"].as_str().and_then(hex_dec) else { return out(StatusCode::FORBIDDEN, r#"{"outcome":"no_credential"}"#.into()) };
    let count = match passkey::verify_assertion(&point, passkey::rp_id(), &passkey::origin(), &b.challenge, &cd, &ad, &sig) { Ok(n) => n, Err(w) => return out(StatusCode::FORBIDDEN, serde_json::json!({"outcome": w}).to_string()) };
    // (2) post-quantum half: ML-DSA-65 over the same one-time challenge with the owner's registered public key
    let pq_ok = match one(&c, &format!("select desk.fadm_vault_pq_get('{o}'::uuid)::text")).await.and_then(|s| serde_json::from_str::<serde_json::Value>(&s).ok()) {
        Some(k) if k["why"] == "ok" => k["pq_public"].as_str().and_then(hex_dec).map(|pk| pq::verify_ctx(&pk, &unlock_msg(&ch), &pqsig, CTX_UNLOCK)).unwrap_or(false),
        _ => false };
    let Some(j) = one(&c, &format!("select desk.passkey_assert('{o}'::uuid, {}, {count}, {})::text", bytea(&cred), lit(&b.challenge))).await else { return err(StatusCode::SERVICE_UNAVAILABLE, "data_unavailable") };
    let v: serde_json::Value = serde_json::from_str(&j).unwrap_or_default();
    let Some(touch) = v["touch"].as_i64().filter(|_| v["why"] == "ok") else { return out(StatusCode::CONFLICT, serde_json::json!({"outcome": v["why"].as_str().filter(|w| matches!(*w, "bad_challenge" | "no_credential" | "counter_back" | "bad_input")).unwrap_or("refused")}).to_string()) };
    let q = format!("select desk.fadm_vault_unlock('{o}'::uuid, {touch}, '\\x{th}'::bytea, {pq_ok}, {})::text", b.keep);
    let Some(r) = one(&c, &q).await else { return err(StatusCode::SERVICE_UNAVAILABLE, "data_unavailable") };
    let r: serde_json::Value = serde_json::from_str(&r).unwrap_or_default();
    let w = word(r["why"].as_str());
    if w == "not_owner" { return hidden(); }
    let left = if w == "ok" { r["seconds_left"].as_i64().unwrap_or(300).clamp(0, 43200) } else { 0 };
    out(if w == "ok" { StatusCode::OK } else { StatusCode::CONFLICT }, serde_json::json!({"outcome": w, "seconds_left": left}).to_string())
}

#[derive(Deserialize)] #[serde(deny_unknown_fields)] struct PolicyIn { touch: i64, require_dbsc: bool }
/// POST /desk/v1/vault/lock/policy {touch, require_dbsc}: the owner switches "a device-bound (DBSC) session is required to open the vault" on or off with ONE fresh touch. On only from a device-bound session (no self lock-out).
pub async fn policy(h: HeaderMap, body: Bytes) -> Response {
    let (c, o) = match owner(&h).await { Ok(x) => x, Err(r) => return r };
    let Some(th) = th_of(&h) else { return hidden() };
    let Ok(b) = serde_json::from_slice::<PolicyIn>(&body) else { return err(StatusCode::BAD_REQUEST, "bad_body") };
    if b.touch < 1 { return err(StatusCode::BAD_REQUEST, "bad_body"); }
    let q = format!("select (desk.fadm_vault_policy_set('{o}'::uuid, {}, '\\x{th}'::bytea, {})) ->> 'why'", b.touch, b.require_dbsc);
    let w = word(one(&c, &q).await.as_deref());
    if w == "not_owner" { return hidden(); }
    out(if w == "ok" { StatusCode::OK } else { StatusCode::CONFLICT }, serde_json::json!({"outcome": w}).to_string())
}

/// POST /desk/v1/vault/lock/keep {}: INSIDE the open vault the owner stops the 5 minute timer (kept open up to 12 hours after it opened, no new touch; closed by Lock now, a hidden tab, sign-out or lost device binding). Not open = 423, not the owner = 404.
pub async fn keep(h: HeaderMap) -> Response {
    let (c, o) = match owner(&h).await { Ok(x) => x, Err(r) => return r };
    let Some(th) = th_of(&h) else { return hidden() };
    let Some(r) = one(&c, &format!("select desk.fadm_vault_keep('{o}'::uuid, '\\x{th}'::bytea)::text")).await else { return err(StatusCode::SERVICE_UNAVAILABLE, "data_unavailable") };
    let r: serde_json::Value = serde_json::from_str(&r).unwrap_or_default();
    match r["why"].as_str() {
        Some("not_owner") => hidden(),
        Some("ok") => out(StatusCode::OK, serde_json::json!({"outcome": "ok", "seconds_left": r["seconds_left"].as_i64().unwrap_or(0).clamp(0, 43200)}).to_string()),
        _ => err(StatusCode::LOCKED, "locked"),
    }
}

#[derive(Deserialize)] #[serde(deny_unknown_fields)] struct LockIn { reason: String }
/// POST /desk/v1/vault/lock/lock {reason: user|hidden}: close the vault at once (the screen calls it when the page is hidden or closed).
pub async fn lock(h: HeaderMap, body: Bytes) -> Response {
    let (c, o) = match owner(&h).await { Ok(x) => x, Err(r) => return r };
    let Some(th) = th_of(&h) else { return hidden() };
    let Ok(b) = serde_json::from_slice::<LockIn>(&body) else { return err(StatusCode::BAD_REQUEST, "bad_body") };
    if !matches!(b.reason.as_str(), "user" | "hidden") { return err(StatusCode::BAD_REQUEST, "bad_body"); }
    let Some(r) = one(&c, &format!("select desk.fadm_vault_lock('{o}'::uuid, '\\x{th}'::bytea, {})::text", lit(&b.reason))).await else { return err(StatusCode::SERVICE_UNAVAILABLE, "data_unavailable") };
    let r: serde_json::Value = serde_json::from_str(&r).unwrap_or_default();
    if r["why"] == "not_owner" { return hidden(); }
    out(StatusCode::OK, serde_json::json!({"outcome": "locked"}).to_string())
}

#[cfg(test)]
mod tests {
    use super::*;
    #[test] fn words_are_closed() { assert_eq!(word(Some("ok")), "ok"); assert_eq!(word(Some("DROP TABLE")), "refused"); assert_eq!(word(None), "refused"); assert_eq!(word(Some("needs_pq_key")), "needs_pq_key"); assert_eq!(word(Some("needs_dbsc")), "needs_dbsc"); }
    #[test] fn messages_match_the_kernel() { assert_eq!(unlock_msg(&[1, 2]), b"unlock|\x01\x02".to_vec()); assert_eq!(pop_msg(5), [b"register|".as_slice(), &5i64.to_be_bytes()].concat()); }
    #[test] fn contexts_differ_and_never_verify_across() {
        use fips204::ml_dsa_65 as m; use fips204::traits::{KeyGen, SerDes, Signer};
        let (pk, sk) = m::KG::try_keygen().unwrap(); let pkb = pk.into_bytes();
        let sig = sk.try_sign(&unlock_msg(&[9u8; 32]), CTX_UNLOCK).unwrap();
        assert!(pq::verify_ctx(&pkb, &unlock_msg(&[9u8; 32]), &sig, CTX_UNLOCK));
        assert!(!pq::verify_ctx(&pkb, &unlock_msg(&[9u8; 32]), &sig, CTX_POP), "a registration context never opens");
        assert!(!pq::verify_ctx(&pkb, &unlock_msg(&[8u8; 32]), &sig, CTX_UNLOCK), "another challenge");
        assert!(!pq::verify_ctx(&pkb, &unlock_msg(&[9u8; 32]), &sig, pq::CTX), "the key log context never opens");
        assert!(!pq::verify_ctx(&pkb[..100], b"x", &sig, CTX_UNLOCK));
    }
}
