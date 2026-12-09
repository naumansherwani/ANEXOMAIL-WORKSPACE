// ANEXOMAIL ADMIN DESK bridge_setup.rs (BL-29CC1-D5C Part 6 U12 BRIDGE SETUP WIZARD, 9 Dec 2026): the three doors of the Bridge Setup Wizard, sidebar group RESTRICTED VAULT PERIMETER, Resolution Hub. Rust + Axum + Tokio, HTTP/3 only (the Desk router is served only by h3.rs), Desk code only (Desk Isolation law).
// WHO: the Chairman (owner) alone, behind the same passkey lock as the Security Vault: every door starts with vault_gate::require_open (404 for anyone who is not the owner, 423 Locked while the vault is closed, the hierarchy right vault.open). The wizard is NOT for employees; employees keep the read screens Reliability and Refused Crossings.
// WHAT: the Hub's own proof that the link to Executive Command is set up and works, built only from records the Hub already keeps (SQL AD81 reads them: the bridge key, the link switch history, the crossing ledger, the arrival line, the case, its closed event, the TEST- tag and the counting rule). Nothing is invented.
// ONE-WAY LAW: this file never calls Executive Command or any address (the Hub only answers). There is NO retry door, NO send-again door and NO door that opens the link window; the window is opened only from Overview with a fresh passkey touch, the setup run only reads it.
// Rule 52 here: the doors sit under /desk/v1/vault/ so the browser kernel and the server both demand RFC 9421 HMAC-SHA-512 (the Vault lock, one rule in two places); every answer is signed by the Desk with Ed25519 AND ML-DSA-65 and verified in the browser by the Rust WASM kernel; the setup receipt is signed by BOTH algorithms (here) and only the SHA-256 digests of the two signatures are kept in SQL, chained and counted into an RFC 9162 Merkle head.
// Three doors: POST /desk/v1/vault/setup/state (everything the screen draws, and the receipt seal when one is due), POST /desk/v1/vault/setup/start (one open test run per owner; pressing Start twice gives the same run), POST /desk/v1/vault/setup/check (Check receipt again: recomputes the three chains and the coherence audit). Closed request bodies (empty or {}), closed answer shapes.
// The network pin is said ONLY as set or not set (never the address): the Rust door reads its own environment and passes the word to SQL; a caller can never choose it.
use crate::door::rows;
use crate::vault_gate::require_open;
use axum::{body::Bytes, http::{header, HeaderMap, StatusCode}, response::{IntoResponse, Response}};

fn out(status: StatusCode, body: String) -> Response { (status, [(header::CONTENT_TYPE, "application/json"), (header::CACHE_CONTROL, "no-store")], body).into_response() }
fn err(status: StatusCode, e: &str) -> Response { out(status, serde_json::json!({"error": e}).to_string()) }
async fn one(c: &tokio_postgres::Client, q: &str) -> Option<String> { rows(c, q).await.ok().and_then(|v| v.first().and_then(|r| r.get(0)).map(str::to_string)) }
fn hex64(s: &str) -> bool { s.len() == 64 && s.bytes().all(|b| b.is_ascii_digit() || (b'a'..=b'f').contains(&b)) }

/// The closed top-level answer fields of each door; a door answer with anything else is refused (future fields are added here on purpose, never by accident).
pub const STATE_FIELDS: [&str; 12] = ["why", "v", "now", "link", "checks", "set_up_ms", "run", "last", "receipt", "receipt_due", "head", "limits"];
pub const START_FIELDS: [&str; 3] = ["why", "same", "run"];
pub const CHECK_FIELDS: [&str; 7] = ["why", "result", "runs", "ends", "receipts", "head", "checked_at"];
const MAX_BODY: usize = 16;
/// Rule 52 of this phase, stated in code so the gate can read it: the Vault lock (HMAC-SHA-512 by path), answers signed by the Desk with Ed25519 AND ML-DSA-65 and verified by the Rust WASM kernel, the receipt signed by both algorithms, RFC 9162 Merkle head over SHA-256 chained lines, closed request and answer shapes.
pub const RULE52_SETUP: &str = "RFC 9421 HMAC-SHA-512 under the vault prefix; Ed25519 AND ML-DSA-65 signed answers verified by the Rust WASM kernel; receipt signed by both algorithms, SHA-256 signature digests chained, RFC 9162 Merkle head; closed request and answer shapes; the Hub only answers";
/// The domain of the ML-DSA-65 signature over a setup receipt (never reused for another message).
pub const CTX_SETUP: &[u8] = b"anexo-desk-setup-receipt-v1";
/// The three door paths: all under the vault prefix, so http_sig::sha512_only and the kernel wire.rs both demand HMAC-SHA-512.
pub const PATH_STATE: &str = "/desk/v1/vault/setup/state";
pub const PATH_START: &str = "/desk/v1/vault/setup/start";
pub const PATH_CHECK: &str = "/desk/v1/vault/setup/check";

pub fn closed(j: &serde_json::Value, fields: &[&str]) -> bool {
    let Some(o) = j.as_object() else { return false };
    o.keys().all(|k| fields.contains(&k.as_str())) && o.get("why").and_then(|w| w.as_str()).is_some()
}
/// The closed request of all three doors: empty or {} and nothing else (the pin word is never taken from the request).
pub fn empty_body(b: &[u8]) -> bool { b.len() <= MAX_BODY && (b.is_empty() || b == b"{}") }
/// The network pin said as one closed word: set when the pin list holds at least one real address, otherwise not_set (an unset or broken list refuses every address). The address itself never leaves.
pub fn pin_word_of(list: &str) -> &'static str { if list.split(',').any(|s| s.trim().parse::<std::net::IpAddr>().is_ok()) { "set" } else { "not_set" } }
pub fn pin_word() -> &'static str { pin_word_of(&std::env::var(crate::bridge_lease::PIN_ENV).unwrap_or_default()) }
pub fn state_sql(o: &str, pin: &str) -> String { format!("select desk.fadm_setup_state('{o}'::uuid, '{pin}')::text") }
pub fn start_sql(o: &str, pin: &str) -> String { format!("select desk.fadm_setup_start('{o}'::uuid, '{pin}')::text") }
pub fn check_sql(o: &str) -> String { format!("select desk.fadm_setup_check('{o}'::uuid)::text") }
/// The bytes both algorithms sign for a receipt: the version, the run, the moment and the SHA-256 of the receipt body the Hub itself computed (the body is recomputed again by SQL at the seal, so a body that moved is refused).
pub fn receipt_msg(body_hash_hex: &str, run: i64, as_of_us: i64) -> Vec<u8> { format!("setup-receipt|v1|{run}|{as_of_us}|{body_hash_hex}").into_bytes() }

/// One SQL door: run it, require a closed answer shape, map the words to statuses. Nothing else ever leaves.
async fn call(c: &tokio_postgres::Client, q: &str, fields: &[&str], tag: &str) -> Result<serde_json::Value, Response> {
    match tokio::time::timeout(std::time::Duration::from_secs(95), rows(c, q)).await {
        Ok(Ok(v)) => match v.first().and_then(|r| r.get(0)).and_then(|t| serde_json::from_str::<serde_json::Value>(t).ok()) {
            Some(j) if closed(&j, fields) => match j.get("why").and_then(|w| w.as_str()).unwrap_or("") {
                "ok" => Ok(j),
                "not_owner" => Err(err(StatusCode::NOT_FOUND, "not_found")),
                "bad_input" => Err(err(StatusCode::BAD_REQUEST, "bad_input")),
                "slow_down" => Err(err(StatusCode::TOO_MANY_REQUESTS, "slow_down")),
                "window_closed" => Err(err(StatusCode::CONFLICT, "window_closed")),
                "no_key" => Err(err(StatusCode::CONFLICT, "no_key")),
                _ => Err(err(StatusCode::SERVICE_UNAVAILABLE, "data_unavailable")),
            },
            _ => Err(err(StatusCode::SERVICE_UNAVAILABLE, "data_unavailable")),
        },
        Ok(Err(e)) => { eprintln!("desk setup {tag}: db: {e}"); Err(err(StatusCode::SERVICE_UNAVAILABLE, "data_unavailable")) }
        Err(_) => { eprintln!("desk setup {tag}: timeout"); Err(err(StatusCode::SERVICE_UNAVAILABLE, "data_unavailable")) }
    }
}

/// The receipt seal: when SQL says a passed run has no receipt yet, sign its body hash with Ed25519 AND ML-DSA-65 (both or no seal) and hand SQL only the SHA-256 digests of the two signatures. Fails soft: a failed seal never stops the screen, the next look asks again.
async fn seal_if_due(c: &tokio_postgres::Client, o: &str) -> bool {
    let Some(raw) = one(c, &format!("select desk.fadm_setup_receipt_due('{o}'::uuid)::text")).await else { return false };
    let Ok(d) = serde_json::from_str::<serde_json::Value>(&raw) else { return false };
    if d["why"] != "ok" || d["due"] != true { return false; }
    let (Some(run), Some(us), Some(bh)) = (d["run"].as_i64(), d["as_of_us"].as_i64(), d["body_hash"].as_str()) else { return false };
    if !hex64(bh) { return false; }
    let (Some(ed), Some(pqs)) = (crate::signed::signer(), crate::pq::signer()) else { return false };
    let msg = receipt_msg(bh, run, us);
    let Some(es) = crate::sign::unhex(&ed.sign_raw(&msg)) else { return false };
    let Ok(ps) = pqs.sign_ctx(&msg, CTX_SETUP) else { return false };
    let q = format!("select desk.fadm_setup_seal('{o}'::uuid, {run}, {us}, '\\x{bh}'::bytea, '\\x{}'::bytea, '\\x{}'::bytea)::text", crate::sign::sha256_hex(&es), crate::sign::sha256_hex(&ps));
    one(c, &q).await.and_then(|t| serde_json::from_str::<serde_json::Value>(&t).ok()).map(|j| j["why"] == "ok").unwrap_or(false)
}

/// POST /desk/v1/vault/setup/state: the five checks, the link switch in the Hub's own words, the open run and the last run, the receipt, the Merkle head (SQL AD81 fadm_setup_state). When a passed run has no receipt yet the door seals it (both signatures) and asks again.
pub async fn state(h: HeaderMap, body: Bytes) -> Response {
    let (c, o) = match require_open(&h).await { Ok(x) => x, Err(r) => return r };
    if !empty_body(&body) { return err(StatusCode::BAD_REQUEST, "bad_body"); }
    let q = state_sql(&o, pin_word());
    let mut j = match call(&c, &q, &STATE_FIELDS, "state").await { Ok(j) => j, Err(r) => return r };
    if j["receipt_due"] == true && seal_if_due(&c, &o).await { if let Ok(j2) = call(&c, &q, &STATE_FIELDS, "state").await { j = j2; } }
    out(StatusCode::OK, j.to_string())
}
/// POST /desk/v1/vault/setup/start: one open test run per owner; Start twice gives the same run; refused while the link window is closed (window_closed) or when no key is live (no_key).
pub async fn start(h: HeaderMap, body: Bytes) -> Response {
    let (c, o) = match require_open(&h).await { Ok(x) => x, Err(r) => return r };
    if !empty_body(&body) { return err(StatusCode::BAD_REQUEST, "bad_body"); }
    match call(&c, &start_sql(&o, pin_word()), &START_FIELDS, "start").await { Ok(j) => out(StatusCode::OK, j.to_string()), Err(r) => r }
}
/// POST /desk/v1/vault/setup/check: Check receipt again, recomputes the run chain, the end chain and the receipt chain, the coherence audit and the row-count guard. Empty body only.
pub async fn check(h: HeaderMap, body: Bytes) -> Response {
    let (c, o) = match require_open(&h).await { Ok(x) => x, Err(r) => return r };
    if !empty_body(&body) { return err(StatusCode::BAD_REQUEST, "bad_body"); }
    match call(&c, &check_sql(&o), &CHECK_FIELDS, "check").await { Ok(j) => out(StatusCode::OK, j.to_string()), Err(r) => r }
}

#[cfg(test)]
mod tests {
    use super::*;
    /// The closed answer shapes refuse an unknown field and carry no secret word.
    #[test] fn closed_shapes_refuse_unknown_fields() {
        assert!(closed(&serde_json::json!({"why": "ok", "v": 1, "link": {}, "checks": {}}), &STATE_FIELDS));
        assert!(!closed(&serde_json::json!({"why": "ok", "pin_address": "x"}), &STATE_FIELDS));
        assert!(!closed(&serde_json::json!({"why": "ok", "key_fp": "x"}), &STATE_FIELDS));
        assert!(!closed(&serde_json::json!({"why": "ok", "nonce": "x"}), &START_FIELDS));
        assert!(!closed(&serde_json::json!({"result": "ok"}), &CHECK_FIELDS));
        for f in STATE_FIELDS.iter().chain(START_FIELDS.iter()).chain(CHECK_FIELDS.iter()) { assert!(!f.contains("fingerprint") && !f.contains("touch") && !f.contains("sign") && !f.contains("secret") && !f.contains("nonce") && !f.contains("address")); }
    }
    /// Every door takes an empty body or {} and nothing else.
    #[test] fn bodies_are_closed() {
        assert!(empty_body(b"")); assert!(empty_body(b"{}"));
        assert!(!empty_body(br#"{"pin":"set"}"#)); assert!(!empty_body(b"[1]")); assert!(!empty_body(&vec![b' '; 40]));
    }
    /// The pin is only said set or not set: a real address makes it set, an empty, missing or broken list makes it not set, and the word never contains an address.
    #[test] fn pin_is_only_a_word() {
        assert_eq!(pin_word_of("10.0.0.5"), "set"); assert_eq!(pin_word_of("192.0.2.1, 10.0.0.5"), "set"); assert_eq!(pin_word_of("2001:db8::1"), "set");
        assert_eq!(pin_word_of(""), "not_set"); assert_eq!(pin_word_of("not an address"), "not_set"); assert_eq!(pin_word_of(" , "), "not_set");
        for l in ["10.0.0.5", "", "x"] { let w = pin_word_of(l); assert!(w == "set" || w == "not_set"); assert!(!w.contains('.')); }
    }
    /// The SQL text carries only the owner id from the session and a closed pin word, never a value from the request.
    #[test] fn sql_is_made_of_closed_parts() {
        let o = "00000000-0000-0000-0000-000000000001";
        assert_eq!(state_sql(o, "set"), "select desk.fadm_setup_state('00000000-0000-0000-0000-000000000001'::uuid, 'set')::text");
        assert_eq!(start_sql(o, "not_set"), "select desk.fadm_setup_start('00000000-0000-0000-0000-000000000001'::uuid, 'not_set')::text");
        assert_eq!(check_sql(o), "select desk.fadm_setup_check('00000000-0000-0000-0000-000000000001'::uuid)::text");
    }
    /// The receipt message is domain separated and carries the run, the moment and the body hash; the ML-DSA context is its own.
    #[test] fn receipt_message_is_domain_separated() {
        let h = "ab".repeat(32);
        let m = receipt_msg(&h, 7, 1_796_836_734_029_000);
        assert_eq!(m, format!("setup-receipt|v1|7|1796836734029000|{h}").into_bytes());
        assert_ne!(receipt_msg(&h, 8, 1_796_836_734_029_000), m);
        assert_ne!(receipt_msg(&"cd".repeat(32), 7, 1_796_836_734_029_000), m);
        assert!(CTX_SETUP.starts_with(b"anexo-desk-setup-receipt")); assert_ne!(CTX_SETUP, crate::bridge_door::CTX_RESP);
    }
    /// Both algorithms sign the receipt message and the digests handed to SQL are 64 hex letters and differ (real signers with fixed test seeds).
    #[test] fn both_algorithms_sign_and_the_digests_differ() {
        let ed = crate::sign::Signer::from_seed_hex(&"11".repeat(32)).unwrap(); let pqs = crate::pq::PqSigner::from_seed_hex(&"22".repeat(32)).unwrap();
        let msg = receipt_msg(&"ab".repeat(32), 1, 1_000);
        let es = crate::sign::unhex(&ed.sign_raw(&msg)).unwrap(); let ps = pqs.sign_ctx(&msg, CTX_SETUP).unwrap();
        let (de, dp) = (crate::sign::sha256_hex(&es), crate::sign::sha256_hex(&ps));
        assert!(hex64(&de) && hex64(&dp) && de != dp);
        assert!(crate::pq::verify_ctx(pqs.public_bytes(), &msg, &ps, CTX_SETUP));
        assert!(!crate::pq::verify_ctx(pqs.public_bytes(), &msg, &ps, crate::bridge_door::CTX_RESP), "the context is part of the signature");
    }
    /// The three doors sit under the vault prefix, so the server and the kernel both demand HMAC-SHA-512 (the Vault lock).
    #[test] fn the_doors_sit_under_the_vault_lock() {
        for p in [PATH_STATE, PATH_START, PATH_CHECK] { assert!(crate::http_sig::sha512_only(p), "{p}"); assert!(p.starts_with(crate::http_sig::VAULT_PREFIX)); }
    }
    /// Rule 52 is stated in this file.
    #[test] fn rule52_is_stated() {
        for w in ["HMAC-SHA-512", "Ed25519 AND ML-DSA-65", "WASM kernel", "RFC 9162", "closed request and answer shapes", "the Hub only answers"] { assert!(RULE52_SETUP.contains(w), "missing {w}"); }
    }
    /// This file is one-way: it never calls another side, has no retry door, no send-again door and no door that opens the window, and writes only through the SQL doors.
    #[test] fn this_file_never_calls_executive_command_and_never_opens_the_window() {
        let t = std::fs::read_to_string(file!()).or_else(|_| std::fs::read_to_string("src/bridge_setup.rs")).unwrap_or_default();
        let body = t.split("#[cfg(test)]").next().unwrap_or("");
        let code: String = body.lines().filter(|l| !l.trim_start().starts_with("//")).collect::<Vec<_>>().join("\n");
        for bad in ["peer_url", "reqwest", "/bridge/lease/", "lease_open", "send_again", "retry", "insert into", "update desk", "delete from", "TcpStream", "hyper::Client"] { assert!(!code.contains(bad), "found {bad}"); }
        for door in ["fadm_setup_state", "fadm_setup_start", "fadm_setup_check", "fadm_setup_receipt_due", "fadm_setup_seal"] { assert!(body.contains(door), "missing door {door}"); }
        assert_eq!(code.matches("require_open(&h)").count(), 3, "every door starts with the vault lock");
    }
}
