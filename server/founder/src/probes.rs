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


// ---- R1 (1 Dec 2026, his 12:49 order): the four services the server CAN measure for itself, each over the real address its own worker already uses. Never invented:
// an address that is not set (or not loopback) = that service stays "unknown". Closed words and numbers only leave the server.
#[derive(Debug, PartialEq)]
pub enum Target { Unix(String), Tcp(String) }
/// Only a unix socket path or a loopback host:port is ever probed (the same rule as the mail workers); anything else is "not measured".
pub fn target(raw: Option<&str>) -> Option<Target> {
    let r = raw?.trim();
    if r.starts_with('/') && r.len() < 200 && !r.contains("..") { return Some(Target::Unix(r.to_string())); }
    let ok = r.starts_with("127.0.0.1:") || r.starts_with("[::1]:") || r.starts_with("localhost:");
    let port_ok = r.rsplit(':').next().map(|p| p.parse::<u16>().map(|n| n > 0).unwrap_or(false)).unwrap_or(false);
    if ok && port_ok && r.len() < 40 { Some(Target::Tcp(r.to_string())) } else { None }
}
async fn first_line<S: tokio::io::AsyncRead + Unpin>(s: &mut S) -> String {
    use tokio::io::AsyncReadExt; let mut b = [0u8; 64]; let n = s.read(&mut b).await.unwrap_or(0); String::from_utf8_lossy(&b[..n]).into_owned()
}
/// SMTP/LMTP greeting: the server answers "220" (SMTP) with its banner; a closed port or no greeting = not ok.
pub async fn probe_greeting(t: &Target) -> (bool, i32) {
    let t0 = Instant::now();
    let work = async { match t { Target::Tcp(a) => { let mut s = tokio::net::TcpStream::connect(a).await.ok()?; Some(first_line(&mut s).await) } Target::Unix(a) => { let mut s = tokio::net::UnixStream::connect(a).await.ok()?; Some(first_line(&mut s).await) } } };
    let ok = matches!(tokio::time::timeout(Duration::from_secs(3), work).await, Ok(Some(l)) if l.starts_with("220"));
    (ok, t0.elapsed().as_millis().min(600_000) as i32)
}
/// clamd answers PONG to zPING (the same protocol the founder scanner already speaks).
pub async fn probe_clamd(t: &Target) -> (bool, i32) {
    use tokio::io::AsyncWriteExt;
    let t0 = Instant::now();
    let work = async { match t {
        Target::Tcp(a) => { let mut s = tokio::net::TcpStream::connect(a).await.ok()?; s.write_all(b"zPING\0").await.ok()?; Some(first_line(&mut s).await) }
        Target::Unix(a) => { let mut s = tokio::net::UnixStream::connect(a).await.ok()?; s.write_all(b"zPING\0").await.ok()?; Some(first_line(&mut s).await) } } };
    let ok = matches!(tokio::time::timeout(Duration::from_secs(3), work).await, Ok(Some(l)) if l.starts_with("PONG"));
    (ok, t0.elapsed().as_millis().min(600_000) as i32)
}

pub async fn worker(st: S) {
    let Some(sb) = st.sb.clone() else { eprintln!("founder: heartbeat OFF (no database)"); return; };
    eprintln!("founder: heartbeat worker ON (every {EVERY_S} s; db, signer, h3_edge always; mail_in, mail_out, clamav, ledger when their address is set; the rest stay unknown)");
    let (mail_in, clam) = (target(std::env::var("FMAIL_LMTP_BIND").ok().as_deref()), target(std::env::var("FMAIL_CLAMD").ok().as_deref()));
    // E209: the outbound signal comes from the real outbox (oldest due mail, stuck in flight, failure ratio), not from a port: the sender runs direct MX and has no loopback address to ping
    let mail_out = std::env::var("FMAIL_SEND").map(|v| v == "on").unwrap_or(false);
    eprintln!("founder: heartbeat extra probes: ledger every 300 s; mail_in {}, mail_out (outbox) {}, clamav {}", mail_in.is_some(), mail_out, clam.is_some());
    let mut n: u64 = 0;
    let mut tick = tokio::time::interval(Duration::from_secs(EVERY_S));
    tick.set_missed_tick_behavior(tokio::time::MissedTickBehavior::Delay);
    loop {
        tick.tick().await;
        n += 1;
        if n % 20 == 1 {   // every 80 s (an answer stays fresh for 3 x 60 s)
            if let Some(t) = &mail_in { let (ok, ms) = probe_greeting(t).await; let _ = sb.rpc("fhb_probe_record", json!({"p_service": "mail_in", "p_ok": ok, "p_latency_ms": ms})).await; }
            if mail_out { let _ = sb.rpc("fhb_mail_out_probe", json!({})).await; }   // E209: the real outbox (overdue, stuck, failure ratio, trend row)
            if let Some(t) = &clam { let (ok, ms) = probe_clamd(t).await; let _ = sb.rpc("fhb_probe_record", json!({"p_service": "clamav", "p_ok": ok, "p_latency_ms": ms})).await; }
        }
        if n % 75 == 1 {   // every 300 s: the audit hash chain verifies end to end (the verify function answers NULL when intact)
            let t0 = Instant::now();
            let ok = matches!(sb.rpc_msg("founder_audit_verify", json!({"p_from": 1})).await, Ok(v) if v.is_null());
            let _ = sb.rpc("fhb_probe_record", json!({"p_service": "ledger", "p_ok": ok, "p_latency_ms": t0.elapsed().as_millis().min(600_000) as i32})).await;
        }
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
    #[test] fn only_loopback_or_a_unix_socket_is_ever_probed() {
        assert_eq!(target(Some("127.0.0.1:2525")), Some(Target::Tcp("127.0.0.1:2525".into())));
        assert_eq!(target(Some("/var/run/clamav/clamd.ctl")), Some(Target::Unix("/var/run/clamav/clamd.ctl".into())));
        for bad in ["0.0.0.0:2525", "10.0.0.5:25", "example.com:25", "127.0.0.1:0", "127.0.0.1:x", "/a/../b", ""] { assert_eq!(target(Some(bad)), None, "{bad}"); }
        assert_eq!(target(None), None);
    }
    #[tokio::test] async fn a_closed_port_is_not_ok_and_a_greeting_is_ok() {
        let l = tokio::net::TcpListener::bind("127.0.0.1:0").await.unwrap(); let a = l.local_addr().unwrap().to_string();
        tokio::spawn(async move { use tokio::io::AsyncWriteExt; if let Ok((mut s, _)) = l.accept().await { let _ = s.write_all(b"220 test ready\r\n").await; } });
        let (ok, _) = probe_greeting(&Target::Tcp(a)).await; assert!(ok, "a 220 greeting is ok");
        let (bad, _) = probe_greeting(&Target::Tcp("127.0.0.1:1".into())).await; assert!(!bad, "a closed port is not ok");
        let l2 = tokio::net::TcpListener::bind("127.0.0.1:0").await.unwrap(); let a2 = l2.local_addr().unwrap().to_string();
        tokio::spawn(async move { use tokio::io::AsyncWriteExt; if let Ok((mut s, _)) = l2.accept().await { let _ = s.write_all(b"PONG\0").await; } });
        let (c, _) = probe_clamd(&Target::Tcp(a2)).await; assert!(c, "PONG is ok");
    }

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
