//! FH-1 (1 Dec 2026): the founder HEARTBEAT. A Tokio worker probes the services the founder server can measure for itself every 4 seconds and writes one row each
//! (E208 public.fhb_probe, through the service_role door fhb_probe_record). A service that is NOT measured here is never invented: it stays "unknown" (a result older than 3 intervals = 12 s is unknown, never green).
//! The ONE read door POST /founder/v1/heartbeat {} answers the list, signed like every founder answer; closed words and numbers only (OWASP logging).
//! Model: the Desk's probes.rs (same row model, same stale rule). Nothing is shared with the Desk (DESK ISOLATION LAW).
use crate::passkey::{self as pk, refuse, sbx};
use crate::S;
use axum::{extract::State, http::{HeaderMap, StatusCode}, response::Response};
use serde_json::{json, Value};
use std::sync::atomic::{AtomicBool, Ordering};
use std::time::{Duration, Instant};

/// Set by main.rs when the HTTP/3 (UDP 443) listener task is spawned; cleared if that task ever ends.
pub static H3_UP: AtomicBool = AtomicBool::new(false);
pub const EVERY_S: u64 = 4;
const STATES: [&str; 4] = ["operational", "degraded", "outage", "unknown"];

/// One probe round; returns the (service, ok, latency_ms) triples it measured. Pure of the database so it can be tested.
pub fn measure_local(signer: Option<&crate::sign::EdKeys>, h3_up: bool) -> Vec<(&'static str, bool, i32)> {
    let mut v = Vec::new();
    if let Some(ed) = signer {
        let t = Instant::now();
        let s = ed.sign(0, "{\"hb\":1}");
        v.push(("signer", !s.is_empty(), t.elapsed().as_millis().min(600_000) as i32));
    }
    if h3_up { v.push(("h3_edge", true, 0)); } else if H3_SEEN.load(Ordering::Relaxed) { v.push(("h3_edge", false, 0)); }
    v
}
/// true once the listener has ever been up: a listener that never started stays unknown, one that went down is an outage.
static H3_SEEN: AtomicBool = AtomicBool::new(false);
pub fn h3_mark(up: bool) { if up { H3_SEEN.store(true, Ordering::Relaxed); } H3_UP.store(up, Ordering::Relaxed); }

pub async fn worker(st: S) {
    let Some(sb) = st.sb.clone() else { eprintln!("founder: heartbeat OFF (no database)"); return; };
    eprintln!("founder: heartbeat worker ON (every {EVERY_S} s; db, signer, h3_edge measured; others stay unknown)");
    let mut tick = tokio::time::interval(Duration::from_secs(EVERY_S));
    tick.set_missed_tick_behavior(tokio::time::MissedTickBehavior::Delay);
    loop {
        tick.tick().await;
        let t = Instant::now();
        let ok = sb.rpc("fhb_status", json!({})).await.map(|v| v["why"] == "ok").unwrap_or(false);   // the database round trip itself is the db probe
        let ms = t.elapsed().as_millis().min(600_000) as i32;
        let _ = sb.rpc("fhb_probe_record", json!({"p_service": "db", "p_ok": ok, "p_latency_ms": ms})).await;
        for (svc, ok, ms) in measure_local(st.ed.as_ref(), H3_UP.load(Ordering::Relaxed)) {
            let _ = sb.rpc("fhb_probe_record", json!({"p_service": svc, "p_ok": ok, "p_latency_ms": ms})).await;
        }
    }
}

/// Only closed words and numbers leave the server.
pub fn status_body(v: &Value) -> Value {
    let arr = v["services"].as_array().cloned().unwrap_or_default();
    let list: Vec<Value> = arr.iter().filter_map(|s| {
        let svc = s["service"].as_str()?; let label = s["label"].as_str()?; let state = s["state"].as_str()?;
        if !STATES.contains(&state) || !svc.bytes().all(|b| b.is_ascii_lowercase() || b.is_ascii_digit() || b == b'_') { return None; }
        Some(json!({"service": svc, "label": label.chars().take(80).collect::<String>(), "critical": s["critical"].as_bool().unwrap_or(false), "state": state,
                    "age_s": s["age_s"].as_i64(), "latency_ms": s["latency_ms"].as_i64()}))
    }).collect();
    json!({"why": "ok", "services": list, "every_s": EVERY_S, "stale_s": EVERY_S * 3})
}

/// POST /founder/v1/heartbeat {}: the pipeline rows (signed answer, founder sign-in + device token).
pub async fn heartbeat(State(st): State<S>, h: HeaderMap, body: axum::body::Bytes) -> Response {
    if let Err(r) = pk::ctx(&st, &h, "/founder/v1/heartbeat", &body, false).await { return r; }
    let sb = match sbx(&st) { Ok(s) => s, Err(r) => return r };
    if !(body.is_empty() || &body[..] == b"{}") { return refuse(StatusCode::BAD_REQUEST, "bad_body"); }
    match sb.rpc_msg("fhb_status", json!({})).await {
        Ok(v) => { let mut r = crate::signed(&st, status_body(&v)); *r.status_mut() = StatusCode::OK; r }
        Err(e) => pk::sql_err(e),
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    #[test] fn only_closed_words_and_numbers_leave_the_server() {
        let b = status_body(&json!({"services": [
            {"service": "db", "label": "Founder database", "critical": true, "state": "operational", "age_s": 2, "latency_ms": 12, "secret": "x"},
            {"service": "DROP;", "label": "bad", "state": "operational"}, {"service": "tls", "label": "t", "state": "green"}]}));
        let l = b["services"].as_array().unwrap();
        assert_eq!(l.len(), 1); assert!(l[0].get("secret").is_none()); assert_eq!(l[0]["state"], "operational"); assert_eq!(b["stale_s"], 12);
    }
    #[test] fn an_unmeasured_service_is_never_reported() {
        h3_mark(false);
        assert!(measure_local(None, false).is_empty());                 // no signer, listener never up: nothing is invented
        h3_mark(true); let m = measure_local(None, true); assert_eq!(m, vec![("h3_edge", true, 0)]);
        h3_mark(false); assert_eq!(measure_local(None, false), vec![("h3_edge", false, 0)]);   // was up, now down = outage evidence
    }
}
