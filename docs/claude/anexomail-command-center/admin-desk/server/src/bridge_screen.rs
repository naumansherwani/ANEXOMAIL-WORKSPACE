// ANEXOMAIL ADMIN DESK bridge_screen.rs (BL-29CC1-D5, 2 Dec 2026): the ONE read door of the Bridge screen (Executive Command link). Rust + Axum + Tokio, HTTP/3 only (the Desk router is served only by h3.rs), Desk code only (Desk Isolation law).
// Any active staff member may read it (Agent view); it changes nothing. The database door desk.fadm_bridge_screen (SQL AD57) decides who may and returns words and counts only: no key, no signature, no touch, no founder note, no TEST- case.
// Administrator controls (open / close window, emergency stop) are NOT here: they stay behind the open Security Vault in bridge_lease.rs (D4). The screen asks Rust, Rust asks the door.
use crate::bridge::owner;
use crate::door::rows;
use axum::{body::Bytes, http::{header, HeaderMap, StatusCode}, response::{IntoResponse, Response}};

fn out(status: StatusCode, body: String) -> Response { (status, [(header::CONTENT_TYPE, "application/json"), (header::CACHE_CONTROL, "no-store")], body).into_response() }
fn err(status: StatusCode, e: &str) -> Response { out(status, serde_json::json!({"error": e}).to_string()) }

/// The closed set of top-level fields the screen may receive. A door answer with anything else is refused (future fields are added here on purpose, never by accident).
pub const FIELDS: [&str; 9] = ["why", "v", "window", "last_crossing_at", "kpi", "cases", "activity", "refused_24h", "as_of"];
pub fn shape_ok(j: &serde_json::Value) -> bool {
    let Some(o) = j.as_object() else { return false };
    o.keys().all(|k| FIELDS.contains(&k.as_str())) && o.get("why").and_then(|w| w.as_str()).is_some()
}

/// POST /desk/v1/bridge/screen (empty body): the whole Bridge screen in one signed answer. Body must be empty or `{}`.
pub async fn screen(h: HeaderMap, body: Bytes) -> Response {
    let (c, o) = match owner(&h).await { Ok(x) => x, Err(r) => return r };
    if body.len() > 16 || (!body.is_empty() && body.as_ref() != b"{}") { return err(StatusCode::BAD_REQUEST, "bad_body"); }
    match rows(&c, &format!("select desk.fadm_bridge_screen('{o}'::uuid)::text")).await {
        Ok(v) => match v.first().and_then(|r| r.get(0)).and_then(|t| serde_json::from_str::<serde_json::Value>(t).ok()) {
            Some(j) if shape_ok(&j) && j.get("why").and_then(|w| w.as_str()) == Some("ok") => out(StatusCode::OK, j.to_string()),
            Some(j) if shape_ok(&j) => err(StatusCode::FORBIDDEN, "not_allowed"),
            _ => err(StatusCode::SERVICE_UNAVAILABLE, "data_unavailable"),
        },
        Err(e) => { eprintln!("desk bridge screen: db: {e}"); err(StatusCode::SERVICE_UNAVAILABLE, "data_unavailable") }
    }
}

/// BL-29CC1-D5b (SQL AD58): the three small read doors of the Bridge screen. Same rules as the screen door: any active staff, empty body only, HTTP/3 only, closed answer shape, nothing but words and counts.
pub const AVAIL_FIELDS: [&str; 5] = ["why", "hours", "open_s", "span_s", "windows"];
pub const CHECK_FIELDS: [&str; 7] = ["why", "result", "checked_at", "crossings", "replies", "intake", "ledger"];
pub const BADGE_FIELDS: [&str; 4] = ["why", "open", "breached", "window_open"];
fn closed(j: &serde_json::Value, fields: &[&str]) -> bool {
    let Some(o) = j.as_object() else { return false };
    o.keys().all(|k| fields.contains(&k.as_str())) && o.get("why").and_then(|w| w.as_str()).is_some()
}
async fn small(h: HeaderMap, body: Bytes, door: &str, fields: &[&str]) -> Response {
    let (c, o) = match owner(&h).await { Ok(x) => x, Err(r) => return r };
    if body.len() > 16 || (!body.is_empty() && body.as_ref() != b"{}") { return err(StatusCode::BAD_REQUEST, "bad_body"); }
    match rows(&c, &format!("select desk.{door}('{o}'::uuid)::text")).await {
        Ok(v) => match v.first().and_then(|r| r.get(0)).and_then(|t| serde_json::from_str::<serde_json::Value>(t).ok()) {
            Some(j) if closed(&j, fields) && j.get("why").and_then(|w| w.as_str()) == Some("ok") => out(StatusCode::OK, j.to_string()),
            Some(j) if closed(&j, fields) => err(StatusCode::FORBIDDEN, "not_allowed"),
            _ => err(StatusCode::SERVICE_UNAVAILABLE, "data_unavailable"),
        },
        Err(e) => { eprintln!("desk bridge {door}: db: {e}"); err(StatusCode::SERVICE_UNAVAILABLE, "data_unavailable") }
    }
}
/// POST /desk/v1/bridge/avail: the 24 hour window-open bar.
pub async fn avail(h: HeaderMap, body: Bytes) -> Response { small(h, body, "fadm_bridge_avail", &AVAIL_FIELDS).await }
/// POST /desk/v1/bridge/check: Check records (recomputes the four chains).
pub async fn check(h: HeaderMap, body: Bytes) -> Response { small(h, body, "fadm_bridge_check", &CHECK_FIELDS).await }
/// POST /desk/v1/bridge/badge: the two numbers of the sidebar badge.
pub async fn badge(h: HeaderMap, body: Bytes) -> Response { small(h, body, "fadm_bridge_badge", &BADGE_FIELDS).await }

#[cfg(test)]
mod tests {
    use super::*;
    #[test] fn closed_field_set_refuses_an_unknown_field() {
        assert!(shape_ok(&serde_json::json!({"why": "ok", "v": 1, "kpi": {}})));
        assert!(!shape_ok(&serde_json::json!({"why": "ok", "key_fp": "x"})));
        assert!(!shape_ok(&serde_json::json!({"v": 1})));
        assert!(!shape_ok(&serde_json::json!([1])));
    }
    #[test] fn d5b_doors_have_closed_shapes_without_secret_words() {
        assert!(closed(&serde_json::json!({"why": "ok", "open": 1, "breached": 0, "window_open": true}), &BADGE_FIELDS));
        assert!(!closed(&serde_json::json!({"why": "ok", "case_no": "X"}), &BADGE_FIELDS));
        assert!(!closed(&serde_json::json!({"why": "ok", "key_fp": "x"}), &AVAIL_FIELDS));
        assert!(!closed(&serde_json::json!({"result": "ok"}), &CHECK_FIELDS));
        for f in AVAIL_FIELDS.iter().chain(CHECK_FIELDS.iter()).chain(BADGE_FIELDS.iter()) { assert!(!f.contains("key") && !f.contains("touch") && !f.contains("sign")); }
    }
    #[test] fn d5b_doors_are_read_only_and_one_way() {
        let t = std::fs::read_to_string(file!()).or_else(|_| std::fs::read_to_string("src/bridge_screen.rs")).unwrap_or_default();
        let body = t.split("#[cfg(test)]").next().unwrap_or("");
        assert!(body.contains("fadm_bridge_avail") && body.contains("fadm_bridge_check") && body.contains("fadm_bridge_badge"));
        assert!(!body.contains("insert into") && !body.contains("update desk") && !body.contains("peer_url") && !body.contains("/bridge/lease/"));
    }
    #[test] fn the_door_never_sends_secret_words() { for f in FIELDS { assert!(!f.contains("key") && !f.contains("touch") && !f.contains("sign")); } }
    #[test] fn this_file_calls_no_other_side_and_no_lease_door() {
        let t = std::fs::read_to_string(file!()).or_else(|_| std::fs::read_to_string("src/bridge_screen.rs")).unwrap_or_default();
        let body = t.split("#[cfg(test)]").next().unwrap_or("");
        assert!(!body.contains("peer_url") && !body.contains("reqwest") && !body.contains("/bridge/lease/"));
    }
    /// D5-18 the contract carries the D5 closed-contract line and the Rule 52 COMBO line.
    #[test] fn contract_carries_rule52_combo_for_d5() {
        let mut d = std::env::current_dir().unwrap(); let mut text = None;
        for _ in 0..8 { let f = d.join("docs/claude/tech-contracts/CURRENT.md"); if f.exists() { text = std::fs::read_to_string(f).ok(); break; } if !d.pop() { break; } }
        let Some(t) = text else { return };
        assert!(t.contains("BL-29CC1-D5 (SIDE: ADMIN DESK) CLOSED CONTRACT"), "contract lacks the D5 closed contract");
        assert!(t.contains("RULE 52 COMBO: S=yes M=N/A L=yes. 22 checklist lines D5-1..D5-22"), "contract lacks the D5 Rule 52 COMBO line");
    }
}
