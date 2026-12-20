// ============================================================================
// ANEXOMAIL POLAR ENGINE: P1 ACTIVATION + P7 READINESS + P8 OFF-SWITCH
// (row 11, phase P8 AW-BILL; his 20 Dec 2026 04:32 word: "REAL WIRE KERO")
//
// The account turns ON the moment Polar says paid, also when the customer closed the page.
// No line of the existing engine changes: this loop only READS wal/done (the Polar messages
// the existing worker already wrote into the inbox table) and calls the E250 door
// billing_paid_confirm250, which runs the P5 checks (product, price, currency, pence),
// P6 once-only, only-forward, sandbox/live, and then the EXISTING billing_intent_confirm.
//
//   * Supabase asleep or E250 missing: the message stays on disk, retried, never lost.
//   * Only order.paid switches an account on (one paid order = one switch-on; a
//     subscription.active alone carries no order total, so it is journaled, never trusted).
//   * order.refunded -> billing_paid_refund250 (recorded once, the account runs to the end of
//     its paid time). subscription.canceled / revoked -> journaled (the existing road ends
//     access; canceled keeps it to the period end, revoked ends it).
//   * Every outcome = one line on the engine's own SHA-256 + SHA-512 journal (journal.rs);
//     an entitlement record is sealed with Ed25519 AND ML-DSA-65; heads are signed off the
//     answer path and the E250 head is stored through billing_paid_head_store250.
//   * Markers: a message handled here is arrived_via_event; a message P2 (deadretry.rs)
//     brings back from wal/dead is handled through handle_marked with recovered_from_dead.
//   * P8: ANEXO_ACTIVATION=off stops switch-ons (messages wait on disk, journal untouched).
// Runs on Tokio, its own task, nothing in Polar's answer path waits for it.
// ============================================================================
use crate::checks::{self, Access, Kind};
use crate::journal::Journal;
use crate::{AppState, Envelope, Wal};
use axum::{extract::State, http::StatusCode, response::IntoResponse, Json};
use serde_json::{json, Value};
use std::path::{Path, PathBuf};
use std::sync::atomic::{AtomicBool, AtomicI64, AtomicU64, Ordering};
use std::sync::{Arc, OnceLock};
use std::time::Duration;

static JOURNAL: OnceLock<Result<Journal, String>> = OnceLock::new();
static SWITCHED_ON: AtomicU64 = AtomicU64::new(0);
/// 21 Dec 2026 (E250 edit, L1): the engine's PUBLIC keys are registered once per start in billing_paid_keys250 (the database computes the key id);
/// a head is kept by E250 only when its key id is registered. A failure (E250 not yet edited) is tried again on the next pass; payments are never touched by it.
static KEYS_REGISTERED: AtomicBool = AtomicBool::new(false);
static KEY_WARN_MS: AtomicI64 = AtomicI64::new(0);

/// The two public keys as the register door wants them (base64url, no padding). Pure, no secret.
pub fn key_register_args(ed_pub: &[u8], pq_pub: &[u8]) -> (String, String) {
    (crate::journal::b64url(ed_pub), crate::journal::b64url(pq_pub))
}
static STUCK: AtomicU64 = AtomicU64::new(0);
static DUPLICATE: AtomicU64 = AtomicU64::new(0);
static REFUSED: AtomicU64 = AtomicU64::new(0);
static REFUNDS: AtomicU64 = AtomicU64::new(0);
static JOURNALED: AtomicU64 = AtomicU64::new(0);
static DB_WAITS: AtomicU64 = AtomicU64::new(0);
static HEADS_STORED: AtomicU64 = AtomicU64::new(0);
static LAST_OK_MS: AtomicI64 = AtomicI64::new(0);
static LAST_PASS_MS: AtomicI64 = AtomicI64::new(0);
static WAITING: AtomicU64 = AtomicU64::new(0);
static E250_PRESENT: AtomicBool = AtomicBool::new(false);
static OFF: AtomicBool = AtomicBool::new(false);
static SEAL_ALERT_MS: AtomicI64 = AtomicI64::new(0);
static VERIFY_ALERT_MS: AtomicI64 = AtomicI64::new(0);
static VERIFYING: AtomicU64 = AtomicU64::new(0);

/// AUDIT (G3, G11): an owner alert of one kind at most once in `gap` (pure, tested).
pub fn alert_due(last_ms: i64, now: i64, gap_ms: i64) -> bool {
    last_ms == 0 || now - last_ms >= gap_ms
}

fn now_ms() -> i64 {
    crate::now_ms()
}

/// The same WAL root the existing engine uses (WAL_DIR); journal and markers live inside it.
fn wal_root() -> PathBuf {
    PathBuf::from(std::env::var("WAL_DIR").unwrap_or_else(|_| "/opt/polar-rust-payment/wal".into()))
}

/// Seal keys: ACTIVATION_KEY_DIR, else <engine folder>/keys (beside the WAL, never in the repo).
fn key_dir() -> PathBuf {
    std::env::var("ACTIVATION_KEY_DIR").map(PathBuf::from).unwrap_or_else(|_| {
        wal_root().parent().map(|p| p.join("keys")).unwrap_or_else(|| PathBuf::from("/opt/polar-rust-payment/keys"))
    })
}

pub(crate) fn polar_env() -> String {
    let e = std::env::var("ANEXO_POLAR_ENV").unwrap_or_else(|_| "live".into());
    if checks::env_ok(&e) { e } else { "invalid".into() }
}

pub fn journal() -> Option<&'static Journal> {
    JOURNAL
        .get_or_init(|| Journal::open(&wal_root().join("journal"), &key_dir()))
        .as_ref()
        .ok()
}

// ---------------------------------------------------------------------------
// PURE: what one Polar message asks for (tested without a database)
// ---------------------------------------------------------------------------
#[derive(Debug, PartialEq)]
pub enum Plan {
    /// order.paid: ask E250 to switch on
    Confirm(Paid),
    /// order.refunded: record once
    Refund { order_id: String, amount_minor: Option<i64> },
    /// a subscription change: journal only (the existing road owns access)
    Note { kind: Kind, object: Option<String>, status: Option<String> },
    /// a message shape the engine refuses (never sent to the database)
    Refuse(&'static str),
    /// nothing to do for billing
    Skip,
}

#[derive(Debug, PartialEq)]
pub struct Paid {
    pub intent: Option<String>,
    pub checkout_id: Option<String>,
    pub order_id: String,
    pub subscription_id: Option<String>,
    pub product_id: Option<String>,
    pub price_id: Option<String>,
    pub amount_minor: Option<i64>,
    pub currency: Option<String>,
    pub modified_at: Option<String>,
    pub status: Option<String>,
}

fn s(v: &Value) -> Option<String> {
    v.as_str().map(str::trim).filter(|x| !x.is_empty()).map(String::from)
}

fn uuid_ok(x: &str) -> bool {
    let b = x.as_bytes();
    b.len() == 36
        && b.iter().enumerate().all(|(i, c)| if [8, 13, 18, 23].contains(&i) { *c == b'-' } else { c.is_ascii_hexdigit() })
}

/// Reads the Polar message (the envelope payload = Polar's whole JSON body).
pub fn plan_for(event_type: &str, payload: &Value) -> Plan {
    let kind = checks::kind_of(event_type);
    let d = &payload["data"];
    match kind {
        Kind::OrderPaid => {
            let Some(order_id) = s(&d["id"]).filter(|x| checks::id_ok(x)) else { return Plan::Refuse("bad_order_id") };
            if d.get("paid").and_then(Value::as_bool) == Some(false) {
                return Plan::Refuse("order_not_paid");
            }
            let meta = if d["metadata"].is_object() { &d["metadata"] } else { &d["checkout"]["metadata"] };
            let intent = s(&meta["anexomail_intent_id"]).filter(|x| uuid_ok(x));
            let checkout_id = s(&d["checkout_id"]).or_else(|| s(&d["checkout"]["id"])).filter(|x| checks::id_ok(x));
            if intent.is_none() && checkout_id.is_none() {
                return Plan::Refuse("no_intent_or_checkout");
            }
            let amount_minor = d["total_amount"].as_i64().filter(|a| *a >= 0);
            let price_id = s(&d["items"][0]["product_price_id"]).or_else(|| s(&d["product_price_id"])).filter(|x| checks::id_ok(x));
            let currency = s(&d["currency"]).map(|c| c.to_ascii_uppercase());
            if let Some(c) = &currency {
                if checks::currency_exponent(c).is_none() {
                    return Plan::Refuse("unknown_currency");
                }
            }
            Plan::Confirm(Paid {
                intent,
                checkout_id,
                order_id,
                subscription_id: s(&d["subscription_id"]).filter(|x| checks::id_ok(x)),
                product_id: s(&d["product_id"]).or_else(|| s(&d["product"]["id"])).filter(|x| checks::id_ok(x)),
                price_id,
                amount_minor,
                currency,
                modified_at: s(&d["modified_at"]).or_else(|| s(&d["created_at"])),
                status: s(&d["status"]),
            })
        }
        Kind::OrderRefunded => match s(&d["id"]).filter(|x| checks::id_ok(x)) {
            Some(order_id) => Plan::Refund { order_id, amount_minor: d["refunded_amount"].as_i64().filter(|a| *a >= 0) },
            None => Plan::Refuse("bad_order_id"),
        },
        Kind::SubCreated | Kind::SubActive | Kind::SubUpdated | Kind::SubCanceled | Kind::SubUncanceled | Kind::SubRevoked => {
            Plan::Note { kind, object: s(&d["id"]).filter(|x| checks::id_ok(x)), status: s(&d["status"]) }
        }
        Kind::Other => Plan::Skip,
    }
}

fn access_word(a: Access) -> &'static str {
    match a {
        Access::On => "on",
        Access::OnUntilPeriodEnd => "on_until_period_end",
        Access::Off => "off",
        Access::Unchanged => "unchanged",
    }
}

fn h256(x: &str) -> String {
    crate::journal::sha256_hex(x.as_bytes())
}

// ---------------------------------------------------------------------------
// THE LOOP
// ---------------------------------------------------------------------------
pub(crate) fn marker_dir() -> PathBuf {
    wal_root().join("activated")
}

pub(crate) fn marker_of(path: &Path) -> Option<PathBuf> {
    path.file_name().map(|n| marker_dir().join(n))
}

/// Durable marker: tmp, fsync, rename (same way the WAL writes).
pub(crate) fn write_marker(path: &Path, outcome: &str) {
    use std::io::Write;
    let Some(m) = marker_of(path) else { return };
    let tmp = m.with_extension("tmp");
    if let Ok(mut f) = std::fs::File::create(&tmp) {
        let _ = f.write_all(outcome.as_bytes());
        let _ = f.sync_all();
        let _ = std::fs::rename(&tmp, &m);
    }
}

pub(crate) enum Step {
    Done(&'static str),
    /// keep the message on disk and try again later (database asleep, E250 missing)
    Wait,
}

pub async fn run(s: Arc<AppState>) {
    OFF.store(std::env::var("ANEXO_ACTIVATION").map(|v| v.eq_ignore_ascii_case("off")).unwrap_or(false), Ordering::Relaxed);
    let _ = std::fs::create_dir_all(marker_dir());
    match journal() {
        Some(j) => {
            tracing::info!("activation: journal at seq {}, keys {}", j.head().seq, if j.keys.is_some() { "on" } else { "off" });
            if j.recovery != crate::journal::Recovery::Clean {
                tracing::error!("activation: journal recovered at start ({:?}); the engine keeps running, the damaged file is kept", j.recovery);
                // the owner is told through the existing alert table (best effort, never blocks)
                let _ = sqlx::query("insert into public.payment_alerts (severity, kind, message) values ('high', 'polar_journal_recovered', $1)")
                    .bind(format!("{:?}", j.recovery).chars().take(400).collect::<String>())
                    .execute(&s.db)
                    .await;
            }
        }
        None => tracing::error!("activation: journal did not open ({:?}); switch-ons wait", JOURNAL.get().and_then(|r| r.as_ref().err())),
    }
    tokio::spawn(head_loop(s.clone()));
    let mut backoff = 3u64;
    loop {
        LAST_PASS_MS.store(now_ms(), Ordering::Relaxed);
        let mut waiting = 0u64;
        let mut db_down = false;
        if !OFF.load(Ordering::Relaxed) && journal().is_some() {
            for path in s.wal.list("done") {
                if marker_of(&path).is_some_and(|m| m.exists()) {
                    continue;
                }
                if db_down {
                    waiting += 1;
                    continue;
                }
                let Some(env) = Wal::read(&path) else { continue };
                match handle(&s, &env).await {
                    Step::Done(outcome) => write_marker(&path, outcome),
                    Step::Wait => {
                        db_down = true;
                        waiting += 1;
                    }
                }
            }
        } else {
            waiting = s.wal.list("done").iter().filter(|p| marker_of(p).is_some_and(|m| !m.exists())).count() as u64;
        }
        WAITING.store(waiting, Ordering::Relaxed);
        backoff = if db_down { (backoff * 2).min(120) } else { 3 };
        tokio::time::sleep(Duration::from_secs(backoff)).await;
    }
}

fn journal_line(kind: &str, rec: Value, seal: bool) -> bool {
    match journal().map(|j| j.append(now_ms(), kind, rec, seal)) {
        Some(Ok(_)) => {
            JOURNALED.fetch_add(1, Ordering::Relaxed);
            true
        }
        _ => false,
    }
}

/// P2 asks this before it brings a message back: activation on and the journal open.
pub(crate) fn can_activate() -> bool {
    !OFF.load(Ordering::Relaxed) && journal().is_some()
}

async fn handle(s: &AppState, env: &Envelope) -> Step {
    handle_marked(s, env, "arrived_via_event").await
}

/// The same handling for every road; only the G5 marker differs (arrived_via_event,
/// recovered_from_dead). An unknown marker is refused here, before the database is asked.
pub(crate) async fn handle_marked(s: &AppState, env: &Envelope, marker: &'static str) -> Step {
    if !checks::marker_ok(marker) {
        return Step::Wait;
    }
    let event256 = h256(&env.event_id);
    let plan = plan_for(&env.event_type, &env.payload);
    match plan {
        Plan::Skip => Step::Done("not_billing"),
        Plan::Refuse(why) => {
            REFUSED.fetch_add(1, Ordering::Relaxed);
            if !journal_line("refused", json!({"event256": event256, "type": env.event_type, "why": why}), false) {
                return Step::Wait;
            }
            Step::Done("refused")
        }
        Plan::Note { kind, object, status } => {
            let rec = json!({
                "event256": event256, "type": env.event_type, "status": status,
                "object256": object.as_deref().map(h256), "access": access_word(checks::access_after(kind)),
            });
            if !journal_line("subscription", rec, false) {
                return Step::Wait;
            }
            Step::Done("journaled")
        }
        Plan::Refund { order_id, amount_minor } => {
            if checks::once_key(&env.event_id, Some(&order_id)).is_none() {
                REFUSED.fetch_add(1, Ordering::Relaxed);
                return if journal_line("refused", json!({"event256": event256, "why": "bad_event_id"}), false) { Step::Done("refused") } else { Step::Wait };
            }
            let r = sqlx::query_scalar::<_, Value>("select public.billing_paid_refund250($1, $2, 'refund', $3, $4)")
                .bind(&env.event_id)
                .bind(&order_id)
                .bind(amount_minor)
                .bind(polar_env())
                .fetch_one(&s.db)
                .await;
            match r {
                Ok(v) => {
                    E250_PRESENT.store(true, Ordering::Relaxed);
                    REFUNDS.fetch_add(1, Ordering::Relaxed);
                    let rec = json!({"event256": event256, "order256": h256(&order_id), "answer": v, "access": access_word(Access::OnUntilPeriodEnd)});
                    if !journal_line("refund", rec, true) {
                        return Step::Wait;
                    }
                    Step::Done("refund")
                }
                Err(e) => db_wait(&e),
            }
        }
        Plan::Confirm(p) => confirm(s, env, &event256, p, marker).await,
    }
}

fn db_wait(e: &sqlx::Error) -> Step {
    DB_WAITS.fetch_add(1, Ordering::Relaxed);
    let missing = e.as_database_error().and_then(|d| d.code()).is_some_and(|c| c == "42883");
    if missing {
        E250_PRESENT.store(false, Ordering::Relaxed);
    }
    tracing::warn!("activation: database not ready ({}); the message waits on disk", if missing { "E250 door missing" } else { "unreachable" });
    Step::Wait
}

async fn confirm(s: &AppState, env: &Envelope, event256: &str, p: Paid, marker: &'static str) -> Step {
    if checks::once_key(&env.event_id, Some(&p.order_id)).is_none() {
        REFUSED.fetch_add(1, Ordering::Relaxed);
        return if journal_line("refused", json!({"event256": event256, "why": "bad_event_id"}), false) { Step::Done("refused") } else { Step::Wait };
    }
    let penv = polar_env();
    if !checks::env_ok(&penv) {
        REFUSED.fetch_add(1, Ordering::Relaxed);
        return if journal_line("refused", json!({"event256": event256, "why": "engine_env_invalid"}), false) { Step::Done("refused") } else { Step::Wait };
    }
    let r = sqlx::query_scalar::<_, Value>(
        "select public.billing_paid_confirm250($1, $2::uuid, $3, $4, $5, $6, $7, $8, $9, $10::timestamptz, $11, $12, $13, 'polar-engine')",
    )
    .bind(&env.event_id)
    .bind(&p.intent)
    .bind(&p.checkout_id)
    .bind(&p.order_id)
    .bind(&p.subscription_id)
    .bind(&p.product_id)
    .bind(&p.price_id)
    .bind(p.amount_minor)
    .bind(&p.currency)
    .bind(&p.modified_at)
    .bind(&p.status)
    .bind(&penv)
    .bind(marker)
    .fetch_one(&s.db)
    .await;
    let v = match r {
        Ok(v) => v,
        Err(e) => return db_wait(&e),
    };
    E250_PRESENT.store(true, Ordering::Relaxed);
    let state = v["state"].as_str().unwrap_or("");
    let (kind, outcome, seal) = if v["duplicate"].as_bool() == Some(true) || v["already"].as_bool() == Some(true) {
        DUPLICATE.fetch_add(1, Ordering::Relaxed);
        ("duplicate", "duplicate", false)
    } else if state == "entitled" {
        SWITCHED_ON.fetch_add(1, Ordering::Relaxed);
        LAST_OK_MS.store(now_ms(), Ordering::Relaxed);
        ("entitlement", "switched_on", true)
    } else if state == "stuck" {
        STUCK.fetch_add(1, Ordering::Relaxed);
        ("stuck", "stuck", false)
    } else {
        REFUSED.fetch_add(1, Ordering::Relaxed);
        ("refused", "refused_by_e250", false)
    };
    // the canonical entitlement record (no address, no amount text of a person; ids only as SHA-256)
    let rec = json!({
        "event256": event256,
        "intent": p.intent,
        "checkout256": p.checkout_id.as_deref().map(h256),
        "order256": h256(&p.order_id),
        "product": p.product_id,
        "effective_ms": now_ms(),
        "polar_modified": p.modified_at,
        "env": penv,
        "marker": marker,
        "verdict": v["verdict"].as_str().or(v["error"].as_str()).unwrap_or(state),
        "access": if outcome == "switched_on" { "on" } else { "unchanged" },
    });
    if !journal_line(kind, rec, seal) {
        return Step::Wait;
    }
    Step::Done(outcome)
}

/// Off the answer path: sign the local head, and the E250 head (both signatures), every 60 s.
/// AUDIT: G11 (a paid signal that waits over 15 minutes tells the owner, once an hour) and
/// G3 (signing that stopped tells the owner, once a day) are watched here too.
async fn head_loop(s: Arc<AppState>) {
    loop {
        tokio::time::sleep(Duration::from_secs(60)).await;
        let now = now_ms();
        // G11: numbers only, never an id or an address
        if let Ok(Some(v)) = sqlx::query_scalar::<_, Option<Value>>("select public.billing_paid_verifying250(15)").fetch_one(&s.db).await {
            let waiting = v["waiting"].as_i64().unwrap_or(0).max(0);
            VERIFYING.store(waiting as u64, Ordering::Relaxed);
            if waiting > 0 && alert_due(VERIFY_ALERT_MS.load(Ordering::Relaxed), now, 3_600_000) {
                let msg = format!("{waiting} paid signal(s) wait more than 15 minutes for their account (stuck for review: {}, oldest: {} minutes)", v["stuck"].as_i64().unwrap_or(0), v["oldest_minutes"].as_i64().unwrap_or(0));
                if sqlx::query("insert into public.payment_alerts (severity, kind, message) values ('high', 'polar_payment_verifying_15m', $1)").bind(msg).execute(&s.db).await.is_ok() {
                    VERIFY_ALERT_MS.store(now, Ordering::Relaxed);
                }
            }
        }
        let j = journal();
        let mut seal_stopped = j.map_or(true, |j| j.keys.is_none());
        if let Some(j) = j {
            let now_s = now / 1000;
            if !KEYS_REGISTERED.load(Ordering::Relaxed) {
                if let Some(k) = j.keys.as_ref() {
                    let (ed, pq) = key_register_args(&k.ed_pub, &k.pq_pub);
                    match sqlx::query_scalar::<_, Value>("select public.billing_paid_key_register250($1, $2)").bind(&ed).bind(&pq).fetch_one(&s.db).await {
                        Ok(v) if v["ok"].as_bool() == Some(true) && v["kid"].as_str() == Some(k.kid.as_str()) => {
                            KEYS_REGISTERED.store(true, Ordering::Relaxed);
                            tracing::info!("activation: signing key {} registered in E250", k.kid);
                        }
                        Ok(v) => {
                            // L6: E250 refuses a key that is not the signed history or a second active key; tell the owner at most once an hour, never every pass
                            let why = v["error"].as_str().unwrap_or("key id differs").to_string();
                            if alert_due(KEY_WARN_MS.load(Ordering::Relaxed), now, 3_600_000) {
                                KEY_WARN_MS.store(now, Ordering::Relaxed);
                                tracing::error!("activation: key registration refused by E250: {why}");
                                let _ = sqlx::query("insert into public.payment_alerts (severity, kind, message) values ('high', 'polar_key_refused', $1)")
                                    .bind(format!("The payment engine signing key was not accepted ({why}). Payments are still handled; the signed receipts wait until the owner retires the old key."))
                                    .execute(&s.db)
                                    .await;
                            }
                        }
                        Err(_) => {}
                    }
                }
            }
            let _ = j.sign_local_head(now_s);
            let due = sqlx::query_scalar::<_, Option<Value>>("select public.billing_paid_head_due250()").fetch_one(&s.db).await;
            if let Ok(Some(d)) = due {
                if let (Some(size), Some(root), Some(l512)) = (d["tree_size"].as_i64(), d["root"].as_str(), d["last512"].as_str()) {
                    match j.sign_db_head(size, root, l512, now_s) {
                        None => seal_stopped = true,
                        Some(sig) => {
                            let stored = sqlx::query_scalar::<_, Value>("select public.billing_paid_head_store250($1, $2, $3, $4)")
                                .bind(size)
                                .bind(root)
                                .bind(l512)
                                .bind(&sig)
                                .fetch_one(&s.db)
                                .await;
                            match stored {
                                Ok(v) if v["ok"].as_bool() == Some(true) => {
                                    HEADS_STORED.fetch_add(1, Ordering::Relaxed);
                                }
                                Ok(v) => tracing::warn!("activation: head refused by E250: {}", v["error"].as_str().unwrap_or("?")),
                                Err(_) => {}
                            }
                        }
                    }
                }
            }
        }
        if seal_stopped && alert_due(SEAL_ALERT_MS.load(Ordering::Relaxed), now, 86_400_000) {
            tracing::error!("activation: the hybrid seal is not signing (journal closed or seal keys off)");
            if sqlx::query("insert into public.payment_alerts (severity, kind, message) values ('high', 'polar_seal_stopped', 'The payment journal is not being signed (journal closed or seal keys off). Payments are still handled; the signed proof is missing until this is fixed.')").execute(&s.db).await.is_ok() {
                SEAL_ALERT_MS.store(now, Ordering::Relaxed);
            }
        }
    }
}

// ---------------------------------------------------------------------------
// P7 READINESS + P8 SWITCH + PUBLIC KEYS
// ---------------------------------------------------------------------------
fn snapshot() -> Value {
    let j = journal();
    json!({
        "activation": if OFF.load(Ordering::Relaxed) { "off" } else { "on" },
        "polar_env": polar_env(),
        "waiting_on_disk": WAITING.load(Ordering::Relaxed),
        "verifying_over_15_min": VERIFYING.load(Ordering::Relaxed),
        "e250_seen": E250_PRESENT.load(Ordering::Relaxed),
        "journal_open": j.is_some(),
        "journal_recovery": j.map(|j| format!("{:?}", j.recovery).chars().take(60).collect::<String>()),
        "journal_seq": j.map(|j| j.head().seq).unwrap_or(0),
        "seal_keys": j.and_then(|j| j.keys.as_ref()).map(|k| k.kid.clone()),
        "keys_registered": KEYS_REGISTERED.load(Ordering::Relaxed),
        "switched_on": SWITCHED_ON.load(Ordering::Relaxed),
        "stuck_for_review": STUCK.load(Ordering::Relaxed),
        "duplicates": DUPLICATE.load(Ordering::Relaxed),
        "refused": REFUSED.load(Ordering::Relaxed),
        "refunds_recorded": REFUNDS.load(Ordering::Relaxed),
        "journal_lines_written": JOURNALED.load(Ordering::Relaxed),
        "database_waits": DB_WAITS.load(Ordering::Relaxed),
        "heads_stored": HEADS_STORED.load(Ordering::Relaxed),
        "last_switch_on_ms": LAST_OK_MS.load(Ordering::Relaxed),
        "last_pass_ms": LAST_PASS_MS.load(Ordering::Relaxed),
    })
}

pub async fn ready(State(_s): State<Arc<AppState>>) -> impl IntoResponse {
    let j_ok = journal().is_some();
    let fresh = now_ms() - LAST_PASS_MS.load(Ordering::Relaxed) < 300_000;
    let code = if j_ok && fresh { StatusCode::OK } else { StatusCode::SERVICE_UNAVAILABLE };
    (code, Json(snapshot()))
}

pub async fn metrics(State(_s): State<Arc<AppState>>) -> impl IntoResponse {
    Json(snapshot())
}

pub async fn keys(State(_s): State<Arc<AppState>>) -> impl IntoResponse {
    match journal().and_then(|j| j.keys.as_ref()) {
        Some(k) => (StatusCode::OK, Json(k.public_page())),
        None => (StatusCode::SERVICE_UNAVAILABLE, Json(json!({"error": "seal_keys_off"}))),
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn key_register_args_are_the_published_keys() {
        let k = crate::journal::keys_from_seeds(&[7u8; 32], &[9u8; 32]);
        let (ed, pq) = key_register_args(&k.ed_pub, &k.pq_pub);
        let page = k.public_page();
        assert_eq!(page["ed25519"].as_str(), Some(ed.as_str()));
        assert_eq!(page["ml_dsa_65"].as_str(), Some(pq.as_str()));
        assert!(!ed.contains('=') && !pq.contains('+') && !pq.contains('/'));
    }

    fn paid(extra: Value) -> Value {
        let mut d = json!({
            "id": "ord_123", "paid": true, "checkout_id": "co_9", "product_id": "prod_1",
            "total_amount": 36000, "currency": "gbp", "modified_at": "2026-12-20T04:00:00Z", "status": "paid",
            "items": [{"product_price_id": "price_7"}],
            "metadata": {"anexomail_intent_id": "1b4e28ba-2fa1-11d2-883f-0016d3cca427"}
        });
        if let (Some(o), Some(e)) = (d.as_object_mut(), extra.as_object()) {
            for (k, v) in e {
                o.insert(k.clone(), v.clone());
            }
        }
        json!({"type": "order.paid", "data": d})
    }

    #[test]
    fn order_paid_becomes_one_confirm() {
        match plan_for("order.paid", &paid(json!({}))) {
            Plan::Confirm(p) => {
                assert_eq!(p.order_id, "ord_123");
                assert_eq!(p.intent.as_deref(), Some("1b4e28ba-2fa1-11d2-883f-0016d3cca427"));
                assert_eq!(p.amount_minor, Some(36000));
                assert_eq!(p.currency.as_deref(), Some("GBP"));
                assert_eq!(p.price_id.as_deref(), Some("price_7"));
            }
            other => panic!("{other:?}"),
        }
    }

    #[test]
    fn bad_shapes_are_refused_before_the_database() {
        assert_eq!(plan_for("order.paid", &paid(json!({"id": "bad id"}))), Plan::Refuse("bad_order_id"));
        assert_eq!(plan_for("order.paid", &paid(json!({"paid": false}))), Plan::Refuse("order_not_paid"));
        assert_eq!(plan_for("order.paid", &paid(json!({"currency": "xyz"}))), Plan::Refuse("unknown_currency"));
        assert_eq!(
            plan_for("order.paid", &paid(json!({"checkout_id": null, "metadata": {"anexomail_intent_id": "not-a-uuid"}}))),
            Plan::Refuse("no_intent_or_checkout")
        );
        // a negative total is never sent as an amount (E250 then answers amount_missing = stuck)
        match plan_for("order.paid", &paid(json!({"total_amount": -5}))) {
            Plan::Confirm(p) => assert_eq!(p.amount_minor, None),
            other => panic!("{other:?}"),
        }
    }

    #[test]
    fn subscription_messages_are_journal_only() {
        let m = json!({"type": "subscription.active", "data": {"id": "sub_1", "status": "active", "amount": 1}});
        assert_eq!(plan_for("subscription.active", &m), Plan::Note { kind: Kind::SubActive, object: Some("sub_1".into()), status: Some("active".into()) });
        assert_eq!(access_word(checks::access_after(Kind::SubCanceled)), "on_until_period_end");
        assert_eq!(access_word(checks::access_after(Kind::SubRevoked)), "off");
        assert_eq!(plan_for("checkout.created", &json!({"data": {}})), Plan::Skip);
    }

    #[test]
    fn owner_alerts_are_not_repeated_inside_their_gap() {
        assert!(alert_due(0, 5, 3_600_000));
        assert!(!alert_due(1_000, 1_000 + 3_599_999, 3_600_000));
        assert!(alert_due(1_000, 1_000 + 3_600_000, 3_600_000));
    }

    #[test]
    fn refund_is_recorded_once_by_order() {
        let m = json!({"type": "order.refunded", "data": {"id": "ord_123", "refunded_amount": 36000}});
        assert_eq!(plan_for("order.refunded", &m), Plan::Refund { order_id: "ord_123".into(), amount_minor: Some(36000) });
    }
}
