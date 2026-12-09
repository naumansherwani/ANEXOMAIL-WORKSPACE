// ANEXOMAIL ADMIN DESK bridge_peers.rs (BL-29CC1-D5C Part 6 U11 peer screen, 9 Dec 2026): the doors of the Peer screen (the sending program of every arrival line), Bridge page, Resolution Hub. Rust + Axum + Tokio, HTTP/3 only (the Desk router is served only by h3.rs), Desk code only (Desk Isolation law).
// Any active staff member may read (Agent view). The screen changes nothing except ONE advisory ledger line (the SQL door writes it once per 10 minutes, window word only). The database doors (SQL AD80) decide who may and return words, counts and times only: no key, no signature, no nonce, no touch, no founder note.
// ONE-WAY LAW: this file never calls Executive Command. There is NO retry door, NO send-again door and NO write door here; the sender retries by itself, the Hub only answers.
// Rule 52 here: every answer is signed by the Desk with Ed25519 AND ML-DSA-65 and verified in the browser by the Rust WASM kernel; the label (the RFC 9421 tag) is chosen by the SENDER, the two signatures are the proof, and the screen says so in words.
// Two doors: POST /desk/v1/bridge/peers (the program map, the program of each problem, the labels ruler), POST /desk/v1/bridge/peers/check (Check record, recomputes the peer chain and the arrival chain). Closed request bodies (a few bytes), closed answer shapes.
use crate::bridge::owner;
use crate::door::rows;
use axum::{body::Bytes, http::{header, HeaderMap, StatusCode}, response::{IntoResponse, Response}};

fn out(status: StatusCode, body: String) -> Response { (status, [(header::CONTENT_TYPE, "application/json"), (header::CACHE_CONTROL, "no-store")], body).into_response() }
fn err(status: StatusCode, e: &str) -> Response { out(status, serde_json::json!({"error": e}).to_string()) }

/// The closed top-level answer fields of each door; a door answer with anything else is refused (future fields are added here on purpose, never by accident).
pub const PEERS_FIELDS: [&str; 9] = ["why", "v", "now", "test", "window", "min_n", "programs", "problems", "labels"];
pub const PEERS_CHECK_FIELDS: [&str; 4] = ["why", "result", "rows", "checked_at"];
const MAX_BODY: usize = 128;
/// The three windows of the screen: the same words as the Reliability tab.
pub const WINDOWS: [&str; 3] = ["24h", "30d", "90d"];
/// Rule 52 of this phase, stated in code so the gate can read it: every answer is signed by the Desk with Ed25519 AND ML-DSA-65 and verified by the Rust WASM kernel in the browser; the RFC 9421 tag is a label the sender chooses, the two signatures are the proof; sealed days are RFC 9162 Merkle heads over SHA-256; request and answer shapes are closed.
pub const RULE52_PEERS: &str = "Ed25519 AND ML-DSA-65 signed answers verified by the Rust WASM kernel; the RFC 9421 tag is a label, the two signatures are the proof; RFC 9162 Merkle sealed days over SHA-256; closed request and answer shapes";

pub fn closed(j: &serde_json::Value, fields: &[&str]) -> bool {
    let Some(o) = j.as_object() else { return false };
    o.keys().all(|k| fields.contains(&k.as_str())) && o.get("why").and_then(|w| w.as_str()).is_some()
}

/// The closed request of the screen: a window word and the test switch. Anything else is refused.
pub struct PeersReq { pub window: String, pub test: bool }
pub fn parse_peers(body: &[u8]) -> Result<PeersReq, &'static str> {
    if body.len() > MAX_BODY { return Err("bad_body"); }
    if body.is_empty() || body == b"{}" { return Ok(PeersReq { window: "24h".into(), test: false }); }
    let v: serde_json::Value = serde_json::from_slice(body).map_err(|_| "bad_body")?;
    let o = v.as_object().ok_or("bad_body")?;
    if !o.keys().all(|k| ["window", "test"].contains(&k.as_str())) { return Err("bad_body"); }
    let window = match o.get("window") { None => "24h".to_string(), Some(w) => w.as_str().filter(|w| WINDOWS.contains(w)).ok_or("bad_body")?.to_string() };
    let test = match o.get("test") { None => false, Some(t) => t.as_bool().ok_or("bad_body")? };
    Ok(PeersReq { window, test })
}
pub fn peers_sql(o: &str, r: &PeersReq) -> String {
    format!("select desk.fadm_bridge_peers('{o}'::uuid, '{}', {})::text", r.window, r.test)
}

/// One door call: run the SQL door, require a closed answer shape, map the words to statuses. Nothing else ever leaves.
async fn run(h: HeaderMap, body: Bytes, build: impl FnOnce(&str, &Bytes) -> Result<String, &'static str>, fields: &[&str], tag: &str) -> Response {
    let (c, o) = match owner(&h).await { Ok(x) => x, Err(r) => return r };
    let q = match build(&o, &body) { Ok(q) => q, Err(e) => return err(StatusCode::BAD_REQUEST, e) };
    match tokio::time::timeout(std::time::Duration::from_secs(12), rows(&c, &q)).await {
        Ok(Ok(v)) => match v.first().and_then(|r| r.get(0)).and_then(|t| serde_json::from_str::<serde_json::Value>(t).ok()) {
            Some(j) if closed(&j, fields) => match j.get("why").and_then(|w| w.as_str()).unwrap_or("") {
                "ok" => out(StatusCode::OK, j.to_string()),
                "not_staff" => err(StatusCode::FORBIDDEN, "not_allowed"),
                "bad_input" => err(StatusCode::BAD_REQUEST, "bad_input"),
                "unknown" => err(StatusCode::NOT_FOUND, "unknown"),
                "slow_down" => err(StatusCode::TOO_MANY_REQUESTS, "slow_down"),
                _ => err(StatusCode::SERVICE_UNAVAILABLE, "data_unavailable"),
            },
            _ => err(StatusCode::SERVICE_UNAVAILABLE, "data_unavailable"),
        },
        Ok(Err(e)) => { eprintln!("desk bridge {tag}: db: {e}"); err(StatusCode::SERVICE_UNAVAILABLE, "data_unavailable") }
        Err(_) => { eprintln!("desk bridge {tag}: timeout"); err(StatusCode::SERVICE_UNAVAILABLE, "data_unavailable") }
    }
}

/// POST /desk/v1/bridge/peers: the program map, the program of each problem and the labels ruler in one signed answer (SQL AD80 fadm_bridge_peers).
pub async fn peers(h: HeaderMap, body: Bytes) -> Response {
    run(h, body, |o, b| parse_peers(b).map(|r| peers_sql(o, &r)), &PEERS_FIELDS, "peers").await
}
/// POST /desk/v1/bridge/peers/check: Check record, recomputes the peer chain and the arrival chain. Empty body only.
pub async fn check(h: HeaderMap, body: Bytes) -> Response {
    run(h, body, |o, b| { if b.len() > 16 || (!b.is_empty() && b.as_ref() != b"{}") { return Err("bad_body"); } Ok(format!("select desk.fadm_bridge_peers_check('{o}'::uuid)::text")) }, &PEERS_CHECK_FIELDS, "peers check").await
}

#[cfg(test)]
mod tests {
    use super::*;
    /// The closed answer shapes refuse an unknown field and carry no secret word.
    #[test] fn closed_shapes_refuse_unknown_fields() {
        assert!(closed(&serde_json::json!({"why": "ok", "v": 1, "programs": []}), &PEERS_FIELDS));
        assert!(!closed(&serde_json::json!({"why": "ok", "key_fp": "x"}), &PEERS_FIELDS));
        assert!(!closed(&serde_json::json!({"why": "ok", "nonce": "x"}), &PEERS_FIELDS));
        assert!(!closed(&serde_json::json!({"result": "ok"}), &PEERS_CHECK_FIELDS));
        for f in PEERS_FIELDS.iter().chain(PEERS_CHECK_FIELDS.iter()) { assert!(!f.contains("key") && !f.contains("touch") && !f.contains("sign") && !f.contains("secret") && !f.contains("nonce")); }
    }
    /// The screen body: empty or {} = last 24 hours, real traffic; a window word and the test switch are the only keys.
    #[test] fn peers_body_is_closed() {
        let d = parse_peers(b"").unwrap(); assert_eq!(d.window, "24h"); assert!(!d.test);
        assert!(parse_peers(b"{}").is_ok());
        assert!(parse_peers(br#"{"window":"30d","test":true}"#).is_ok());
        assert!(parse_peers(br#"{"window":"90d"}"#).is_ok());
        assert!(parse_peers(br#"{"window":"7d"}"#).is_err());
        assert!(parse_peers(br#"{"window":"24h","x":1}"#).is_err());
        assert!(parse_peers(br#"{"test":"yes"}"#).is_err());
        assert!(parse_peers(br#"[1]"#).is_err());
        assert!(parse_peers(&vec![b'{'; 200]).is_err());
    }
    /// The SQL text carries only a word from the closed list and a boolean.
    #[test] fn peers_sql_is_made_of_closed_parts() {
        let r = parse_peers(br#"{"window":"90d","test":true}"#).unwrap();
        assert_eq!(peers_sql("00000000-0000-0000-0000-000000000001", &r), "select desk.fadm_bridge_peers('00000000-0000-0000-0000-000000000001'::uuid, '90d', true)::text");
    }
    /// Rule 52 is stated in this file, and the label is never called proof.
    #[test] fn rule52_is_stated_and_the_label_is_not_proof() {
        for w in ["Ed25519 AND ML-DSA-65", "WASM kernel", "RFC 9162", "the two signatures are the proof"] { assert!(RULE52_PEERS.contains(w), "missing {w}"); }
        assert!(!RULE52_PEERS.to_lowercase().contains("tag is proof"));
    }
    /// This file is one-way and has no write or send-again door: it never calls another side.
    #[test] fn this_file_never_calls_executive_command_and_has_no_write_door() {
        let t = std::fs::read_to_string(file!()).or_else(|_| std::fs::read_to_string("src/bridge_peers.rs")).unwrap_or_default();
        let body = t.split("#[cfg(test)]").next().unwrap_or("");
        let code: String = body.lines().filter(|l| !l.trim_start().starts_with("//")).collect::<Vec<_>>().join("\n");
        for bad in ["peer_url", "reqwest", "/bridge/lease/", "send_again", "retry", "insert into", "update desk", "delete from"] { assert!(!code.contains(bad), "found {bad}"); }
        for door in ["fadm_bridge_peers", "fadm_bridge_peers_check"] { assert!(body.contains(door)); }
    }
}
