// ANEXOMAIL ADMIN DESK hub_settings.rs (BL-29CC1-D5C part 3e APPLY LATER, SIDE: ADMIN DESK (RESOLUTION HUB), 8 Dec 2026): the doors of the Hub Settings SERVER COPY and of the changes a person schedules.
// Rust + Axum + Tokio. Same sealed router as every Desk door (Rule 52: the kernel MAC is checked by signed::guard before any of this runs) + a live Desk session + DBSC; the app role has NO table right, only the SECURITY DEFINER doors of SQL AD73.
// The database decides everything (closed list of 21 rows, 1 minute to 90 days ahead, one safety window, idempotency, never overwrite a newer change); this file only refuses a bad SHAPE before it reaches SQL and never builds SQL from raw text (every value goes through lit()).
// Doors: POST /desk/v1/settings/put | pull | schedule | list | act. Worker: tick_worker() lands due changes and reverts expired safety timers every 15 s with the server clock (a closed browser never stops it).
// Desk-only: no founder or awam code. The Hub never calls the founder (one-way law); a setting never leaves the Desk.
use crate::bridge::owner;
use crate::door::{lit, rows};
use axum::{body::Bytes, http::{header, HeaderMap, StatusCode}, response::{IntoResponse, Response}};
use serde::Deserialize;

fn out(status: StatusCode, body: String) -> Response { (status, [(header::CONTENT_TYPE, "application/json"), (header::CACHE_CONTROL, "no-store")], body).into_response() }
fn err(status: StatusCode, e: &str) -> Response { out(status, serde_json::json!({"error": e}).to_string()) }
fn unavailable() -> Response { err(StatusCode::SERVICE_UNAVAILABLE, "data_unavailable") }

/// The same shape as the SQL CHECK of desk.fadm_setting_key.key.
pub fn valid_key(s: &str) -> bool {
    let Some((a, b)) = s.split_once('.') else { return false };
    (3..=20).contains(&a.len()) && (3..=24).contains(&b.len()) && a.bytes().all(|c| c.is_ascii_lowercase() || c == b'_') && b.bytes().all(|c| c.is_ascii_lowercase() || c == b'_')
}
/// A value is at most 60 characters with no control character (the closed list in SQL decides the rest).
pub fn valid_value(s: &str) -> bool { s.chars().count() <= 60 && !s.chars().any(|c| c.is_control()) }
pub fn valid_request_id(s: &str) -> bool { (16..=64).contains(&s.len()) && s.bytes().all(|b| b.is_ascii_alphanumeric() || b == b'_' || b == b'-') }
pub fn valid_time(s: &str) -> bool { (10..=32).contains(&s.len()) && s.bytes().all(|b| b.is_ascii_digit() || matches!(b, b'-' | b':' | b'T' | b'Z' | b'+' | b'.')) }
pub fn valid_reason(s: &str) -> bool { let n = s.trim().chars().count(); (8..=300).contains(&n) && !s.chars().any(|c| c.is_control()) }
fn uuid_ok(s: &str) -> bool { s.len() == 36 && s.bytes().all(|b| b.is_ascii_hexdigit() || b == b'-') }

#[derive(Deserialize)] #[serde(deny_unknown_fields)] struct PutIn { key: String, value: String }
#[derive(Deserialize)] #[serde(deny_unknown_fields)] struct PullIn { after: i64 }
#[derive(Deserialize)] #[serde(deny_unknown_fields)] struct ScheduleIn { request_id: String, key: String, to: String, apply_at: String, #[serde(default)] safety_s: Option<i32>, reason: String }
#[derive(Deserialize)] #[serde(deny_unknown_fields)] struct ActIn { id: String, action: String, #[serde(default)] extend_s: Option<i32> }

/// One answer of a SQL door: NULL = not allowed (403), a "why" = the database said no (400 for a bad input, 409 for the rest), else 200 with the JSON.
async fn ask(c: &tokio_postgres::Client, sql: String, what: &str) -> Response {
    match tokio::time::timeout(std::time::Duration::from_secs(8), rows(c, &sql)).await {
        Ok(Ok(v)) => match v.first().and_then(|r| r.get(0)) {
            None => err(StatusCode::FORBIDDEN, "not_allowed"),
            Some(j) => {
                let st = match serde_json::from_str::<serde_json::Value>(j).ok().and_then(|x| x.get("why").and_then(|w| w.as_str().map(str::to_string))) {
                    None => StatusCode::OK,
                    Some(w) if w == "bad_input" => StatusCode::BAD_REQUEST,
                    Some(w) if w == "slow_down" => StatusCode::TOO_MANY_REQUESTS,
                    Some(_) => StatusCode::CONFLICT,
                };
                out(st, j.to_string())
            }
        },
        Ok(Err(e)) => { eprintln!("desk settings {what}: db: {e}"); unavailable() }
        Err(_) => unavailable(),
    }
}

/// POST /desk/v1/settings/put {key, value}: the browser writes a row it changed to the person's server copy.
pub async fn put(h: HeaderMap, body: Bytes) -> Response {
    let (c, o) = match owner(&h).await { Ok(x) => x, Err(r) => return r };
    if body.len() > 512 { return err(StatusCode::PAYLOAD_TOO_LARGE, "too_large"); }
    let Ok(b) = serde_json::from_slice::<PutIn>(&body) else { return err(StatusCode::BAD_REQUEST, "bad_body") };
    if !valid_key(&b.key) || !valid_value(&b.value) { return err(StatusCode::BAD_REQUEST, "bad_body"); }
    ask(&c, format!("select desk.fadm_setting_put('{o}'::uuid, {}, {})::text", lit(&b.key), lit(&b.value)), "put").await
}
/// POST /desk/v1/settings/pull {after}: what landed or was reverted on the server since the last event the browser saw.
pub async fn pull(h: HeaderMap, body: Bytes) -> Response {
    let (c, o) = match owner(&h).await { Ok(x) => x, Err(r) => return r };
    if body.len() > 128 { return err(StatusCode::PAYLOAD_TOO_LARGE, "too_large"); }
    let Ok(b) = serde_json::from_slice::<PullIn>(&body) else { return err(StatusCode::BAD_REQUEST, "bad_body") };
    if b.after < 0 { return err(StatusCode::BAD_REQUEST, "bad_body"); }
    ask(&c, format!("select desk.fadm_setting_pull('{o}'::uuid, {})::text", b.after), "pull").await
}
/// POST /desk/v1/settings/schedule {request_id, key, to, apply_at, safety_s?, reason}: schedule one change (200 {id,duplicate}; 409 the database said no).
pub async fn schedule(h: HeaderMap, body: Bytes) -> Response {
    let (c, o) = match owner(&h).await { Ok(x) => x, Err(r) => return r };
    if body.len() > 1024 { return err(StatusCode::PAYLOAD_TOO_LARGE, "too_large"); }
    let Ok(b) = serde_json::from_slice::<ScheduleIn>(&body) else { return err(StatusCode::BAD_REQUEST, "bad_body") };
    if !valid_request_id(&b.request_id) || !valid_key(&b.key) || !valid_value(&b.to) || !valid_time(&b.apply_at) || !valid_reason(&b.reason) || b.safety_s.map(|s| !matches!(s, 300 | 3600 | 86400)).unwrap_or(false) { return err(StatusCode::BAD_REQUEST, "bad_body"); }
    let safety = b.safety_s.map(|s| s.to_string()).unwrap_or_else(|| "NULL".into());
    ask(&c, format!("select desk.fadm_setting_schedule('{o}'::uuid, {}, {}, {}, {}::timestamptz, {safety}::integer, {})::text", lit(&b.request_id), lit(&b.key), lit(&b.to), lit(&b.apply_at), lit(b.reason.trim())), "schedule").await
}
/// POST /desk/v1/settings/list {}: my scheduled changes with their state (the newest 50).
pub async fn list(h: HeaderMap, body: Bytes) -> Response {
    let (c, o) = match owner(&h).await { Ok(x) => x, Err(r) => return r };
    if body.len() > 64 { return err(StatusCode::PAYLOAD_TOO_LARGE, "too_large"); }
    ask(&c, format!("select desk.fadm_setting_list('{o}'::uuid)::text"), "list").await
}
/// POST /desk/v1/settings/act {id, action: keep | cancel | extend, extend_s?}.
pub async fn act(h: HeaderMap, body: Bytes) -> Response {
    let (c, o) = match owner(&h).await { Ok(x) => x, Err(r) => return r };
    if body.len() > 256 { return err(StatusCode::PAYLOAD_TOO_LARGE, "too_large"); }
    let Ok(b) = serde_json::from_slice::<ActIn>(&body) else { return err(StatusCode::BAD_REQUEST, "bad_body") };
    if !uuid_ok(&b.id) || !matches!(b.action.as_str(), "keep" | "cancel" | "extend") || b.extend_s.map(|s| !matches!(s, 300 | 3600 | 86400)).unwrap_or(false) || (b.action == "extend" && b.extend_s.is_none()) { return err(StatusCode::BAD_REQUEST, "bad_body"); }
    let ext = b.extend_s.map(|s| s.to_string()).unwrap_or_else(|| "NULL".into());
    ask(&c, format!("select desk.fadm_setting_act('{o}'::uuid, {}::uuid, {}, {ext}::integer)::text", lit(&b.id), lit(&b.action)), "act").await
}

/// The worker: every 15 seconds the SERVER clock lands due changes and reverts safety timers that ran out, with no browser open.
pub async fn tick_worker() {
    let mut tick = tokio::time::interval(std::time::Duration::from_secs(15));
    tick.set_missed_tick_behavior(tokio::time::MissedTickBehavior::Skip);
    loop {
        tick.tick().await;
        if let Ok(c) = crate::door::connect().await {
            match rows(&c, "select desk.fadm_setting_tick_all()::text").await {
                Ok(v) => { let n = v.first().and_then(|r| r.get(0)).and_then(|x| x.parse::<i64>().ok()).unwrap_or(0); if n > 0 { eprintln!("desk settings: {n} scheduled change(s) landed or ran out"); } }
                Err(e) => eprintln!("desk settings: tick failed: {e}"),
            }
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    #[test] fn key_shape_is_the_sql_shape() { assert!(valid_key("appearance.anim")); assert!(valid_key("notifications.urgent_only")); assert!(!valid_key("appearance")); assert!(!valid_key("Appearance.anim")); assert!(!valid_key("a.anim")); assert!(!valid_key("appearance.an im")); assert!(!valid_key("x'; drop table")); }
    #[test] fn value_has_no_control_and_is_short() { assert!(valid_value("calm")); assert!(valid_value("")); assert!(!valid_value("a\nb")); assert!(!valid_value(&"x".repeat(61))); assert!(valid_value(&"x".repeat(60))); }
    #[test] fn request_id_and_time_and_reason_shapes() {
        assert!(valid_request_id("req-aaaaaaaaaaaaaaaa")); assert!(!valid_request_id("short")); assert!(!valid_request_id(&"a".repeat(65))); assert!(!valid_request_id("req aaaaaaaaaaaaaaaaaa"));
        assert!(valid_time("2026-12-09T10:00:00Z")); assert!(!valid_time("tomorrow")); assert!(!valid_time("2026-12-09; drop"));
        assert!(valid_reason("Quieter glow tonight")); assert!(!valid_reason("short")); assert!(!valid_reason("        ")); assert!(!valid_reason("tab\there is not allowed"));
    }
    #[test] fn bodies_are_closed() {
        assert!(serde_json::from_str::<PutIn>(r#"{"key":"a.b","value":"1","extra":1}"#).is_err());
        assert!(serde_json::from_str::<ScheduleIn>(r#"{"request_id":"req-aaaaaaaaaaaaaaaa","key":"appearance.anim","to":"fast","apply_at":"2026-12-09T10:00:00Z","reason":"Faster cards today","who":"x"}"#).is_err());
        assert!(serde_json::from_str::<ScheduleIn>(r#"{"request_id":"req-aaaaaaaaaaaaaaaa","key":"appearance.anim","to":"fast","apply_at":"2026-12-09T10:00:00Z","safety_s":300,"reason":"Faster cards today"}"#).is_ok());
        assert!(serde_json::from_str::<ActIn>(r#"{"id":"x","action":"keep","owner":"x"}"#).is_err());
        assert!(uuid_ok("123e4567-e89b-12d3-a456-426614174000")); assert!(!uuid_ok("123e4567"));
    }
}
