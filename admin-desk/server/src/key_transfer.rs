// ANEXOMAIL HUB key_transfer.rs (BL-R3A0-MIGRATE MIG-4, 5 Dec 2026; SIDE: ADMIN DESK (RESOLUTION HUB)): the ONE way a Chairman's key reaches the new Hub name.
// SQL: AD61 (fadm_host, fadm_host_state, fadm_key_transfer, fadm_key_transfer_event, table law on fadm_passkey). Rust + Axum + Tokio. Every path is under /desk/v1/vault/, so the guard (signed.rs) REQUIRES the literal
// RFC 9421 signature with hmac-sha512 on the request, and every answer leaves inside the Rule 52 envelope (Ed25519 AND ML-DSA-65, checked by the browser kernel).
// FLOW (NIST SP 800-63B-4 4.1.2.1 + 4.1.2.2): (1) on the OLD name, Security Vault open, one fresh hardware touch -> `start` gives a one-time grant (244 random bits, 10 minutes, single use, SHA-256 only in the database);
// (2) the Hub switches its served name; (3) on the NEW name the Chairman signs in and makes a key there; `enrol` checks the WebAuthn create ceremony against the NEW name (rpIdHash + origin, passkey.rs) and the
// database binds it only through the grant. `cancel` stops an open grant at once. The secret travels in the URL FRAGMENT (never sent to any server, never in a log) and is shown once.
// RULE 52 COMBO: S = sha512 signed requests + signed answers; M = no mail path; L = the ledger keeps grant numbers, names and credential hashes, never the secret.
use crate::bridge::owner;
use crate::door::{lit, rows, token_of};
use crate::passkey::{self, b64u, hex_enc};
use axum::{body::Bytes, http::{header, HeaderMap, StatusCode}, response::{IntoResponse, Response}};
use serde::Deserialize;

/// The closed outcome words of AD61; anything else from the database becomes `refused`.
const WORDS: [&str; 17] = ["ok", "no_change", "bad_input", "not_chairman", "vault_closed", "no_fresh_touch", "unknown_host", "same_host", "already_open", "rate_limited", "wrong_host", "no_grant", "expired", "bad_challenge", "duplicate", "too_many", "nothing_open"];
pub fn word(raw: Option<&str>) -> &'static str { raw.and_then(|w| WORDS.iter().find(|x| **x == w).copied()).unwrap_or("refused") }
fn out(status: StatusCode, body: String) -> Response { (status, [(header::CONTENT_TYPE, "application/json"), (header::CACHE_CONTROL, "no-store")], body).into_response() }
fn err(status: StatusCode, e: &str) -> Response { out(status, serde_json::json!({"error": e}).to_string()) }
fn hidden() -> Response { err(StatusCode::NOT_FOUND, "not_found") }
fn bytea(b: &[u8]) -> String { format!("'\\x{}'::bytea", hex_enc(b)) }
fn th_of(h: &HeaderMap) -> Option<String> { token_of(h).map(|t| hex_enc(&crate::auth::token_hash(&t))) }
async fn one(c: &tokio_postgres::Client, q: &str) -> Option<serde_json::Value> {
    rows(c, q).await.ok().and_then(|v| v.first().and_then(|r| r.get(0)).map(str::to_string)).and_then(|s| serde_json::from_str(&s).ok())
}
fn secret_ok(s: &str) -> bool { s.len() == 64 && s.bytes().all(|b| b.is_ascii_digit() || (b'a'..=b'f').contains(&b)) }
/// The target must be a Hub name of the closed list and not the name this process serves.
pub fn target_ok(to: &str) -> bool { crate::hostcfg::KNOWN.contains(&to) && to != crate::hostcfg::host() }
/// The one-time link: the secret rides in the fragment, so the browser never sends it to a server and no log can hold it.
pub fn link(to: &str, secret: &str) -> String { format!("https://{to}/#transfer={secret}") }
fn status_of(w: &str) -> StatusCode { match w { "ok" => StatusCode::OK, "bad_input" => StatusCode::BAD_REQUEST, "vault_closed" => StatusCode::LOCKED, "rate_limited" => StatusCode::TOO_MANY_REQUESTS, "expired" | "no_grant" => StatusCode::GONE, _ => StatusCode::CONFLICT } }

#[derive(Deserialize)] #[serde(deny_unknown_fields)] struct StartIn { touch: i64, to: String }
/// POST /desk/v1/vault/transfer/start {touch, to}: on the OLD name, Vault open + a fresh touch -> {grant, link, expires_at}. A non-Chairman gets 404 (the door does not exist for staff).
pub async fn start(h: HeaderMap, body: Bytes) -> Response {
    if body.len() > 1024 { return err(StatusCode::PAYLOAD_TOO_LARGE, "too_large"); }
    let Ok(b) = serde_json::from_slice::<StartIn>(&body) else { return err(StatusCode::BAD_REQUEST, "bad_body") };
    if b.touch <= 0 || !target_ok(&b.to) { return out(StatusCode::BAD_REQUEST, r#"{"outcome":"bad_input"}"#.into()); }
    let (c, o) = match crate::vault_gate::require_open(&h).await { Ok(x) => x, Err(r) => return r };   // owner role + chairman level + open Vault of THIS session
    match crate::level::can(&c, &o, "key.ceremony").await { Some(true) => {} Some(false) => return hidden(), None => return err(StatusCode::SERVICE_UNAVAILABLE, "data_unavailable") }
    let Some(th) = th_of(&h) else { return hidden() };
    let Some(v) = one(&c, &format!("select desk.fadm_key_transfer_issue_touch('{o}'::uuid, {}, '\\x{th}'::bytea, {})::text", b.touch, lit(&b.to))).await else { return err(StatusCode::SERVICE_UNAVAILABLE, "data_unavailable") };
    let w = word(v["why"].as_str());
    match (w, v["secret"].as_str()) {
        ("ok", Some(s)) if secret_ok(s) => out(StatusCode::OK, serde_json::json!({"outcome": "ok", "grant": v["grant"], "to": b.to, "link": link(&b.to, s), "expires_at": v["expires_at"]}).to_string()),
        ("ok", _) => out(StatusCode::CONFLICT, r#"{"outcome":"refused"}"#.into()),
        _ => out(status_of(w), serde_json::json!({"outcome": w}).to_string()),
    }
}

#[derive(Deserialize)] #[serde(deny_unknown_fields)] struct EnrolIn { secret: String, challenge: String, credential_id: String, client_data_json: String, authenticator_data: String, public_key_spki: String, prf: bool, label: String }
/// POST /desk/v1/vault/transfer/enrol: on the NEW name. The WebAuthn create ceremony is checked HERE against the served name (rpIdHash + origin), then the database binds the key only through the grant.
pub async fn enrol(h: HeaderMap, body: Bytes) -> Response {
    if body.len() > 16 * 1024 { return err(StatusCode::PAYLOAD_TOO_LARGE, "too_large"); }
    let Ok(b) = serde_json::from_slice::<EnrolIn>(&body) else { return err(StatusCode::BAD_REQUEST, "bad_body") };
    if !secret_ok(&b.secret) { return out(StatusCode::BAD_REQUEST, r#"{"outcome":"bad_input"}"#.into()); }
    let (c, o) = match owner(&h).await { Ok(x) => x, Err(r) => return r };   // signed in on the new name (password session + DBSC); there is no key here yet, so no Vault
    let (Some(cred), Some(cd), Some(ad), Some(spki)) = (b64u(&b.credential_id), b64u(&b.client_data_json), b64u(&b.authenticator_data), b64u(&b.public_key_spki)) else { return err(StatusCode::BAD_REQUEST, "bad_body") };
    let point = match passkey::verify_registration(passkey::rp_id(), &passkey::origin(), &b.challenge, &cd, &ad, &spki, &cred) { Ok(p) => p, Err(w) => return out(StatusCode::FORBIDDEN, serde_json::json!({"outcome": w}).to_string()) };
    let Some(th) = th_of(&h) else { return hidden() };
    let q = format!("select desk.fadm_key_transfer_enrol('{o}'::uuid, {}, '\\x{th}'::bytea, {}, {}, {}, {}, {})::text", lit(&b.secret), bytea(&cred), bytea(&point), b.prf, lit(&b.label), lit(&b.challenge));
    let Some(v) = one(&c, &q).await else { return err(StatusCode::SERVICE_UNAVAILABLE, "data_unavailable") };
    let w = word(v["why"].as_str());
    if w == "not_chairman" { return hidden(); }
    out(status_of(w), if w == "ok" { serde_json::json!({"outcome": "ok", "host": v["host"]}) } else { serde_json::json!({"outcome": w}) }.to_string())
}

/// POST /desk/v1/vault/transfer/cancel {}: stops an open grant at once (no touch needed: stopping is always allowed).
pub async fn cancel(h: HeaderMap, _b: Bytes) -> Response {
    let (c, o) = match owner(&h).await { Ok(x) => x, Err(r) => return r };
    let Some(th) = th_of(&h) else { return hidden() };
    let Some(v) = one(&c, &format!("select desk.fadm_key_transfer_cancel('{o}'::uuid, '\\x{th}'::bytea)::text")).await else { return err(StatusCode::SERVICE_UNAVAILABLE, "data_unavailable") };
    let w = word(v["why"].as_str());
    if w == "not_chairman" { return hidden(); }
    out(if matches!(w, "ok" | "nothing_open") { StatusCode::OK } else { status_of(w) }, serde_json::json!({"outcome": w}).to_string())
}

/// POST /desk/v1/vault/transfer/status {}: {served, open, to, expires_at, keys_here, keys_elsewhere}. A non-Chairman gets 404.
pub async fn status(h: HeaderMap, _b: Bytes) -> Response {
    let (c, o) = match owner(&h).await { Ok(x) => x, Err(r) => return r };
    let Some(v) = one(&c, &format!("select desk.fadm_key_transfer_status('{o}'::uuid)::text")).await else { return err(StatusCode::SERVICE_UNAVAILABLE, "data_unavailable") };
    if v["why"] != "ok" { return hidden(); }
    out(StatusCode::OK, serde_json::json!({"served": v["served"], "open": v["open"], "to": v["to"], "expires_at": v["expires_at"], "keys_here": v["keys_here"], "keys_elsewhere": v["keys_elsewhere"]}).to_string())
}

/// At start: the Hub tells the database which name it serves and which old name only redirects (AD61 fadm_host_observe; a row only on a change).
/// Tokio: bounded by a timeout, retried a few times while the database comes up; a failure is logged and never stops the Hub.
pub async fn observe_at_start() {
    let served = crate::hostcfg::host();
    let legacy = crate::hostcfg::legacy().map(lit).unwrap_or_else(|| "NULL".into());
    let q = format!("select desk.fadm_host_observe({}, {legacy}, 'server_start')", lit(served));
    for attempt in 1..=5u32 {
        let r = tokio::time::timeout(std::time::Duration::from_secs(5), async {
            let c = crate::door::connect().await.map_err(|e| e.to_string())?;
            rows(&c, &q).await.map_err(|e| e.to_string()).map(|v| v.first().and_then(|r| r.get(0)).unwrap_or("").to_string())
        }).await;
        match r {
            Ok(Ok(w)) => { eprintln!("desk: host record {} (served {served})", word(Some(&w))); return; }
            Ok(Err(e)) => eprintln!("desk: host record not written yet (attempt {attempt}): {e}"),
            Err(_) => eprintln!("desk: host record timed out (attempt {attempt})"),
        }
        tokio::time::sleep(std::time::Duration::from_secs(3 * attempt as u64)).await;
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    #[test] fn closed_words_only() { assert_eq!(word(Some("ok")), "ok"); assert_eq!(word(Some("wrong_host")), "wrong_host"); assert_eq!(word(Some("DROP TABLE")), "refused"); assert_eq!(word(None), "refused"); }
    #[test] fn the_secret_shape_is_strict() {
        assert!(secret_ok(&"a".repeat(64))); assert!(!secret_ok(&"A".repeat(64))); assert!(!secret_ok(&"a".repeat(63))); assert!(!secret_ok(&format!("{}'", "a".repeat(63))));
    }
    #[test] fn the_target_is_another_hub_name_only() {
        if std::env::var("DESK_HOST").is_ok() { return; }
        assert!(!target_ok(crate::hostcfg::NEW_HOST)); assert!(!target_ok(crate::hostcfg::RETIRED_TEST_HOST));   // never the served name itself
        assert!(!target_ok("founderworkspace.anexomail.com")); assert!(!target_ok("anexomail.com")); assert!(!target_ok("evil.example"));
    }
    #[test] fn the_secret_rides_in_the_fragment() {
        let l = link(crate::hostcfg::NEW_HOST, &"b".repeat(64));
        assert_eq!(l, format!("https://commandcenteros.anexomail.com/#transfer={}", "b".repeat(64)));
        let (before, after) = l.split_once('#').unwrap(); assert!(!before.contains(&"b".repeat(64)) && after.starts_with("transfer="));   // a browser never sends the part after '#'
    }
    #[test] fn refusals_map_to_honest_status() {
        assert_eq!(status_of("ok"), StatusCode::OK); assert_eq!(status_of("vault_closed"), StatusCode::LOCKED); assert_eq!(status_of("expired"), StatusCode::GONE); assert_eq!(status_of("rate_limited"), StatusCode::TOO_MANY_REQUESTS);
    }
}
