// ============================================================================
// ANEXOMAIL POLAR ENGINE: P3 "HAMARA POOCHNA ASAL SACH HAI" (asking Polar is the truth)
// (row 11, phase P8 AW-BILL, sub-phase P3; his 20 Dec 2026 word: "P3 SHURU KERO ADVANCE CODES";
//  his decisions D2 (expired = abandoned, rows kept) and D3 (the sweep every 60 s);
//  G9 (under Polar's 500 a minute, Retry-After obeyed, young checkouts every 60 s, old hourly))
//
// Polar's signed payment message is only a hint: it may come late, twice, out of order, or
// never. P3 asks Polar itself, from inside the same pm2 program, and nothing else changes:
//
//   * CHECKOUTS: every open billing intent that has a Polar checkout is asked
//     GET /v1/checkouts/<id>: a checkout younger than 24 hours every 60 s, an older one hourly.
//       - expired  -> billing_paid_abandon250(intent, 'expired', true): the intent becomes
//                     abandoned, the row is KEPT, one chain line (D2). Nothing is deleted.
//       - succeeded-> Polar's own order of that checkout is read (GET /v1/orders/?checkout_id=)
//                     and goes through the SAME activation door as P1 with the G5 marker
//                     recovered_via_poll: the account switches on even if the message never came.
//       - open, confirmed, failed -> nothing (counted).
//   * ORDERS: every 15 minutes the orders of the last 3 days are read page by page (100 a
//     page, up to 20 pages, so far more than the old 100): this catches the one-time purchases
//     (Move-In, Priority Support) that the old 15 minute check (subscriptions only) never saw.
//     Only an order that belongs to a checkout or carries our intent id is a candidate
//     (renewals stay with the existing subscription check); an order already known to E250 is
//     not asked again.
//   * ONCE ONLY: E250 binds an order once; the poll uses its own message id (poll:order:<id>),
//     so when Polar's real message arrives later it is a duplicate, never a second switch-on.
//     An order the poll has finished with (switched on, stuck for review, refused) is written
//     as a note (SHA-256 of the order id, never the id) in wal/sweep_seen, so a stuck order does
//     not open a new alert every 15 minutes. A database that sleeps writes no note: tried again.
//   * A paid order switched on by asking (Polar's message had not come) opens ONE alert
//     polar_message_missing, because Polar stops delivering to an address after 10 failures.
//   * BUDGET: at most 120 Polar calls in a minute (a quarter of Polar's 500); a 429 answer
//     stops the pass and waits Polar's Retry-After (capped at 10 minutes).
//   * An orders pass cut short (database asleep, 429) is not counted, so the next pass retries.
//   * P8: while activation is off or the journal is closed, the sweep asks nothing.
//   * Nothing is printed or stored in clear: no token, checkout id, order id, amount or email.
//   * GET /ready/sweep: numbers only; 503 when the sweep is late.
//
// No line of the existing engine changes: main.rs only gains a mod line, one spawn line and
// one route (/ready/sweep). Tokio, its own task; nothing in Polar's answer path waits for it.
// ============================================================================
use crate::activate::{self, Step};
use crate::{now_ms, AppState, Envelope};
use axum::{extract::State, http::StatusCode, response::IntoResponse, Json};
use serde_json::{json, Value};
use std::path::{Path, PathBuf};
use std::sync::atomic::{AtomicI64, AtomicU64, Ordering};
use std::sync::Arc;
use std::time::Duration;

/// A checkout younger than this is asked every pass (D3: 60 s).
pub const YOUNG_MS: i64 = 24 * 3600 * 1000;
/// An older open checkout is asked once an hour (G9).
pub const OLD_GAP_MS: i64 = 3600 * 1000;
/// The orders of this many days are read every orders pass.
pub const ORDER_DAYS: i64 = 3;
/// Orders pass every 15 minutes.
pub const ORDERS_EVERY_MS: i64 = 15 * 60 * 1000;
/// At most this many Polar calls in one minute (Polar allows 500 in production).
pub const BUDGET_PER_MIN: u32 = 120;
/// Never more than 20 pages of 100 orders in one orders pass.
pub const MAX_ORDER_PAGES: u32 = 20;
/// A Retry-After longer than this is capped.
pub const MAX_BACKOFF_SECS: u64 = 600;
/// The first pass runs this long after the engine starts.
const FIRST_PASS_SECS: u64 = 90;

static PASSES: AtomicU64 = AtomicU64::new(0);
static ASKED: AtomicU64 = AtomicU64::new(0);
static ABANDONED: AtomicU64 = AtomicU64::new(0);
static PAID_FOUND: AtomicU64 = AtomicU64::new(0);
static SWITCHED_ON: AtomicU64 = AtomicU64::new(0);
static STUCK: AtomicU64 = AtomicU64::new(0);
static DUPLICATE: AtomicU64 = AtomicU64::new(0);
static STILL_OPEN: AtomicU64 = AtomicU64::new(0);
static ORDERS_SEEN: AtomicU64 = AtomicU64::new(0);
static ORDERS_HANDLED: AtomicU64 = AtomicU64::new(0);
static RATE_LIMITED: AtomicU64 = AtomicU64::new(0);
static POLAR_ERRORS: AtomicU64 = AtomicU64::new(0);
static DB_WAITS: AtomicU64 = AtomicU64::new(0);
static NOT_FOUND: AtomicU64 = AtomicU64::new(0);
static OPEN_INTENTS: AtomicU64 = AtomicU64::new(0);
static LAST_PASS_MS: AtomicI64 = AtomicI64::new(0);
static LAST_ORDERS_MS: AtomicI64 = AtomicI64::new(0);
static START_MS: AtomicI64 = AtomicI64::new(0);
static PAUSED_UNTIL_MS: AtomicI64 = AtomicI64::new(0);
static NOT_SETTLED: AtomicU64 = AtomicU64::new(0);
static STUCK_RETRIED: AtomicU64 = AtomicU64::new(0);

// ---------------------------------------------------------------------------
// PURE RULES (tested)
// ---------------------------------------------------------------------------

/// Is this checkout to be asked now? Young every pass, old once an hour.
pub fn checkout_due(age_ms: i64, last_asked_ms: Option<i64>, now: i64) -> bool {
    match last_asked_ms {
        None => true,
        Some(last) if age_ms < YOUNG_MS => now - last >= 50_000,
        Some(last) => now - last >= OLD_GAP_MS,
    }
}

/// What Polar's checkout status means for us.
#[derive(Debug, PartialEq)]
pub enum CheckoutAct {
    Abandon,
    FindOrder,
    Nothing,
}

pub fn checkout_act(status: &str) -> CheckoutAct {
    match status {
        "expired" => CheckoutAct::Abandon,
        "succeeded" => CheckoutAct::FindOrder,
        _ => CheckoutAct::Nothing,
    }
}

/// Only an order that is ours (from a checkout, or carrying our intent id) is a candidate;
/// renewals stay with the existing subscription check. Unpaid orders are never candidates.
pub fn order_candidate(order: &Value) -> bool {
    if order.get("paid").and_then(Value::as_bool) == Some(false) {
        return false;
    }
    let status = order.get("status").and_then(Value::as_str).unwrap_or("");
    // his 20 Dec word: NO REFUND IS OFFERED; a refunded or part refunded order is never taken by the poll
    if !matches!(status, "paid" | "") {
        return false;
    }
    let has_checkout = order.get("checkout_id").and_then(Value::as_str).is_some_and(|c| !c.trim().is_empty());
    let meta = &order["metadata"];
    let has_intent = meta.get("anexomail_intent_id").and_then(Value::as_str).is_some_and(|c| !c.trim().is_empty());
    has_checkout || has_intent
}

/// A Polar id is used only in a path or a query when it has the plain id shape.
pub fn id_safe(x: &str) -> bool {
    let b = x.as_bytes();
    !b.is_empty() && b.len() <= 80 && b.iter().all(|c| c.is_ascii_alphanumeric() || *c == b'-' || *c == b'_')
}

/// The Polar address the sweep is allowed to talk to (env POLAR_API_BASE, for the sandbox and tests).
pub fn base_ok(b: &str) -> bool {
    b == "https://api.polar.sh" || b == "https://sandbox-api.polar.sh" || b.starts_with("http://127.0.0.1:")
}

/// Seconds to wait after a 429: Polar's Retry-After, at least 1, at most 10 minutes.
pub fn backoff_secs(retry_after: Option<&str>) -> u64 {
    retry_after.and_then(|v| v.trim().parse::<u64>().ok()).unwrap_or(60).clamp(1, MAX_BACKOFF_SECS)
}

/// The budget: may one more call be made in this minute?
pub fn budget_left(used: u32) -> bool {
    used < BUDGET_PER_MIN
}

/// The synthetic message of a polled order (its own id: poll:order:<id>).
pub fn poll_envelope(order: &Value) -> Option<Envelope> {
    let id = order.get("id").and_then(Value::as_str).filter(|x| id_safe(x))?;
    Some(Envelope {
        event_id: format!("poll:order:{id}"),
        event_type: "order.paid".into(),
        payload: json!({ "type": "order.paid", "data": order, "source": "sweep" }),
        received_ms: now_ms(),
        attempts: 0,
        next_try_secs: 0,
        last_error: None,
    })
}

/// Is the sweep fresh? Late = more than 10 minutes without a pass after the first one was due.
pub fn is_fresh(last: i64, start: i64, now: i64) -> bool {
    if last > 0 {
        return now - last < 600_000;
    }
    start > 0 && now - start < (FIRST_PASS_SECS as i64 * 1000) + 600_000
}

/// What an activation outcome counts as, and whether the order is finished for the poll.
pub fn outcome_finishes(outcome: &str) -> bool {
    matches!(outcome, "switched_on" | "stuck" | "duplicate" | "refused" | "refused_by_e250" | "not_billing" | "journaled")
}

/// AUDIT (G5, G9): Polar's own message gets this long to arrive before the poll takes a paid
/// order; without it the poll could win a race of a few seconds and open a false
/// polar_message_missing alert on a healthy payment.
pub const SETTLE_MS: i64 = 180_000;
/// AUDIT (G2): a stuck order is tried again by the poll after a day, so a corrected intent
/// switches on without a person replaying it (E250 keeps a stuck order unbound for this).
pub const STUCK_RETRY_MS: i64 = 24 * 3600 * 1000;

/// Seconds since 1970 of "YYYY-MM-DDTHH:MM:SS..." (UTC); None when the text has another shape.
pub fn iso_to_secs(x: &str) -> Option<i64> {
    let b = x.as_bytes();
    if b.len() < 19 || b[4] != b'-' || b[7] != b'-' || (b[10] != b'T' && b[10] != b' ') || b[13] != b':' || b[16] != b':' {
        return None;
    }
    let n = |a: usize, z: usize| x.get(a..z)?.parse::<i64>().ok();
    let (y, mo, d, h, mi, s) = (n(0, 4)?, n(5, 7)?, n(8, 10)?, n(11, 13)?, n(14, 16)?, n(17, 19)?);
    if !(1..=12).contains(&mo) || !(1..=31).contains(&d) || h > 23 || mi > 59 || s > 60 {
        return None;
    }
    // Howard Hinnant's days_from_civil
    let y2 = if mo <= 2 { y - 1 } else { y };
    let era = y2.div_euclid(400);
    let yoe = y2 - era * 400;
    let doy = (153 * (if mo > 2 { mo - 3 } else { mo + 9 }) + 2) / 5 + d - 1;
    let doe = yoe * 365 + yoe / 4 - yoe / 100 + doy;
    Some((era * 146_097 + doe - 719_468) * 86_400 + h * 3600 + mi * 60 + s)
}

/// May the poll take this paid order now? Only after Polar's own message had SETTLE_MS to
/// arrive. An order without a readable time is taken (never blocked on a guess).
pub fn order_settled(created_at: Option<&str>, now: i64) -> bool {
    match created_at.and_then(iso_to_secs) {
        Some(s) => now - s * 1000 >= SETTLE_MS,
        None => true,
    }
}

/// Does a note still keep the poll away from its order? A stuck note only for a day.
pub fn note_blocks(outcome: &str, age_ms: i64) -> bool {
    if outcome.trim() == "stuck" {
        return age_ms < STUCK_RETRY_MS;
    }
    true
}

/// AUDIT (G10): the engine's Polar environment and the Polar address must be the same world;
/// live never asks the sandbox and the sandbox never asks live (127.0.0.1 is the test stand-in).
pub fn env_base_ok(env: &str, base: &str) -> bool {
    if base.starts_with("http://127.0.0.1:") {
        return true;
    }
    match env {
        "live" | "production" => base == "https://api.polar.sh",
        "sandbox" => base == "https://sandbox-api.polar.sh",
        _ => false,
    }
}

pub(crate) fn base_now() -> String {
    std::env::var("POLAR_API_BASE").ok().map(|b| b.trim_end_matches('/').to_string()).filter(|b| base_ok(b)).unwrap_or_else(|| "https://api.polar.sh".into())
}

// ---------------------------------------------------------------------------
// NOTES (an order the poll is finished with), SHA-256 of the id only
// ---------------------------------------------------------------------------
fn seen_dir(s: &AppState) -> PathBuf {
    s.wal.root.join("sweep_seen")
}

fn seen_path(s: &AppState, order_id: &str) -> PathBuf {
    seen_dir(s).join(crate::journal::sha256_hex(order_id.as_bytes()))
}

fn mark_seen(p: &Path, outcome: &str) {
    use std::io::Write;
    let tmp = p.with_extension("tmp");
    if let Ok(mut f) = std::fs::File::create(&tmp) {
        let _ = f.write_all(outcome.as_bytes());
        let _ = f.sync_all();
        let _ = std::fs::rename(&tmp, p);
    }
}

// ---------------------------------------------------------------------------
// POLAR CALLS (budgeted, 429 obeyed)
// ---------------------------------------------------------------------------
struct Caller {
    base: String,
    used: u32,
    minute_start: i64,
    stopped: bool,
}

enum Got {
    Ok(Value),
    NotFound,
    Stop,
    Error,
}

impl Caller {
    fn new() -> Self {
        Self { base: base_now(), used: 0, minute_start: now_ms(), stopped: false }
    }

    async fn get(&mut self, s: &AppState, path_and_query: &str) -> Got {
        if self.stopped {
            return Got::Stop;
        }
        let now = now_ms();
        if now - self.minute_start >= 60_000 {
            self.minute_start = now;
            self.used = 0;
        }
        if !budget_left(self.used) {
            // the minute is spent: wait for the next one rather than going over the budget
            let wait = 60_000 - (now - self.minute_start);
            tokio::time::sleep(Duration::from_millis(wait.max(0) as u64)).await;
            self.minute_start = now_ms();
            self.used = 0;
        }
        self.used += 1;
        let url = format!("{}/v1/{}", self.base, path_and_query);
        let r = s.http.get(&url).bearer_auth(&s.polar_token).timeout(Duration::from_secs(20)).send().await;
        match r {
            Ok(resp) if resp.status().as_u16() == 429 => {
                RATE_LIMITED.fetch_add(1, Ordering::Relaxed);
                let ra = resp.headers().get("retry-after").and_then(|v| v.to_str().ok()).map(String::from);
                let secs = backoff_secs(ra.as_deref());
                PAUSED_UNTIL_MS.store(now_ms() + secs as i64 * 1000, Ordering::Relaxed);
                self.stopped = true;
                tracing::warn!("sweep: Polar asked to slow down; waiting {secs} s");
                Got::Stop
            }
            Ok(resp) if resp.status().as_u16() == 404 => Got::NotFound,
            Ok(resp) if resp.status().is_success() => match resp.json::<Value>().await {
                Ok(v) => Got::Ok(v),
                Err(_) => {
                    POLAR_ERRORS.fetch_add(1, Ordering::Relaxed);
                    Got::Error
                }
            },
            Ok(resp) => {
                POLAR_ERRORS.fetch_add(1, Ordering::Relaxed);
                if resp.status().as_u16() == 401 || resp.status().as_u16() == 403 {
                    self.stopped = true; // a bad token: stop this pass, nothing to gain by asking more
                    tracing::warn!("sweep: Polar refused the token ({}); this pass stops", resp.status().as_u16());
                    return Got::Stop;
                }
                Got::Error
            }
            Err(_) => {
                POLAR_ERRORS.fetch_add(1, Ordering::Relaxed);
                Got::Error
            }
        }
    }
}

// ---------------------------------------------------------------------------
// THE TASK
// ---------------------------------------------------------------------------
pub async fn run(s: Arc<AppState>) {
    let _ = std::fs::create_dir_all(seen_dir(&s));
    let every: u64 = std::env::var("SWEEP_EVERY_SECS").ok().and_then(|v| v.parse().ok()).filter(|v| *v >= 30).unwrap_or(60);
    let first: u64 = std::env::var("SWEEP_FIRST_SECS").ok().and_then(|v| v.parse().ok()).filter(|v| *v >= 1).unwrap_or(FIRST_PASS_SECS);
    START_MS.store(now_ms(), Ordering::Relaxed);
    tokio::time::sleep(Duration::from_secs(first)).await;
    let mut asked: std::collections::HashMap<String, i64> = std::collections::HashMap::new();
    loop {
        pass(&s, &mut asked).await;
        tokio::time::sleep(Duration::from_secs(every)).await;
    }
}

pub(crate) async fn pass(s: &AppState, asked: &mut std::collections::HashMap<String, i64>) {
    let now = now_ms();
    LAST_PASS_MS.store(now, Ordering::Relaxed);
    PASSES.fetch_add(1, Ordering::Relaxed);
    if !activate::can_activate() || s.polar_token.is_empty() || now < PAUSED_UNTIL_MS.load(Ordering::Relaxed) {
        return;
    }
    if !env_base_ok(&activate::polar_env(), &base_now()) {
        return; // G10: sandbox and live are never mixed; /ready/sweep says env_mismatch
    }
    let mut c = Caller::new();
    // a sleeping database skips the orders pass too (nothing could be written anyway)
    let db_ok = checkouts(s, &mut c, asked, now).await;
    let prev = LAST_ORDERS_MS.load(Ordering::Relaxed);
    if db_ok && !c.stopped && orders_due(prev, now) {
        LAST_ORDERS_MS.store(now, Ordering::Relaxed);
        if !orders(s, &mut c).await {
            // LOOPHOLE CLOSED (review): an orders pass cut short by a sleeping database or a
            // 429 is not counted as done, so the next pass tries again instead of 15 min later
            LAST_ORDERS_MS.store(prev, Ordering::Relaxed);
        }
    }
}

/// Is an orders pass due? (prev = the last COMPLETE orders pass)
pub fn orders_due(prev: i64, now: i64) -> bool {
    now - prev >= ORDERS_EVERY_MS
}

/// Returns false when the database sleeps.
async fn checkouts(s: &AppState, c: &mut Caller, asked: &mut std::collections::HashMap<String, i64>, now: i64) -> bool {
    let rows = sqlx::query_as::<_, (String, String, i64)>(
        "select i.id::text, i.polar_checkout_id, (extract(epoch from (now() - i.created_at)) * 1000)::bigint
           from public.billing_intents i
          where i.state = 'open' and i.polar_checkout_id is not null
          order by i.created_at desc limit 500",
    )
    .fetch_all(&s.db)
    .await;
    let rows = match rows {
        Ok(r) => r,
        Err(_) => {
            DB_WAITS.fetch_add(1, Ordering::Relaxed);
            return false;
        }
    };
    OPEN_INTENTS.store(rows.len() as u64, Ordering::Relaxed);
    let live: std::collections::HashSet<&str> = rows.iter().map(|r| r.0.as_str()).collect();
    asked.retain(|k, _| live.contains(k.as_str())); // forget intents that are no longer open
    for (intent, checkout, age) in &rows {
        if !id_safe(checkout) || !checkout_due(*age, asked.get(intent).copied(), now) {
            continue;
        }
        let got = c.get(s, &format!("checkouts/{checkout}")).await;
        // LOOPHOLE CLOSED (audit): only a real answer counts as asked; a Polar error or a stop
        // used to mark an old checkout as asked and it then waited a whole hour
        if matches!(got, Got::Ok(_) | Got::NotFound) {
            asked.insert(intent.clone(), now_ms());
        }
        let v = match got {
            Got::Ok(v) => v,
            Got::Stop => return true,
            Got::NotFound => {
                NOT_FOUND.fetch_add(1, Ordering::Relaxed);
                continue;
            }
            Got::Error => continue,
        };
        ASKED.fetch_add(1, Ordering::Relaxed);
        let status = v.get("status").and_then(Value::as_str).unwrap_or("");
        match checkout_act(status) {
            CheckoutAct::Nothing => {
                STILL_OPEN.fetch_add(1, Ordering::Relaxed);
            }
            CheckoutAct::Abandon => {
                let r = sqlx::query_scalar::<_, Value>("select public.billing_paid_abandon250($1::uuid, 'expired', true)")
                    .bind(intent)
                    .fetch_one(&s.db)
                    .await;
                match r {
                    Ok(v) if v["state"].as_str() == Some("abandoned") => {
                        ABANDONED.fetch_add(1, Ordering::Relaxed);
                        asked.remove(intent);
                    }
                    Ok(_) => {}
                    Err(_) => {
                        DB_WAITS.fetch_add(1, Ordering::Relaxed);
                        return false;
                    }
                }
            }
            CheckoutAct::FindOrder => {
                let got = c.get(s, &format!("orders/?checkout_id={checkout}&limit=10")).await;
                let list = match got {
                    Got::Ok(v) => v.get("items").and_then(Value::as_array).cloned().unwrap_or_default(),
                    Got::Stop => return true,
                    _ => continue,
                };
                PAID_FOUND.fetch_add(1, Ordering::Relaxed);
                for order in list.iter().filter(|o| order_candidate(o)) {
                    if !handle_order(s, order).await {
                        return false; // the database sleeps: stop, the next pass asks again
                    }
                }
            }
        }
    }
    true
}

/// Returns true only when the pass ran to its end.
async fn orders(s: &AppState, c: &mut Caller) -> bool {
    let after = chrono_days_ago(ORDER_DAYS);
    for page in 1..=MAX_ORDER_PAGES {
        let got = c.get(s, &format!("orders/?limit=100&page={page}&sorting=-created_at&created_after={after}")).await;
        let v = match got {
            Got::Ok(v) => v,
            _ => return false,
        };
        let items = v.get("items").and_then(Value::as_array).cloned().unwrap_or_default();
        ORDERS_SEEN.fetch_add(items.len() as u64, Ordering::Relaxed);
        let ours: Vec<&Value> = items.iter().filter(|o| order_candidate(o)).collect();
        let ids: Vec<String> = ours.iter().filter_map(|o| o.get("id").and_then(Value::as_str)).filter(|x| id_safe(x)).map(String::from).collect();
        let known: Vec<String> = if ids.is_empty() {
            Vec::new()
        } else {
            match sqlx::query_scalar::<_, String>("select distinct e.order_id from public.billing_paid_events250 e where e.order_id = any($1)")
                .bind(&ids)
                .fetch_all(&s.db)
                .await
            {
                Ok(k) => k,
                Err(_) => {
                    DB_WAITS.fetch_add(1, Ordering::Relaxed);
                    return false;
                }
            }
        };
        for order in ours {
            let id = order.get("id").and_then(Value::as_str).unwrap_or("");
            if known.iter().any(|k| k == id) {
                continue;
            }
            if !handle_order(s, order).await {
                return false;
            }
        }
        let max_page = v.pointer("/pagination/max_page").and_then(Value::as_u64).unwrap_or(1);
        if items.len() < 100 || u64::from(page) >= max_page {
            return true;
        }
    }
    true
}

/// One polled order through the SAME activation door as P1 (marker recovered_via_poll).
/// Returns false when the database sleeps (the pass stops, nothing is noted).
async fn handle_order(s: &AppState, order: &Value) -> bool {
    let Some(env) = poll_envelope(order) else { return true };
    let id = order.get("id").and_then(Value::as_str).unwrap_or("");
    if !order_settled(order.get("created_at").and_then(Value::as_str), now_ms()) {
        NOT_SETTLED.fetch_add(1, Ordering::Relaxed);
        return true; // Polar's own message still has its time; the next pass looks again
    }
    let note = seen_path(s, id);
    if let Ok(meta) = std::fs::metadata(&note) {
        let age = meta.modified().ok().and_then(|m| m.elapsed().ok()).map(|d| d.as_millis() as i64).unwrap_or(0);
        let what = std::fs::read_to_string(&note).unwrap_or_default();
        if note_blocks(&what, age) {
            return true;
        }
        STUCK_RETRIED.fetch_add(1, Ordering::Relaxed);
    }
    match activate::handle_marked(s, &env, "recovered_via_poll").await {
        Step::Wait => {
            DB_WAITS.fetch_add(1, Ordering::Relaxed);
            false
        }
        Step::Done(outcome) => {
            ORDERS_HANDLED.fetch_add(1, Ordering::Relaxed);
            if outcome == "switched_on" {
                // Polar's own message had not switched this account on: the owner is told once,
                // because it can mean Polar stopped delivering to our address (after 10 failures).
                let _ = sqlx::query(
                    "insert into public.payment_alerts (severity, kind, polar_event_id, message)
                     values ('high', 'polar_message_missing', $1, 'A paid order was found by asking Polar and switched on; Polar''s own message had not arrived. Check that Polar still delivers to our address.')",
                )
                .bind(&env.event_id)
                .execute(&s.db)
                .await;
            }
            match outcome {
                "switched_on" => SWITCHED_ON.fetch_add(1, Ordering::Relaxed),
                "stuck" => STUCK.fetch_add(1, Ordering::Relaxed),
                "duplicate" => DUPLICATE.fetch_add(1, Ordering::Relaxed),
                _ => 0,
            };
            if outcome_finishes(outcome) {
                mark_seen(&note, outcome);
            }
            true
        }
    }
}

/// "YYYY-MM-DDTHH:MM:SSZ" of now minus n days (std only, UTC, civil-from-days).
pub fn chrono_days_ago(n: i64) -> String {
    let secs = now_ms() / 1000 - n * 86_400;
    iso_utc(secs)
}

pub fn iso_utc(secs: i64) -> String {
    let days = secs.div_euclid(86_400);
    let rem = secs.rem_euclid(86_400);
    let (h, m, s) = (rem / 3600, (rem % 3600) / 60, rem % 60);
    // Howard Hinnant's civil_from_days
    let z = days + 719_468;
    let era = z.div_euclid(146_097);
    let doe = z - era * 146_097;
    let yoe = (doe - doe / 1460 + doe / 36_524 - doe / 146_096) / 365;
    let y = yoe + era * 400;
    let doy = doe - (365 * yoe + yoe / 4 - yoe / 100);
    let mp = (5 * doy + 2) / 153;
    let d = doy - (153 * mp + 2) / 5 + 1;
    let mo = if mp < 10 { mp + 3 } else { mp - 9 };
    let y = if mo <= 2 { y + 1 } else { y };
    format!("{y:04}-{mo:02}-{d:02}T{h:02}:{m:02}:{s:02}Z")
}

// ---------------------------------------------------------------------------
// READINESS (numbers only)
// ---------------------------------------------------------------------------
pub async fn ready(State(s): State<Arc<AppState>>) -> impl IntoResponse {
    let now = now_ms();
    let fresh = is_fresh(LAST_PASS_MS.load(Ordering::Relaxed), START_MS.load(Ordering::Relaxed), now);
    let code = if fresh { StatusCode::OK } else { StatusCode::SERVICE_UNAVAILABLE };
    let body = json!({
        "sweep": if !activate::can_activate() { "off" } else if s.polar_token.is_empty() { "no_token" } else if !env_base_ok(&activate::polar_env(), &base_now()) { "env_mismatch" } else { "on" },
        "waiting_for_polar_message": NOT_SETTLED.load(Ordering::Relaxed),
        "stuck_tried_again": STUCK_RETRIED.load(Ordering::Relaxed),
        "fresh": fresh,
        "passes": PASSES.load(Ordering::Relaxed),
        "open_intents": OPEN_INTENTS.load(Ordering::Relaxed),
        "checkouts_asked": ASKED.load(Ordering::Relaxed),
        "still_open": STILL_OPEN.load(Ordering::Relaxed),
        "expired_abandoned": ABANDONED.load(Ordering::Relaxed),
        "paid_found": PAID_FOUND.load(Ordering::Relaxed),
        "switched_on_via_poll": SWITCHED_ON.load(Ordering::Relaxed),
        "stuck_for_review": STUCK.load(Ordering::Relaxed),
        "already_known": DUPLICATE.load(Ordering::Relaxed),
        "orders_seen": ORDERS_SEEN.load(Ordering::Relaxed),
        "orders_handled": ORDERS_HANDLED.load(Ordering::Relaxed),
        "rate_limited": RATE_LIMITED.load(Ordering::Relaxed),
        "polar_errors": POLAR_ERRORS.load(Ordering::Relaxed),
        "checkout_not_found": NOT_FOUND.load(Ordering::Relaxed),
        "database_waits": DB_WAITS.load(Ordering::Relaxed),
        "last_pass_ms": LAST_PASS_MS.load(Ordering::Relaxed),
        "last_orders_ms": LAST_ORDERS_MS.load(Ordering::Relaxed),
        "budget_per_min": BUDGET_PER_MIN,
    });
    (code, Json(body))
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn young_every_pass_old_hourly() {
        let now = 10_000_000_000;
        assert!(checkout_due(1000, None, now));
        assert!(checkout_due(3600_000, Some(now - 60_000), now));
        assert!(!checkout_due(3600_000, Some(now - 10_000), now));
        assert!(!checkout_due(YOUNG_MS + 1, Some(now - 60_000), now));
        assert!(checkout_due(YOUNG_MS + 1, Some(now - OLD_GAP_MS), now));
    }

    #[test]
    fn checkout_status_meaning() {
        assert_eq!(checkout_act("expired"), CheckoutAct::Abandon);
        assert_eq!(checkout_act("succeeded"), CheckoutAct::FindOrder);
        for s in ["open", "confirmed", "failed", "", "weird"] {
            assert_eq!(checkout_act(s), CheckoutAct::Nothing);
        }
    }

    #[test]
    fn only_our_paid_orders_are_candidates() {
        assert!(order_candidate(&json!({"id":"o1","paid":true,"status":"paid","checkout_id":"c1"})));
        assert!(order_candidate(&json!({"id":"o1","status":"paid","metadata":{"anexomail_intent_id":"x"}})));
        assert!(!order_candidate(&json!({"id":"o1","status":"paid"})), "a renewal without checkout or intent");
        assert!(!order_candidate(&json!({"id":"o1","paid":false,"checkout_id":"c1"})));
        assert!(!order_candidate(&json!({"id":"o1","status":"pending","checkout_id":"c1"})));
        assert!(!order_candidate(&json!({"id":"o1","status":"refunded","checkout_id":"c1"})));
    }

    #[test]
    fn ids_and_base_are_checked() {
        assert!(id_safe("abc-123_X"));
        for bad in ["", "a/b", "a?b", "a b", "../x", "a&checkout_id=b"] {
            assert!(!id_safe(bad), "{bad}");
        }
        assert!(base_ok("https://api.polar.sh"));
        assert!(base_ok("https://sandbox-api.polar.sh"));
        assert!(base_ok("http://127.0.0.1:9999"));
        assert!(!base_ok("https://api.polar.sh.evil.com"));
        assert!(!base_ok("http://api.polar.sh"));
    }

    #[test]
    fn backoff_and_budget() {
        assert_eq!(backoff_secs(Some("30")), 30);
        assert_eq!(backoff_secs(Some("0")), 1);
        assert_eq!(backoff_secs(Some("99999")), MAX_BACKOFF_SECS);
        assert_eq!(backoff_secs(None), 60);
        assert_eq!(backoff_secs(Some("soon")), 60);
        assert!(budget_left(0));
        assert!(!budget_left(BUDGET_PER_MIN));
        assert!(BUDGET_PER_MIN <= 500 / 4);
    }

    #[test]
    fn poll_envelope_has_its_own_id_and_refuses_bad_ids() {
        let e = poll_envelope(&json!({"id":"ord_1","paid":true,"checkout_id":"c"})).unwrap();
        assert_eq!(e.event_id, "poll:order:ord_1");
        assert_eq!(e.event_type, "order.paid");
        assert_eq!(e.payload["source"], "sweep");
        assert!(poll_envelope(&json!({"id":"a/b"})).is_none());
        assert!(poll_envelope(&json!({"x":1})).is_none());
    }

    #[test]
    fn orders_pass_retries_when_cut_short() {
        let now = 10_000_000_000;
        assert!(orders_due(0, now));
        assert!(!orders_due(now - 60_000, now));
        assert!(orders_due(now - ORDERS_EVERY_MS, now));
    }

    #[test]
    fn audit_rules() {
        // his word: no refund is offered; a refunded or part refunded order is never taken
        assert!(!order_candidate(&json!({"id":"o1","status":"partially_refunded","checkout_id":"c1"})));
        // the poll waits for Polar's own message
        let now = 1_797_724_800_000 + 3_600_000;
        assert!(!order_settled(Some("2026-12-20T00:59:00Z"), now));
        assert!(order_settled(Some("2026-12-20T00:56:59Z"), now));
        assert!(order_settled(Some("2026-12-20T00:57:00.123456+00:00"), now));
        assert!(order_settled(None, now) && order_settled(Some("soon"), now));
        assert_eq!(iso_to_secs("2026-12-20T00:00:00Z"), Some(1_797_724_800));
        assert_eq!(iso_to_secs("2000-02-29T00:00:00Z"), Some(951_782_400));
        assert_eq!(iso_to_secs("1970-01-01T00:00:00"), Some(0));
        assert_eq!(iso_to_secs(&iso_utc(1_234_567_890)), Some(1_234_567_890));
        assert_eq!(iso_to_secs("2026-13-01T00:00:00Z"), None);
        // G2: a stuck note keeps the poll away for a day only; every other note for ever
        assert!(note_blocks("stuck", STUCK_RETRY_MS - 1) && !note_blocks("stuck\n", STUCK_RETRY_MS));
        assert!(note_blocks("switched_on", i64::MAX) && note_blocks("duplicate", i64::MAX));
        // G10: live and sandbox never mixed
        assert!(env_base_ok("live", "https://api.polar.sh") && env_base_ok("sandbox", "https://sandbox-api.polar.sh"));
        assert!(!env_base_ok("live", "https://sandbox-api.polar.sh") && !env_base_ok("sandbox", "https://api.polar.sh"));
        assert!(!env_base_ok("invalid", "https://api.polar.sh") && env_base_ok("sandbox", "http://127.0.0.1:9"));
    }

    #[test]
    fn freshness() {
        let now = 10_000_000_000;
        assert!(is_fresh(now - 60_000, now - 1, now));
        assert!(!is_fresh(now - 700_000, now - 1, now));
        assert!(is_fresh(0, now - 60_000, now), "before the first pass, inside the grace");
        assert!(!is_fresh(0, now - 2_000_000, now), "the task died before its first pass");
        assert!(!is_fresh(0, 0, now));
    }

    #[test]
    fn finished_outcomes_and_dates() {
        for o in ["switched_on", "stuck", "duplicate", "refused", "refused_by_e250"] {
            assert!(outcome_finishes(o));
        }
        assert!(!outcome_finishes("wait"));
        assert_eq!(iso_utc(0), "1970-01-01T00:00:00Z");
        assert_eq!(iso_utc(1_797_724_800), "2026-12-20T00:00:00Z");
        assert_eq!(iso_utc(951_782_400), "2000-02-29T00:00:00Z");
    }
}
