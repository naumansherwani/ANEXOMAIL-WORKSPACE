// ANEXOMAIL ADMIN DESK bridge_refused.rs (BL-29CC1-D5C part 5 U10, 8 Dec 2026): the doors of the Refused crossings screen (Bridge page, Resolution Hub). Rust + Axum + Tokio, HTTP/3 only (the Desk router is served only by h3.rs), Desk code only (Desk Isolation law).
// Any active staff member may read (Agent view). The screen changes nothing except ONE line: Mark seen. The database doors (SQL AD71) decide who may and return words, numbers and ids only: no key, no signature, no touch, no founder note.
// ONE-WAY LAW: this file never calls Executive Command. There is NO retry door, NO send-again door and NO bulk door here (checklist U10-16, U10-25); the sender retries by itself, the Hub only answers.
// Four doors: POST /desk/v1/bridge/refused (the whole screen), /refused/seen (Mark seen), /refused/proof (the proof pack), /refused/check (Check record). Closed request bodies (a few bytes), closed answer shapes, every answer is signed by the Desk and kernel-verified in the browser (Rule 52).
use crate::bridge::owner;
use crate::door::rows;
use axum::{body::Bytes, http::{header, HeaderMap, StatusCode}, response::{IntoResponse, Response}};

fn out(status: StatusCode, body: String) -> Response { (status, [(header::CONTENT_TYPE, "application/json"), (header::CACHE_CONTROL, "no-store")], body).into_response() }
fn err(status: StatusCode, e: &str) -> Response { out(status, serde_json::json!({"error": e}).to_string()) }

/// The closed top-level answer fields of each door; a door answer with anything else is refused (future fields are added here on purpose, never by accident).
pub const SCREEN_FIELDS: [&str; 13] = ["why", "v", "now", "as_of", "range", "test", "window", "tiles", "series", "alerts", "problems", "arrivals", "arrivals_more"];
pub const SEEN_FIELDS: [&str; 4] = ["why", "seen_by", "at", "again"];
pub const PROOF_FIELDS: [&str; 9] = ["why", "v", "lines", "count", "more", "rows_total", "head", "rule", "exported_at"];
pub const CHECK_FIELDS: [&str; 5] = ["why", "result", "rows", "head", "checked_at"];
const MAX_BODY: usize = 512;
const MS_MIN: i64 = 1_577_836_800_000; // 1 Jan 2020
const MS_MAX: i64 = 4_102_444_800_000; // 1 Jan 2100

pub fn closed(j: &serde_json::Value, fields: &[&str]) -> bool {
    let Some(o) = j.as_object() else { return false };
    o.keys().all(|k| fields.contains(&k.as_str())) && o.get("why").and_then(|w| w.as_str()).is_some()
}
fn ms_ok(v: &serde_json::Value) -> Option<i64> { v.as_i64().filter(|n| (MS_MIN..=MS_MAX).contains(n)) }
fn ts(ms: Option<i64>) -> String { match ms { Some(m) => format!("to_timestamp({}.{:03})", m.div_euclid(1000), m.rem_euclid(1000)), None => "NULL".to_string() } }
fn problem_ok(s: &str) -> bool { (3..=80).contains(&s.len()) && s.bytes().all(|b| b.is_ascii_alphanumeric() || b"_.:-".contains(&b)) }

/// The closed request of the screen: an optional range word, optional from/to/as_of in epoch milliseconds, optional test switch. Anything else is refused (U10-16).
pub struct ScreenReq { pub range: String, pub from: Option<i64>, pub to: Option<i64>, pub as_of: Option<i64>, pub test: bool }
pub fn parse_screen(body: &[u8]) -> Result<ScreenReq, &'static str> {
    if body.len() > MAX_BODY { return Err("bad_body"); }
    if body.is_empty() || body == b"{}" { return Ok(ScreenReq { range: "24h".into(), from: None, to: None, as_of: None, test: false }); }
    let v: serde_json::Value = serde_json::from_slice(body).map_err(|_| "bad_body")?;
    let o = v.as_object().ok_or("bad_body")?;
    if !o.keys().all(|k| ["range", "from", "to", "as_of", "test"].contains(&k.as_str())) { return Err("bad_body"); }
    let range = match o.get("range") { None => "24h".to_string(), Some(r) => r.as_str().filter(|r| ["1h", "24h", "7d", "30d", "custom"].contains(r)).ok_or("bad_body")?.to_string() };
    let num = |k: &str| -> Result<Option<i64>, &'static str> { match o.get(k) { None | Some(serde_json::Value::Null) => Ok(None), Some(x) => ms_ok(x).map(Some).ok_or("bad_body") } };
    let (from, to, as_of) = (num("from")?, num("to")?, num("as_of")?);
    let test = match o.get("test") { None => false, Some(t) => t.as_bool().ok_or("bad_body")? };
    if range == "custom" && (from.is_none() || to.is_none()) { return Err("bad_body"); }
    if range != "custom" && (from.is_some() || to.is_some()) { return Err("bad_body"); }
    Ok(ScreenReq { range, from, to, as_of, test })
}
pub fn screen_sql(o: &str, r: &ScreenReq) -> String {
    format!("select desk.fadm_bridge_refused_screen('{o}'::uuid, {}, '{}', {}, {}, {})::text", ts(r.as_of), r.range, ts(r.from), ts(r.to), r.test)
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

/// POST /desk/v1/bridge/refused: the whole screen in one signed answer (SQL AD71 fadm_bridge_refused_screen).
pub async fn screen(h: HeaderMap, body: Bytes) -> Response {
    run(h, body, |o, b| parse_screen(b).map(|r| screen_sql(o, &r)), &SCREEN_FIELDS, "refused").await
}
/// POST /desk/v1/bridge/refused/seen: Mark seen, body {"problem": "<request number or glance:key>"}. The ONE write of this screen, append-only.
pub async fn seen(h: HeaderMap, body: Bytes) -> Response {
    run(h, body, |o, b| {
        if b.len() > MAX_BODY { return Err("bad_body"); }
        let v: serde_json::Value = serde_json::from_slice(b).map_err(|_| "bad_body")?;
        let m = v.as_object().filter(|m| m.len() == 1).ok_or("bad_body")?;
        let p = m.get("problem").and_then(|p| p.as_str()).filter(|p| problem_ok(p)).ok_or("bad_body")?;
        Ok(format!("select desk.fadm_bridge_problem_mark('{o}'::uuid, {})::text", crate::door::lit(p)))
    }, &SEEN_FIELDS, "refused seen").await
}
/// POST /desk/v1/bridge/refused/proof: the proof pack of a range (at most 90 days) or of one problem. Body {"from":ms,"to":ms,"problem"?:"..","test"?:bool}.
pub async fn proof(h: HeaderMap, body: Bytes) -> Response {
    run(h, body, |o, b| {
        if b.len() > MAX_BODY { return Err("bad_body"); }
        let v: serde_json::Value = serde_json::from_slice(b).map_err(|_| "bad_body")?;
        let m = v.as_object().ok_or("bad_body")?;
        if !m.keys().all(|k| ["from", "to", "problem", "test"].contains(&k.as_str())) { return Err("bad_body"); }
        let (from, to) = (m.get("from").and_then(ms_ok).ok_or("bad_body")?, m.get("to").and_then(ms_ok).ok_or("bad_body")?);
        let prob = match m.get("problem") { None | Some(serde_json::Value::Null) => "NULL".to_string(), Some(p) => crate::door::lit(p.as_str().filter(|p| problem_ok(p)).ok_or("bad_body")?) };
        let test = match m.get("test") { None => false, Some(t) => t.as_bool().ok_or("bad_body")? };
        Ok(format!("select desk.fadm_bridge_arrival_proof('{o}'::uuid, {}, {}, {prob}, {test})::text", ts(Some(from)), ts(Some(to))))
    }, &PROOF_FIELDS, "refused proof").await
}
/// POST /desk/v1/bridge/refused/check: Check record, recomputes the whole arrival chain. Empty body only.
pub async fn check(h: HeaderMap, body: Bytes) -> Response {
    run(h, body, |o, b| { if b.len() > 16 || (!b.is_empty() && b.as_ref() != b"{}") { return Err("bad_body"); } Ok(format!("select desk.fadm_bridge_arrival_check('{o}'::uuid)::text")) }, &CHECK_FIELDS, "refused check").await
}

#[cfg(test)]
mod tests {
    use super::*;
    /// U10-16 the closed answer shapes refuse an unknown field and carry no secret word.
    #[test] fn closed_shapes_refuse_unknown_fields() {
        assert!(closed(&serde_json::json!({"why": "ok", "v": 1, "tiles": {}}), &SCREEN_FIELDS));
        assert!(!closed(&serde_json::json!({"why": "ok", "key_fp": "x"}), &SCREEN_FIELDS));
        assert!(!closed(&serde_json::json!({"why": "ok", "nonce": "x"}), &PROOF_FIELDS));
        assert!(!closed(&serde_json::json!({"result": "ok"}), &CHECK_FIELDS));
        for f in SCREEN_FIELDS.iter().chain(SEEN_FIELDS.iter()).chain(PROOF_FIELDS.iter()).chain(CHECK_FIELDS.iter()) { assert!(!f.contains("key") && !f.contains("touch") && !f.contains("sign") && !f.contains("secret")); }
    }
    /// U10-16 the screen body: empty or {} = last 24 hours; a range word, picked dates, as-of and the test switch are the only keys.
    #[test] fn screen_body_is_closed() {
        let d = parse_screen(b"").unwrap(); assert_eq!(d.range, "24h"); assert!(!d.test && d.as_of.is_none());
        assert!(parse_screen(br#"{"range":"7d","as_of":1800000000000,"test":true}"#).is_ok());
        assert!(parse_screen(br#"{"range":"custom","from":1800000000000,"to":1800086400000}"#).is_ok());
        assert!(parse_screen(br#"{"range":"custom"}"#).is_err());                       // custom needs both dates
        assert!(parse_screen(br#"{"range":"24h","from":1800000000000}"#).is_err());    // dates only with custom
        assert!(parse_screen(br#"{"range":"1y"}"#).is_err());
        assert!(parse_screen(br#"{"range":"24h","x":1}"#).is_err());
        assert!(parse_screen(br#"{"as_of":12}"#).is_err());                            // out of the sane epoch range
        assert!(parse_screen(br#"{"test":"yes"}"#).is_err());
        assert!(parse_screen(&vec![b'{'; 600]).is_err());
    }
    /// U10-16 the SQL text carries only numbers, words from the closed list and a boolean.
    #[test] fn screen_sql_is_made_of_closed_parts() {
        let r = parse_screen(br#"{"range":"custom","from":1800000000123,"to":1800086400000,"as_of":1800090000000,"test":true}"#).unwrap();
        let q = screen_sql("00000000-0000-0000-0000-000000000001", &r);
        assert_eq!(q, "select desk.fadm_bridge_refused_screen('00000000-0000-0000-0000-000000000001'::uuid, to_timestamp(1800090000.000), 'custom', to_timestamp(1800000000.123), to_timestamp(1800086400.000), true)::text");
    }
    #[test] fn problem_words_are_checked() { assert!(problem_ok("ANEXO-M-REQ-3M8D17")); assert!(problem_ok("glance:bridge-key-1")); assert!(!problem_ok("a b")); assert!(!problem_ok("x'; drop")); assert!(!problem_ok("ab")); }
    /// U10-16 / U10-25 this file is one-way and has no send-again door: it never calls another side and has no retry word in a route.
    #[test] fn this_file_never_calls_executive_command_and_has_no_retry_door() {
        let t = std::fs::read_to_string(file!()).or_else(|_| std::fs::read_to_string("src/bridge_refused.rs")).unwrap_or_default();
        let body = t.split("#[cfg(test)]").next().unwrap_or("");
        for bad in ["peer_url", "reqwest", "/bridge/lease/", "send_again", "retry", "insert into", "update desk", "delete from"] {
            let code: String = body.lines().filter(|l| !l.trim_start().starts_with("//")).collect::<Vec<_>>().join("\n");
            assert!(!code.contains(bad), "found {bad}");
        }
        for door in ["fadm_bridge_refused_screen", "fadm_bridge_problem_mark", "fadm_bridge_arrival_proof", "fadm_bridge_arrival_check"] { assert!(body.contains(door)); }
    }
}
