// crmset_glue: the CRM Settings page and the daily bank rate (SQL E293, E294; plan CEN-1 to CEN-6). Rust PRIMARY, Tokio.
// Road: WebTransport primary, HTTP/3 fallback; crm.* answers are signed Ed25519 AND ML-DSA-65 and checked by the Rust WASM kernel in the browser.
//   crm.settings.view   the settings, the currencies and every rate a company uses with where it came from
//   crm.settings.save, crm.money.save, crm.rates.set   only the parts of the page; who may change what is decided in SQL
//   crm.currency.find   a currency by its name, its code or its country
//   clock_loop          asks the European Central Bank once a working day for its published reference rates and keeps client health fresh. CRM_RATES=off stops it
// The bank is asked by this engine only: no company, no person and no amount ever leaves with the question. The rates are for totals, never for an invoice.
use crate::crmset_core as c;
use crate::salesx_glue::{braked, fail, st};
use axum::{http::StatusCode, response::IntoResponse};
use serde_json::{json, Map, Value};
use std::{sync::OnceLock, time::Duration};

type Resp = axum::response::Response;
const BANK: &str = "https://www.ecb.europa.eu/stats/eurofxref/eurofxref-daily.xml";

pub fn owns(p: &str) -> bool { c::owns_name(p) }
fn wrong() -> Resp { fail(StatusCode::BAD_REQUEST, "bad_request", "Something in this request has the wrong form.") }
fn missing(e: &str) -> bool { e.contains("PGRST202") || e.contains("Could not find the function") }

/// One database door; its refusal in our own words, never in the words of the database.
async fn ask(func: &str, body: Value) -> Result<Value, Resp> {
    match crate::sb_rpc(func, body).await {
        Ok(v) if v["ok"] == json!(true) => Ok(v),
        Ok(v) => {
            let why = st(&v, "error");
            let (s, w) = c::refusal(why).unwrap_or_else(|| crate::salesx_core::refusal(why));
            let code: String = why.chars().filter(|x| x.is_ascii_lowercase() || *x == '_').take(60).collect();
            Err(fail(StatusCode::from_u16(s).unwrap_or(StatusCode::BAD_REQUEST), if code.is_empty() { "refused" } else { &code }, w))
        }
        Err(e) if missing(&e) => Err(fail(StatusCode::SERVICE_UNAVAILABLE, "not_ready", "This part is not ready yet. Please try again in a few minutes.")),
        Err(e) if e.contains("\"code\":\"22") || e.contains("\"code\":\"23") => Err(wrong()),
        Err(e) => { eprintln!("[crmset] {func}: {}", e.chars().take(200).collect::<String>()); Err(fail(StatusCode::BAD_GATEWAY, "not_answered", "This could not be done right now. Please try again.")) }
    }
}

pub async fn dispatch(proc: &str, token: &str, input: &Value) -> Resp {
    let me = match crate::mail_identity(token, st(input, "org_id")).await {
        Ok(m) => m,
        Err((s, code, _)) if s == StatusCode::UNAUTHORIZED => return fail(s, code, "unauthorized"),
        Err((s, code, _)) => return fail(s, code, "No company is linked to this account yet."),
    };
    let text = input.to_string();
    if text.len() > 100_000 { return fail(StatusCode::PAYLOAD_TOO_LARGE, "too_long", "This is too long."); }
    if text.contains("\\u0000") { return wrong(); }
    if braked(&format!("crmset:{}", me.id), if c::writes(proc) { 60 } else { 300 }, 300) { return fail(StatusCode::TOO_MANY_REQUESTS, "please_wait", "Please wait a little and try again."); }
    match own(proc, &me.id, input).await { Ok(v) => crate::ok(v).into_response(), Err(r) => r }
}

async fn own(proc: &str, uid: &str, input: &Value) -> Result<Value, Resp> {
    if c::writes(proc) {
        let mut p: Map<String, Value> = input.as_object().cloned().ok_or_else(wrong)?;
        p.remove("org_id");
        if p.is_empty() || p.keys().any(|k| !c::parts(proc).contains(&k.as_str())) { return Err(wrong()); }
        let func = match proc { "crm.settings.save" => "crm_settings_save294", "crm.money.save" => "crm_money293", _ => "crm_fx_set293" };
        return ask(func, json!({ "p_user": uid, "p": p })).await;
    }
    if proc == "crm.currency.find" {
        let of = |k: &str, n: usize| crate::salesx_core::clean(st(input, k), n);
        return ask("crm_currency_find293", json!({ "p_q": of("q", 40), "p_country": of("country", 2) })).await;
    }
    let (s, r, m) = tokio::join!(
        ask("crm_settings_view294", json!({ "p_user": uid })),
        ask("crm_rate_view294", json!({ "p_user": uid })),
        ask("crm_money293", json!({ "p_user": uid, "p": {} })),
    );
    let (mut s, r, m) = (s?, r?, m?);
    s["rates"] = r;
    // the bank details stand on this page only for the owner and the admins; a seller sees them on the invoice he writes
    if m["may_change_currency"] == json!(true) { s["bank_words"] = m["bank_words"].clone(); }
    Ok(s)
}

/* ---- the bank rate, once a working day */
fn http() -> Option<&'static reqwest::Client> {
    static H: OnceLock<Option<reqwest::Client>> = OnceLock::new();
    H.get_or_init(|| reqwest::Client::builder().timeout(Duration::from_secs(8)).https_only(true).redirect(reqwest::redirect::Policy::none()).user_agent("anexomail.com/1.0 security@anexomail.com").build().ok()).as_ref()
}
async fn bank() -> Result<Value, String> {
    let mut r = http().ok_or("no client")?.get(BANK).send().await.map_err(|e| if e.is_timeout() { "timeout".to_string() } else { "not reached".to_string() })?;
    if !r.status().is_success() { return Err(format!("status {}", r.status().as_u16())); }
    let mut b: Vec<u8> = vec![];
    while let Some(part) = r.chunk().await.map_err(|_| "cut".to_string())? {
        if b.len() + part.len() > 200_000 { return Err("too large".into()); }
        b.extend_from_slice(&part);
    }
    let (day, rates) = c::bank_day(std::str::from_utf8(&b).map_err(|_| "not readable".to_string())?)?;
    Ok(json!({ "day": day, "per_eur": rates.into_iter().map(|(k, v)| (k, json!(v))).collect::<Map<String, Value>>() }))
}
/// One round: asks the database if a new day is due, brings it, and says so in the log once. true = a day was stored.
async fn rate_round() -> Result<bool, String> {
    let d = crate::sb_rpc("crm_rates_due294", json!({})).await?;
    if d["ask"] != json!(true) { return Ok(false); }
    let p = match bank().await { Ok(p) => p, Err(why) => { eprintln!("[crmset] the bank rate did not come: {why}"); json!({ "failed": why }) } };
    let v = crate::sb_rpc("crm_rates_store294", json!({ "p": p })).await?;
    if v["ok"] != json!(true) {
        // a file the database does not accept counts as a failed question, so the pause grows and it is not asked every round
        let why = st(&v, "error").to_string();
        eprintln!("[crmset] the bank rate was not taken: {why}");
        crate::sb_rpc("crm_rates_store294", json!({ "p": { "failed": why } })).await?;
        return Ok(false);
    }
    if v["stored"] == json!(true) { eprintln!("[crmset] bank rates of {} stored: {} currencies", st(&v, "day"), v["how_many"]); }
    Ok(v["stored"] == json!(true))
}
pub async fn clock_loop() {
    let off = std::env::var("CRM_RATES").map(|v| v == "off").unwrap_or(false);
    if off { eprintln!("[crmset] the daily bank rate is OFF by CRM_RATES"); }
    tokio::time::sleep(Duration::from_secs(40)).await;
    let mut t = tokio::time::interval(Duration::from_secs(900));
    t.set_missed_tick_behavior(tokio::time::MissedTickBehavior::Delay);
    let mut told = false;
    loop {
        t.tick().await;
        let a = if off { Ok(false) } else { rate_round().await };
        let b = crate::sb_rpc("crm_health_store294", json!({ "p_many": 25 })).await;
        match a.map(|_| ()).and(b.map(|_| ())) {
            Ok(()) => told = false,
            Err(e) => if !told { eprintln!("[crmset] a round failed (SQL E294 installed?): {}", e.chars().take(160).collect::<String>()); told = true; }
        }
    }
}
