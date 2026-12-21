// ANEXOMAIL POLAR ENGINE maxrhythm.rs (22 Dec 2026, row 11 P8 AW-BILL; his 03:46 word: after 3 months the next period is 6 months, after 6 months it is
// 3 months, "MANDATORY"). Rust + Tokio, own task, no new crate, no line of the older engine changed.
//
// WHY: a Polar subscription renews ITSELF with the same product. A Business Max 3-month subscription left alone would charge 3 months again, which his rule
// forbids. So as soon as SQL E256 lists such a subscription (max_rhythm_cancel_due256: only the two rhythm products, only active, only not done yet) this task
// asks Polar to end it at the end of the paid period: PATCH /v1/subscriptions/{id} {"cancel_at_period_end": true}. The paid period stays complete, nothing is
// taken back, and the customer pays the next period himself (the other one). Business Max monthly and every other plan are never in the list.
// ONCE: the mark (max_rhythm_cancel_mark256) is written only after Polar's own answer says cancel_at_period_end is true (or that it is already ended).
// Database asleep, Polar error or a rate limit: nothing is marked and it is asked again on the next pass; Retry-After is respected.
// SWITCH: ANEXO_MAX_RHYTHM=off. GET /ready/maxrhythm answers numbers only.
use crate::{activate, sweep, AppState};
use axum::{extract::State, response::IntoResponse, Json};
use serde_json::{json, Value};
use std::sync::atomic::{AtomicI64, AtomicU64, Ordering};
use std::sync::Arc;
use std::time::Duration;

const PASS_SECS: u64 = 60;
const PER_PASS: i32 = 20;
static ENDED: AtomicU64 = AtomicU64::new(0);
static POLAR_ERRORS: AtomicU64 = AtomicU64::new(0);
static DB_WAITS: AtomicU64 = AtomicU64::new(0);
static WAITING: AtomicU64 = AtomicU64::new(0);
static LAST_PASS_MS: AtomicI64 = AtomicI64::new(0);

fn now_ms() -> i64 { std::time::SystemTime::now().duration_since(std::time::UNIX_EPOCH).map(|d| d.as_millis() as i64).unwrap_or(0) }
fn on() -> bool { !matches!(std::env::var("ANEXO_MAX_RHYTHM").ok().as_deref(), Some("off") | Some("0") | Some("false")) }

/// A Polar subscription id that may go into a path (the same shape the SQL door uses).
pub fn sub_ok(id: &str) -> bool {
    !id.is_empty() && id.len() <= 64 && id.bytes().all(|b| b.is_ascii_alphanumeric() || b == b'-' || b == b'_')
}

#[derive(Debug, PartialEq, Eq)]
pub enum Verdict { Done, Retry, Slow(u64) }

/// What Polar's answer means. Done only when Polar itself says the subscription ends at the period end (or is over already).
pub fn verdict(status: u16, body: &Value, retry_after: Option<u64>) -> Verdict {
    if (200..300).contains(&status) {
        let ends = body.get("cancel_at_period_end").and_then(|v| v.as_bool()) == Some(true);
        let over = matches!(body.get("status").and_then(|v| v.as_str()), Some("canceled") | Some("revoked"));
        return if ends || over { Verdict::Done } else { Verdict::Retry };
    }
    if status == 429 { return Verdict::Slow(retry_after.unwrap_or(30).clamp(1, 600)); }
    if body.to_string().contains("AlreadyCanceledSubscription") { return Verdict::Done; }
    Verdict::Retry
}

pub async fn run(s: Arc<AppState>) {
    tokio::time::sleep(Duration::from_secs(75)).await;
    loop {
        let wait = if on() && !s.polar_token.is_empty() && sweep::env_base_ok(&activate::polar_env(), &sweep::base_now()) { pass(&s).await } else { 0 };
        tokio::time::sleep(Duration::from_secs(PASS_SECS.max(wait))).await;
    }
}

async fn pass(s: &AppState) -> u64 {
    LAST_PASS_MS.store(now_ms(), Ordering::Relaxed);
    let due: Vec<(String,)> = match sqlx::query_as("select polar_subscription_id from public.max_rhythm_cancel_due256($1)").bind(PER_PASS).fetch_all(&s.db).await {
        Ok(r) => r,
        Err(_) => { DB_WAITS.fetch_add(1, Ordering::Relaxed); return 0; }   // asleep, or E256 not run yet: Polar is asked nothing
    };
    WAITING.store(due.len() as u64, Ordering::Relaxed);
    for (id,) in due {
        if !sub_ok(&id) { continue; }
        let sent = s.http.patch(format!("{}/v1/subscriptions/{id}", sweep::base_now())).bearer_auth(&s.polar_token)
            .json(&json!({ "cancel_at_period_end": true })).send().await;
        let v = match sent {
            Ok(r) => {
                let st = r.status().as_u16();
                let ra = r.headers().get("retry-after").and_then(|h| h.to_str().ok()).and_then(|t| t.trim().parse::<u64>().ok());
                let body = r.json::<Value>().await.unwrap_or(Value::Null);
                verdict(st, &body, ra)
            }
            Err(_) => Verdict::Retry,
        };
        match v {
            Verdict::Done => {
                if sqlx::query_as::<_, (bool,)>("select public.max_rhythm_cancel_mark256($1)").bind(&id).fetch_one(&s.db).await.is_ok() {
                    ENDED.fetch_add(1, Ordering::Relaxed);
                    WAITING.fetch_sub(1, Ordering::Relaxed);
                    tracing::info!("maxrhythm: one Business Max period set to end at its own end");
                }
            }
            Verdict::Slow(secs) => { POLAR_ERRORS.fetch_add(1, Ordering::Relaxed); return secs; }
            Verdict::Retry => { POLAR_ERRORS.fetch_add(1, Ordering::Relaxed); }
        }
    }
    0
}

pub async fn ready(State(s): State<Arc<AppState>>) -> impl IntoResponse {
    let known = ["PLAN_BUSINESS_PREMIUM_MONTHLY", "PLAN_BUSINESS_PREMIUM_YEARLY", "PLAN_BUSINESS_MAX_MONTHLY", "PLAN_BUSINESS_MAX_6MONTH", "PLAN_BUSINESS_MAX_3MONTH"];
    Json(json!({
        "max_rhythm": if on() { "on" } else { "off" },
        "premium_and_max_products": known.iter().filter(|k| s.products.contains_key(**k)).count(),
        "periods_set_to_end": ENDED.load(Ordering::Relaxed),
        "waiting": WAITING.load(Ordering::Relaxed),
        "polar_errors": POLAR_ERRORS.load(Ordering::Relaxed),
        "database_waits": DB_WAITS.load(Ordering::Relaxed),
        "last_pass_ms": LAST_PASS_MS.load(Ordering::Relaxed),
    }))
}

#[cfg(test)]
mod tests {
    use super::*;
    #[test]
    fn done_only_when_polar_says_so() {
        assert_eq!(verdict(200, &json!({ "cancel_at_period_end": true, "status": "active" }), None), Verdict::Done);
        assert_eq!(verdict(200, &json!({ "cancel_at_period_end": false, "status": "active" }), None), Verdict::Retry);
        assert_eq!(verdict(200, &Value::Null, None), Verdict::Retry);
        assert_eq!(verdict(200, &json!({ "status": "canceled" }), None), Verdict::Done);
        assert_eq!(verdict(403, &json!({ "error": "AlreadyCanceledSubscription" }), None), Verdict::Done);
        assert_eq!(verdict(500, &Value::Null, None), Verdict::Retry);
        assert_eq!(verdict(401, &Value::Null, None), Verdict::Retry);
        assert_eq!((verdict(429, &Value::Null, Some(9000)), verdict(429, &Value::Null, None)), (Verdict::Slow(600), Verdict::Slow(30)));
    }
    #[test]
    fn only_a_plain_id_goes_into_a_path() {
        assert!(sub_ok("5463349a-5ac6-4f41-8247-6fcba43b75c7"));
        for bad in ["", "a/b", "../x", "a b", "a?x=1", &"a".repeat(65)] { assert!(!sub_ok(bad), "{bad}"); }
    }
}
