// faultx_glue: the page fault reporter on the Rust engine (K11.3.D). PUBLIC, because a page can break before anyone has signed in.
//   fault.report   {kind, message, severity?, route?, stack?, fingerprint?}   -> {kept}
//   fault.trigger  {trigger_type, route?, target_label?, hit_count?}          -> {kept}
// The database functions glitch_log and glitch_trigger_log (noise rules, one alert per fault, hourly cap) stay as they are. New in front of them: closed kinds,
// a stranger cannot raise "critical", addresses and secrets are taken out again here (the browser already does it), a brake per network address and for all.

use crate::{faultx_core as c, signx_core as sc};
use axum::{http::{HeaderMap, StatusCode}, response::IntoResponse};
use serde_json::{json, Value};
use std::sync::{Mutex, OnceLock};

type Resp = axum::response::Response;

pub fn public_owns(proc: &str) -> bool { c::owns_name(proc) }
pub fn owns(_proc: &str) -> bool { false }
pub async fn dispatch(_proc: &str, _token: &str, _input: &Value) -> Resp { crate::err(StatusCode::NOT_FOUND, "unknown_proc", "unknown proc").into_response() }

fn t(v: &Value, k: &str) -> String { v.get(k).and_then(|x| x.as_str()).unwrap_or("").to_string() }

fn braked(ip: &str) -> bool {
    static W: OnceLock<Mutex<sc::Window>> = OnceLock::new();
    let now = std::time::SystemTime::now().duration_since(std::time::UNIX_EPOCH).map(|d| d.as_millis() as u64).unwrap_or(0);
    match W.get_or_init(|| Mutex::new(sc::Window::default())).lock() {
        Ok(mut w) => w.too_many(&format!("ip:{ip}"), now, 60_000, c::PER_IP_MINUTE) || w.too_many("all", now, 60_000, c::ALL_MINUTE),
        Err(_) => true,
    }
}

pub(crate) fn call(proc: &str, i: &Value) -> Option<(&'static str, Value)> {
    let route = c::clean_route(&t(i, "route"));
    if proc == "fault.report" {
        let kind = t(i, "kind");
        let msg = c::clean_text(&t(i, "message"), 600);
        if !c::KINDS.contains(&kind.as_str()) || msg.is_empty() { return None; }
        let fp = c::clean_text(&t(i, "fingerprint"), 160);
        // SQL E289 glitch_report289 cleans again in the database (no person, no recording, no page query, never critical) and brakes a flood
        return Some(("glitch_report289", json!({ "_kind": kind, "_message": msg, "_severity": c::severity(&t(i, "severity")), "_route": route, "_fingerprint": if fp.is_empty() { Value::Null } else { json!(fp) } })));
    }
    let kind = t(i, "trigger_type");
    if !c::TRIGGERS.contains(&kind.as_str()) { return None; }
    let n = i.get("hit_count").and_then(|x| x.as_i64()).unwrap_or(1).clamp(1, 50);
    Some(("glitch_trigger289", json!({ "_trigger": kind, "_route": route, "_label": c::clean_text(&t(i, "target_label"), 60), "_hits": n })))
}

pub async fn public(proc: &str, input: &Value, headers: &HeaderMap) -> Resp {
    let ip = sc::client_ip_from_xff(headers.get("x-forwarded-for").and_then(|v| v.to_str().ok()).unwrap_or(""));
    if braked(&sc::net_key(&ip)) { return crate::err(StatusCode::TOO_MANY_REQUESTS, "too_many_requests", "Too many reports. Please wait a minute.").into_response(); }
    let Some((func, body)) = call(proc, input) else { return crate::err(StatusCode::BAD_REQUEST, "bad_report", "This report has the wrong shape.").into_response(); };
    match crate::sb_rpc(func, body).await {
        // the database answer carries record ids and counts: a stranger learns only that it arrived
        Ok(_) => crate::ok(json!({ "kept": true })).into_response(),
        Err(e) => {
            eprintln!("[faultx] {func}: {}", e.chars().take(200).collect::<String>());
            crate::err(StatusCode::BAD_GATEWAY, "not_kept", "The report could not be kept.").into_response()
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    #[test]
    fn faultx_builds_only_clean_calls() {
        let (f, b) = call("fault.report", &json!({ "kind": "js_error", "message": "x failed for a@b.com", "severity": "critical", "route": "/join?token=s", "meta": { "url": "https://x/?t=1" }, "user_id": "u", "recording_url": "https://evil" })).unwrap();
        assert_eq!(f, "glitch_report289");
        assert_eq!((b["_severity"].as_str(), b["_route"].as_str(), b["_message"].as_str()), (Some("error"), Some("/join"), Some("x failed for [address]")));
        assert!(b.get("_recording_url").is_none() && b.get("_user").is_none() && b.get("_meta").is_none() && b.as_object().unwrap().len() == 5);
        assert!(call("fault.report", &json!({ "kind": "x", "message": "m" })).is_none() && call("fault.report", &json!({ "kind": "js_error" })).is_none());
        let (_, b) = call("fault.trigger", &json!({ "trigger_type": "rage_click", "hit_count": 999_999 })).unwrap();
        assert_eq!(b["_hits"], json!(50));
    }
    #[test]
    fn faultx_brake_holds_one_address() {
        let n = (0..40).filter(|_| !braked("203.0.113.77")).count();
        assert_eq!(n, c::PER_IP_MINUTE);
    }
}
