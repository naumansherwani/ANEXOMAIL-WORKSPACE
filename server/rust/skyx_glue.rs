// skyx_glue: sky.weather {zone} -> {kind, degrees, at}. PUBLIC, signed Ed25519 AND ML-DSA-65 like every public door (SIGNED_EXACT_K3P).
// Source: the open forecast data of the Norwegian Meteorological Institute (a public institute; open data, CC BY 4.0, no account, no key, no contract).
// Only this engine asks it: no visitor's address, browser or exact position ever leaves for it, only the coordinates of a city of our own list.
// Its rules are kept: a real name with a contact, answers kept until their time is over, If-Modified-Since, four decimals. LIVE_WEATHER=off stops it.

use crate::{signx_core as sc, skyx_core as c};
use axum::{http::{HeaderMap, StatusCode}, response::IntoResponse};
use serde_json::{json, Value};
use std::{sync::{Mutex, OnceLock}, time::Duration};

type Resp = axum::response::Response;

pub fn public_owns(proc: &str) -> bool { proc == "sky.weather" }
pub fn owns(_proc: &str) -> bool { false }
pub async fn dispatch(_proc: &str, _token: &str, _input: &Value) -> Resp { crate::err(StatusCode::NOT_FOUND, "unknown_proc", "unknown proc").into_response() }

#[derive(Clone, Default)]
struct Kept { kind: &'static str, degrees: i64, at: u64, ask_after: u64, modified: String }

fn shelf() -> &'static Vec<tokio::sync::Mutex<Kept>> {
    static S: OnceLock<Vec<tokio::sync::Mutex<Kept>>> = OnceLock::new();
    S.get_or_init(|| c::ZONES.iter().map(|_| tokio::sync::Mutex::new(Kept::default())).collect())
}
fn now_s() -> u64 { std::time::SystemTime::now().duration_since(std::time::UNIX_EPOCH).map(|d| d.as_secs()).unwrap_or(0) }

fn braked(net: &str) -> bool {
    static W: OnceLock<Mutex<sc::Window>> = OnceLock::new();
    let mut w = W.get_or_init(|| Mutex::new(sc::Window::default())).lock().unwrap_or_else(|p| p.into_inner());
    let ms = now_s() * 1000;
    w.too_many(&format!("net:{net}"), ms, 60_000, c::PER_NET_MINUTE) || w.too_many("all", ms, 60_000, c::ALL_MINUTE)
}

/// The weather of this hour out of the whole forecast: the newest row that has already begun, never a later one.
pub(crate) fn read(v: &Value, now: u64) -> Option<(&'static str, i64)> {
    let rows = v.pointer("/properties/timeseries")?.as_array()?;
    let at = |r: &Value| r["time"].as_str().and_then(c::utc);
    let begun = rows.iter().take(48).filter(|r| at(r).is_some_and(|t| t <= now && now - t < c::TOO_OLD)).last();
    // a forecast made just before the full hour may begin a few minutes from now
    let r = begun.or_else(|| rows.first().filter(|r| at(r).is_some_and(|t| t > now && t - now < 3_700)))?;
    let code = r.pointer("/data/next_1_hours/summary/symbol_code").or_else(|| r.pointer("/data/next_6_hours/summary/symbol_code"))?.as_str()?;
    Some((c::kind(code)?, c::degrees(r.pointer("/data/instant/details/air_temperature")?.as_f64()?)?))
}

fn http() -> Option<&'static reqwest::Client> {
    static H: OnceLock<Option<reqwest::Client>> = OnceLock::new();
    H.get_or_init(|| reqwest::Client::builder().timeout(Duration::from_secs(6)).https_only(true).redirect(reqwest::redirect::Policy::none()).user_agent("anexomail.com/1.0 security@anexomail.com").build().ok()).as_ref()
}
fn when(h: Option<&reqwest::header::HeaderValue>) -> Option<u64> {
    c::http_date(h?.to_str().ok()?)
}

async fn ask(lat: f64, lon: f64, k: &mut Kept) -> Result<(), String> {
    let now = now_s();
    let mut q = http().ok_or("no client")?.get(format!("https://api.met.no/weatherapi/locationforecast/2.0/compact?lat={lat}&lon={lon}"));
    if !k.modified.is_empty() && k.at + c::TOO_OLD > now { q = q.header("if-modified-since", k.modified.as_str()); }
    let mut r = q.send().await.map_err(|e| if e.is_timeout() { "timeout".to_string() } else { "not reached".to_string() })?;
    let next = c::next_ask(now, when(r.headers().get("expires")));
    // nothing newer: the kept weather goes on until it is too old, then the whole answer is asked for
    if r.status() == StatusCode::NOT_MODIFIED { k.ask_after = next; return Ok(()); }
    if !r.status().is_success() { return Err(format!("status {}", r.status().as_u16())); }
    let modified = r.headers().get("last-modified").and_then(|x| x.to_str().ok()).filter(|x| x.len() < 64).unwrap_or("").to_string();
    let mut body: Vec<u8> = Vec::new();
    while let Some(part) = r.chunk().await.map_err(|_| "cut".to_string())? {
        if body.len() + part.len() > 1_000_000 { return Err("too large".into()); }
        body.extend_from_slice(&part);
    }
    let v: Value = serde_json::from_slice(&body).map_err(|_| "not readable".to_string())?;
    let (kind, degrees) = read(&v, now).ok_or("no weather in the answer")?;
    *k = Kept { kind, degrees, at: now, ask_after: next, modified };
    Ok(())
}

pub async fn public(_proc: &str, input: &Value, headers: &HeaderMap) -> Resp {
    let none = |why: &'static str| crate::ok(json!({ "kind": null, "why": why })).into_response();
    let Some((i, lat, lon)) = input.get("zone").and_then(|z| z.as_str()).and_then(c::place) else { return none("place_unknown") };
    let ip = sc::client_ip_from_xff(headers.get("x-forwarded-for").and_then(|v| v.to_str().ok()).unwrap_or(""));
    if braked(&sc::net_key(&ip)) { return crate::err(StatusCode::TOO_MANY_REQUESTS, "too_many_requests", "Please wait a minute.").into_response(); }
    if crate::env_var("LIVE_WEATHER") == "off" { return none("off"); }
    // one question at a time for a city: everybody else of that city waits for the same answer
    let mut k = shelf()[i].lock().await;
    let now = now_s();
    if now >= k.ask_after {
        if let Err(e) = ask(lat, lon, &mut k).await {
            k.ask_after = now + c::PAUSE;
            eprintln!("[skyx] {}: {e}", c::ZONES[i].0);
        }
    }
    if k.kind.is_empty() || k.at + c::TOO_OLD <= now { return none("not_now"); }
    crate::ok(json!({ "kind": k.kind, "degrees": k.degrees, "at": k.at })).into_response()
}

#[cfg(test)]
mod tests {
    use super::*;
    fn row(t: &str, code: &str, d: f64) -> Value { json!({ "time": t, "data": { "instant": { "details": { "air_temperature": d } }, "next_1_hours": { "summary": { "symbol_code": code } } } }) }
    #[test]
    fn skyx_reads_the_hour_of_now() {
        let v = json!({ "properties": { "timeseries": [row("2026-12-31T00:00:00Z", "fog", 9.0), row("2026-12-31T01:00:00Z", "clearsky_night", 14.4), row("2026-12-31T02:00:00Z", "rain", 12.0)] } });
        let at = |h: u64, m: u64| 1_798_675_200 + h * 3600 + m * 60;
        assert_eq!(read(&v, at(1, 5)), Some(("clear", 14)));
        assert_eq!(read(&v, at(0, 59)), Some(("mist", 9)));
        assert_eq!(read(&v, at(40, 0)), None, "an old forecast is never the weather of now");
        for bad in [json!({}), json!({ "properties": { "timeseries": [] } }), json!({ "properties": { "timeseries": [row("2026-12-31T01:00:00Z", "<script>", 14.0)] } }), json!({ "properties": { "timeseries": [row("x", "rain", 14.0)] } })] { assert_eq!(read(&bad, at(1, 5)), None); }
    }
    #[tokio::test]
    async fn skyx_a_foreign_place_asks_nobody() {
        for i in [json!({}), json!({ "zone": 5 }), json!({ "zone": "Mars/Base" }), json!({ "lat": 1, "lon": 2 })] {
            let b = axum::body::to_bytes(public("sky.weather", &i, &HeaderMap::new()).await.into_body(), 9999).await.unwrap();
            assert!(String::from_utf8_lossy(&b).contains("place_unknown"));
        }
    }
    #[test]
    fn skyx_brake_holds_one_network() { assert_eq!((0..60).filter(|_| !braked("203.0.113.88")).count(), c::PER_NET_MINUTE); }
}
