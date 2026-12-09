// ANEXOMAIL ADMIN DESK bridge_reliability.rs (BL-29CC1-D5C part 6 step 1 U11 Reliability, 9 Dec 2026): the ONE door of the Reliability tab (Bridge page, Resolution Hub). Rust + Axum + Tokio, HTTP/3 only (the Desk router is served only by h3.rs), Desk code only (Desk Isolation law).
// Any active staff member may read (Agent view). The door changes nothing the person sees: SQL AD76 (fadm_bridge_reliability) decides who may, freezes the completed days by itself and returns counts, percentages and closed words only: no key, no signature, no request number, no company, no founder note.
// ONE-WAY LAW: this file never calls Executive Command, has no send-again door and no bulk door; the sender sends by itself, the Hub only measures.
// RULE 52 (hybrid): the answer of this door is signed by the Desk with Ed25519 AND ML-DSA-65 (RFC 9421, WIMSE nonce echo) in the shared Desk answer layer, and the browser kernel verifies BOTH halves before a number is drawn; a bad answer shows "Data unavailable".
// One door: POST /desk/v1/bridge/reliability. Closed request body (a few bytes), closed answer shape, 12 second limit, the word slow_down (the bulkhead of SQL AD76) becomes HTTP 429.
use crate::bridge::owner;
use crate::door::rows;
use axum::{body::Bytes, http::{header, HeaderMap, StatusCode}, response::{IntoResponse, Response}};

fn out(status: StatusCode, body: String) -> Response { (status, [(header::CONTENT_TYPE, "application/json"), (header::CACHE_CONTROL, "no-store")], body).into_response() }
fn err(status: StatusCode, e: &str) -> Response { out(status, serde_json::json!({"error": e}).to_string()) }

/// The closed top-level answer fields of the door; an answer with anything else is refused (a future field is added here on purpose, never by accident).
pub const RELIABILITY_FIELDS: [&str; 20] = ["why", "v", "now", "as_of", "test", "window", "success", "latency", "attempts", "hybrid", "quality", "per_purpose", "reasons", "waiting", "history", "over_limit_buckets", "unusual_buckets", "previous", "min_n", "frozen"];
/// The three windows of the tab: 24 hours (hourly buckets), 30 days and 90 days (daily buckets).
pub const WINDOWS: [&str; 3] = ["24h", "30d", "90d"];
const MAX_BODY: usize = 256;
const MS_MIN: i64 = 1_577_836_800_000; // 1 Jan 2020
const MS_MAX: i64 = 4_102_444_800_000; // 1 Jan 2100

pub fn closed(j: &serde_json::Value, fields: &[&str]) -> bool {
    let Some(o) = j.as_object() else { return false };
    o.keys().all(|k| fields.contains(&k.as_str())) && o.get("why").and_then(|w| w.as_str()).is_some()
}
fn ms_ok(v: &serde_json::Value) -> Option<i64> { v.as_i64().filter(|n| (MS_MIN..=MS_MAX).contains(n)) }
fn ts(ms: Option<i64>) -> String { match ms { Some(m) => format!("to_timestamp({}.{:03})", m.div_euclid(1000), m.rem_euclid(1000)), None => "NULL".to_string() } }

/// The closed request of the tab: a window word, an optional as-of moment in epoch milliseconds (the past-moment picker of U10), an optional test switch. Anything else is refused.
pub struct ReliabilityReq { pub window: String, pub as_of: Option<i64>, pub test: bool }
pub fn parse_req(body: &[u8]) -> Result<ReliabilityReq, &'static str> {
    if body.len() > MAX_BODY { return Err("bad_body"); }
    if body.is_empty() || body == b"{}" { return Ok(ReliabilityReq { window: "24h".into(), as_of: None, test: false }); }
    let v: serde_json::Value = serde_json::from_slice(body).map_err(|_| "bad_body")?;
    let o = v.as_object().ok_or("bad_body")?;
    if !o.keys().all(|k| ["window", "as_of", "test"].contains(&k.as_str())) { return Err("bad_body"); }
    let window = match o.get("window") { None => "24h".to_string(), Some(w) => w.as_str().filter(|w| WINDOWS.contains(w)).ok_or("bad_body")?.to_string() };
    let as_of = match o.get("as_of") { None | Some(serde_json::Value::Null) => None, Some(x) => Some(ms_ok(x).ok_or("bad_body")?) };
    let test = match o.get("test") { None => false, Some(t) => t.as_bool().ok_or("bad_body")? };
    Ok(ReliabilityReq { window, as_of, test })
}
pub fn reliability_sql(o: &str, r: &ReliabilityReq) -> String {
    format!("select desk.fadm_bridge_reliability('{o}'::uuid, '{}', {}, {})::text", r.window, r.test, ts(r.as_of))
}

/// POST /desk/v1/bridge/reliability: the whole tab in one signed answer (SQL AD76 fadm_bridge_reliability). Run the SQL door, require a closed answer shape, map the words to statuses.
pub async fn reliability(h: HeaderMap, body: Bytes) -> Response {
    let (c, o) = match owner(&h).await { Ok(x) => x, Err(r) => return r };
    let q = match parse_req(&body) { Ok(r) => reliability_sql(&o, &r), Err(e) => return err(StatusCode::BAD_REQUEST, e) };
    match tokio::time::timeout(std::time::Duration::from_secs(12), rows(&c, &q)).await {
        Ok(Ok(v)) => match v.first().and_then(|r| r.get(0)).and_then(|t| serde_json::from_str::<serde_json::Value>(t).ok()) {
            Some(j) if closed(&j, &RELIABILITY_FIELDS) => match j.get("why").and_then(|w| w.as_str()).unwrap_or("") {
                "ok" => out(StatusCode::OK, j.to_string()),
                "not_staff" => err(StatusCode::FORBIDDEN, "not_allowed"),
                "bad_input" => err(StatusCode::BAD_REQUEST, "bad_input"),
                "slow_down" => err(StatusCode::TOO_MANY_REQUESTS, "slow_down"),
                _ => err(StatusCode::SERVICE_UNAVAILABLE, "data_unavailable"),
            },
            _ => err(StatusCode::SERVICE_UNAVAILABLE, "data_unavailable"),
        },
        Ok(Err(e)) => { eprintln!("desk bridge reliability: db: {e}"); err(StatusCode::SERVICE_UNAVAILABLE, "data_unavailable") }
        Err(_) => { eprintln!("desk bridge reliability: timeout"); err(StatusCode::SERVICE_UNAVAILABLE, "data_unavailable") }
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    /// U11-6 the closed answer shape refuses an unknown field and carries no secret word.
    #[test] fn closed_shape_refuses_unknown_fields() {
        assert!(closed(&serde_json::json!({"why": "ok", "v": 1, "success": {}, "frozen": {}}), &RELIABILITY_FIELDS));
        assert!(!closed(&serde_json::json!({"why": "ok", "key_fp": "x"}), &RELIABILITY_FIELDS));
        assert!(!closed(&serde_json::json!({"why": "ok", "request_id": "x"}), &RELIABILITY_FIELDS));
        assert!(!closed(&serde_json::json!({"why": "ok", "company": "x"}), &RELIABILITY_FIELDS));
        assert!(!closed(&serde_json::json!({"success": {}}), &RELIABILITY_FIELDS));
        assert!(!closed(&serde_json::json!(["why"]), &RELIABILITY_FIELDS));
        for f in RELIABILITY_FIELDS.iter() { assert!(!f.contains("key") && !f.contains("touch") && !f.contains("sign") && !f.contains("secret") && !f.contains("request") && !f.contains("company")); }
        let mut sorted = RELIABILITY_FIELDS.to_vec(); sorted.sort(); sorted.dedup(); assert_eq!(sorted.len(), RELIABILITY_FIELDS.len());
    }
    /// U11-1 the request: empty or {} = the last 24 hours, real data; a window word, an as-of moment and the test switch are the only keys.
    #[test] fn request_body_is_closed() {
        let d = parse_req(b"").unwrap(); assert_eq!(d.window, "24h"); assert!(!d.test && d.as_of.is_none());
        assert_eq!(parse_req(b"{}").unwrap().window, "24h");
        assert_eq!(parse_req(br#"{"window":"90d"}"#).unwrap().window, "90d");
        assert!(parse_req(br#"{"window":"30d","as_of":1800000000000,"test":true}"#).is_ok());
        assert!(parse_req(br#"{"window":"30d","as_of":null}"#).is_ok());
        assert!(parse_req(br#"{"window":"7d"}"#).is_err());
        assert!(parse_req(br#"{"window":"custom"}"#).is_err());
        assert!(parse_req(br#"{"window":"24h","from":1800000000000}"#).is_err());
        assert!(parse_req(br#"{"as_of":12}"#).is_err());                    // out of the sane epoch range
        assert!(parse_req(br#"{"as_of":"yesterday"}"#).is_err());
        assert!(parse_req(br#"{"test":"yes"}"#).is_err());
        assert!(parse_req(br#"[1]"#).is_err());
        assert!(parse_req(&vec![b'{'; 300]).is_err());
    }
    /// U11-6 the SQL text carries only a window word from the closed list, a boolean and one number.
    #[test] fn sql_is_made_of_closed_parts() {
        let r = parse_req(br#"{"window":"30d","as_of":1800090000123,"test":true}"#).unwrap();
        assert_eq!(reliability_sql("00000000-0000-0000-0000-000000000001", &r), "select desk.fadm_bridge_reliability('00000000-0000-0000-0000-000000000001'::uuid, '30d', true, to_timestamp(1800090000.123))::text");
        let d = parse_req(b"").unwrap();
        assert_eq!(reliability_sql("00000000-0000-0000-0000-000000000001", &d), "select desk.fadm_bridge_reliability('00000000-0000-0000-0000-000000000001'::uuid, '24h', false, NULL)::text");
    }
    /// U11-25 the bulkhead word of the database becomes HTTP 429 and nothing else does.
    #[test] fn the_door_maps_the_words() {
        let t = std::fs::read_to_string(file!()).or_else(|_| std::fs::read_to_string("src/bridge_reliability.rs")).unwrap_or_default();
        let body = t.split("#[cfg(test)]").next().unwrap_or("");
        for w in ["\"slow_down\" => err(StatusCode::TOO_MANY_REQUESTS", "\"not_staff\" => err(StatusCode::FORBIDDEN", "\"bad_input\" => err(StatusCode::BAD_REQUEST", "data_unavailable"] { assert!(body.contains(w), "missing {w}"); }
    }
    /// U11-6 this file is one-way: it never calls another side, has no send-again door and no write of its own; the one door it runs is the SQL door of AD76.
    #[test] fn this_file_never_calls_executive_command_and_writes_nothing() {
        let t = std::fs::read_to_string(file!()).or_else(|_| std::fs::read_to_string("src/bridge_reliability.rs")).unwrap_or_default();
        let body = t.split("#[cfg(test)]").next().unwrap_or("");
        let code: String = body.lines().filter(|l| !l.trim_start().starts_with("//")).collect::<Vec<_>>().join("\n");
        for bad in ["peer_url", "reqwest", "/bridge/lease/", "send_again", "insert into", "update desk", "delete from", "truncate"] { assert!(!code.contains(bad), "found {bad}"); }
        assert!(code.contains("fadm_bridge_reliability"));
        assert!(!code.contains("fadm_bridge_reliability_check"), "the self-check is for the installer, never a route");
    }
}
