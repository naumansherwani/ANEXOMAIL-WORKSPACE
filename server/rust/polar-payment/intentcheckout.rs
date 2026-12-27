// ============================================================================
// intentcheckout.rs — B3 and B4 (row 10 P7 AW-MIGRATE, Basic Bun 0; his 20 Dec 2026 word:
// "B3 aur B4 (checkout kholna) ka code likh ho AUR DUNIYA KA ADVANCE LIKHO").
//
//   POST /api/v1/checkout/intent   (internal, signed by pcp_gate: HMAC-SHA256, 60 s window, one-time nonce)
//   body {intent_id, return_to?, email?}  ->  {intent_id, checkout_id, url, reused}
//
// The awam engine (billx billing.intent, billpub billing.guestIntent) opens the billing intent in the
// database FIRST (billing_intent_open / billing_guest_intent_open: price book checked there), then asks
// this door to open Polar's checkout FOR THAT INTENT. This door trusts ONLY the intent row:
//   * product id, seats, amount and the person come from the row, never from the caller;
//   * the product id of the row must equal this engine's own product list (fail closed);
//   * one lock per intent (advisory xact lock + row lock): two clicks never open two checkouts;
//   * an intent that already has a checkout gets the SAME checkout back while Polar says it is open
//     (no second charge path); an expired checkout abandons the intent (D2) so a fresh one can be opened;
//   * the price id Polar answers is stored on the intent (E250 / G2 then checks it on payment),
//     and the world (live or sandbox) is stored too (G10);
//   * Polar's own address only (live, sandbox, or 127.0.0.1 for tests) and the world must match it;
//   * only an https://polar.sh or *.polar.sh address goes back;
//   * NO REFUND is offered anywhere (his standing word); nothing here touches money after a payment.
// Added as a NEW file; main.rs gets only added lines (mod + one route). pcp.rs untouched.
// ============================================================================
use crate::{pcp, sweep, AppState};
use axum::{body::Bytes, extract::State, http::{HeaderMap, StatusCode}, response::IntoResponse, Json};
use serde::Deserialize;
use serde_json::{json, Value};
use std::sync::Arc;

pub const PATH: &str = "/api/v1/checkout/intent";
const PRODUCT_PREFIX: &str = "POLAR_PRODUCT_";

#[derive(Deserialize)]
pub struct Body {
    pub intent_id: String,
    pub return_to: Option<String>,
    pub email: Option<String>,
}

// ---------------------------------------------------------------------------
// PURE RULES (unit tested)
// ---------------------------------------------------------------------------

/// The engine's product list is keyed without the POLAR_PRODUCT_ prefix; the intent keeps the full name.
pub fn engine_key(product_key: &str) -> Option<&str> {
    let k = product_key.strip_prefix(PRODUCT_PREFIX).unwrap_or(product_key);
    if !k.is_empty() && k.len() <= 80 && k.bytes().all(|b| b.is_ascii_uppercase() || b.is_ascii_digit() || b == b'_') {
        Some(k)
    } else {
        None
    }
}

/// A return path inside this site only. Refuses //host, /\host, schemes, control characters and long text.
pub fn safe_return(raw: Option<&str>, default: &str) -> String {
    let Some(p) = raw.map(str::trim) else { return default.to_string() };
    let ok = p.starts_with('/')
        && !p.starts_with("//")
        && !p.contains('\\')
        && !p.contains("://")
        && p.len() <= 200
        && p.bytes().all(|b| (0x21..=0x7e).contains(&b));
    if ok { p.to_string() } else { default.to_string() }
}

/// Percent-encode for one query value (so a return path can never add its own parameters).
pub fn enc(v: &str) -> String {
    v.bytes()
        .map(|b| if b.is_ascii_alphanumeric() || matches!(b, b'-' | b'_' | b'.' | b'~' | b'/') { (b as char).to_string() } else { format!("%{:02X}", b) })
        .collect()
}

pub fn success_url(app_url: &str, return_to: &str) -> String {
    format!("{}/checkout/done?checkout_id={{CHECKOUT_ID}}&return_to={}", app_url.trim_end_matches('/'), enc(return_to))
}

/// An email Polar may get: one @, no spaces or controls, at most 254 characters.
pub fn email_ok(e: &str) -> Option<String> {
    let e = e.trim();
    let at = e.matches('@').count();
    if at == 1 && e.len() >= 3 && e.len() <= 254 && !e.starts_with('@') && !e.ends_with('@') && e.bytes().all(|b| (0x21..=0x7e).contains(&b)) {
        Some(e.to_string())
    } else {
        None
    }
}

/// Polar's ids (checkout, price): plain id shape only.
pub fn id_ok(s: &str) -> bool {
    !s.is_empty() && s.len() <= 80 && s.bytes().all(|b| b.is_ascii_alphanumeric() || b == b'-' || b == b'_')
}

/// Polar refuses empty metadata values: drop them (the Bun rule, kept).
pub fn metadata(pairs: &[(&str, String)]) -> Value {
    let mut m = serde_json::Map::new();
    for (k, v) in pairs {
        let v = v.trim();
        if !v.is_empty() {
            m.insert((*k).to_string(), json!(v));
        }
    }
    Value::Object(m)
}

/// What to do with a checkout the intent already has, by Polar's status.
#[derive(Debug, PartialEq)]
pub enum Existing {
    Reuse,
    Expired,
    Done,
}
pub fn existing_step(status: &str) -> Existing {
    match status {
        "open" => Existing::Reuse,
        "expired" => Existing::Expired,
        _ => Existing::Done, // confirmed, succeeded, failed: never a second checkout for this intent
    }
}

/// The price id Polar answers for the checkout (current and older answer shapes).
pub fn price_id_of(d: &Value) -> Option<String> {
    let cand = d
        .get("product_price_id")
        .and_then(|v| v.as_str())
        .or_else(|| d.get("product_price").and_then(|p| p.get("id")).and_then(|v| v.as_str()))
        .or_else(|| d.get("prices").and_then(|p| p.as_array()).and_then(|a| a.first()).and_then(|p| p.get("id")).and_then(|v| v.as_str()));
    cand.filter(|s| id_ok(s)).map(str::to_string)
}

// ---------------------------------------------------------------------------
// THE DOOR
// ---------------------------------------------------------------------------
fn answer(status: StatusCode, v: Value) -> axum::response::Response {
    (status, Json(v)).into_response()
}
fn refuse(status: StatusCode, code: &str) -> axum::response::Response {
    answer(status, json!({ "error": code }))
}

type Row = (String, Option<String>, String, Option<String>, Option<String>, Option<String>, Option<String>, i32, Option<String>, String, Option<String>, Option<String>, Option<String>, bool, Option<String>);

// ---------------------------------------------------------------------------
// WIMSE (22 Dec 2026, his word): the awam engine proves WHICH program calls with a Workload Identity
// Token and RFC 9421 signatures. 28 Dec 2026 (his word, K11.4): ENFORCE is the default: a missing or failed
// proof is 401. Only ANEXO_WIMSE=observe (an emergency switch in .env) lets such a call through, logged.
// Two-signature calls are checked by meshcheck.rs; the older one-signature proof ends one day after the
// first two-signature proof. The pcp HMAC gate stays in front, unchanged.
// ---------------------------------------------------------------------------
pub fn wimse_mode() -> &'static str {
    match std::env::var("ANEXO_WIMSE").unwrap_or_default().as_str() { "observe" => "observe", _ => "enforce" }
}
fn wimse_issuer() -> Option<ed25519_dalek::VerifyingKey> {
    let path = std::env::var("WIMSE_ISSUER_PUB").unwrap_or_else(|_| "/var/lib/anexomail/wimse/issuer.pub".into());
    let t = std::fs::read_to_string(path).ok()?;
    let b = hex::decode(t.trim()).ok()?;
    ed25519_dalek::VerifyingKey::from_bytes(&b.try_into().ok()?).ok()
}
fn wimse_claim(n: &str, exp: i64) -> bool {
    use std::sync::{Mutex, OnceLock};
    static SEEN: OnceLock<Mutex<std::collections::HashMap<String, i64>>> = OnceLock::new();
    let now = std::time::SystemTime::now().duration_since(std::time::UNIX_EPOCH).map(|d| d.as_secs() as i64).unwrap_or(0);
    let mut m = SEEN.get_or_init(|| Mutex::new(Default::default())).lock().unwrap_or_else(|e| e.into_inner());
    m.retain(|_, e| *e > now);
    if m.len() > 50_000 || m.contains_key(n) { return false; }
    m.insert(n.to_string(), exp);
    true
}
/// The probe of the awam engine: answered before any order is read, so the payment company is never called.
pub const PROBE: &[u8] = b"{\"wimse_probe\":true}";

/// Ok(way) = go on ("mesh", "token", or "unproven" in observe mode); Err(code) = refuse.
pub fn wimse_check(h: &HeaderMap, body: &[u8]) -> Result<&'static str, &'static str> {
    let mode = wimse_mode();
    let g = |k: &str| h.get(k).and_then(|v| v.to_str().ok());
    let now = std::time::SystemTime::now().duration_since(std::time::UNIX_EPOCH).map(|d| d.as_secs() as i64).unwrap_or(0);
    let r = if crate::meshcheck::is_mesh(g("signature-input")) {
        match crate::meshcheck::pinned() {
            None => Err("wimse_issuer_key_missing"),
            Some(p) => {
                let call = crate::meshcheck::Call { path: PATH, body, ctype: g("content-type").unwrap_or(""), wit: g("workload-identity-token"),
                    digest: g("content-digest"), input: g("signature-input"), signature: g("signature"), pq_key: g("x-wimse-pq-key"), profile: g(crate::wimse2_core::PROFILE_HEADER) };
                crate::meshcheck::verify(&p, &call, now, &mut wimse_claim).map(|_| "mesh")
            }
        }
    } else if !crate::meshcheck::legacy_allowed(crate::meshcheck::since(), now) {
        Err("wimse_old_form")
    } else {
        match wimse_issuer() {
            None => Err("wimse_issuer_key_missing"),
            Some(iss) => crate::wimse_core::verify_request(&iss, &[crate::wimse_core::AWAM_ENGINE], "POST", PATH, body,
                g("workload-identity-token"), g("content-digest"), g("signature-input"), g("signature"), now, &mut wimse_claim).map(|_| "token").map_err(|f| f.code()),
        }
    };
    match r {
        Ok(way) => {
            println!("wimse: checkout call proven ({}, {way})", crate::wimse_core::AWAM_ENGINE);
            if way == "mesh" { crate::meshcheck::mark("wimse-last-proven", now, way); }
            Ok(way)
        }
        Err(c) => {
            eprintln!("wimse: {mode}: {c}");
            crate::meshcheck::mark("wimse-last-refused", now, c);
            if mode == "enforce" { Err(c) } else { Ok("unproven") }
        }
    }
}

pub async fn create(State(s): State<Arc<AppState>>, headers: HeaderMap, raw: Bytes) -> impl IntoResponse {
    let way = match wimse_check(&headers, &raw) {
        Ok(way) => way,
        Err(code) => return refuse(StatusCode::UNAUTHORIZED, code),
    };
    if raw.as_ref() == PROBE {
        return answer(StatusCode::OK, json!({ "probe": "seen", "way": way, "mode": wimse_mode() }));
    }
    let b: Body = match serde_json::from_slice(&raw) {
        Ok(b) => b,
        Err(_) => return refuse(StatusCode::BAD_REQUEST, "bad_body"),
    };
    if pcp::paused(&s.pcp_dir, "checkout") {
        return refuse(StatusCode::SERVICE_UNAVAILABLE, "checkout_paused");
    }
    if s.polar_token.is_empty() {
        return refuse(StatusCode::SERVICE_UNAVAILABLE, "polar_token_missing");
    }
    if !pcp::is_uuid(&b.intent_id) {
        return refuse(StatusCode::BAD_REQUEST, "bad_intent_id");
    }
    let env = crate::activate::polar_env();
    let base = sweep::base_now();
    if !sweep::env_base_ok(&env, &base) {
        return refuse(StatusCode::SERVICE_UNAVAILABLE, "env_mismatch");
    }

    // Timing (his 20 Dec 22:46 word: measure before choosing Rust or the old route). Milliseconds only, no id or amount.
    let t0 = std::time::Instant::now();
    let mut tx = match s.db.begin().await {
        Ok(t) => t,
        Err(_) => return refuse(StatusCode::SERVICE_UNAVAILABLE, "database_unavailable"),
    };
    // One lock per intent: a double click waits here and then sees the first checkout.
    if sqlx::query("select pg_advisory_xact_lock(hashtext('intentcheckout:' || $1))").bind(&b.intent_id).execute(&mut *tx).await.is_err() {
        return refuse(StatusCode::SERVICE_UNAVAILABLE, "database_unavailable");
    }
    let row: Option<Row> = match sqlx::query_as(
        "select id::text, user_id::text, kind, plan, band, product_key, product_id, seats, amount_expected::text, coalesce(currency,'GBP'), \
                polar_checkout_id, guest_token, guest_email, coalesce(expires_at < now(), false), polar_env \
           from public.billing_intents where id = $1::uuid and state = 'open' for update",
    )
    .bind(&b.intent_id)
    .fetch_optional(&mut *tx)
    .await
    {
        Ok(r) => r,
        Err(_) => return refuse(StatusCode::SERVICE_UNAVAILABLE, "database_unavailable"),
    };
    let Some((id, user_id, kind, plan, band, product_key, product_id, seats, amount, currency, checkout_id, guest_token, guest_email, expired, intent_env)) = row else {
        return refuse(StatusCode::CONFLICT, "intent_not_open");
    };
    if expired {
        return refuse(StatusCode::CONFLICT, "intent_expired");
    }
    if intent_env.as_deref().is_some_and(|e| e != env) {
        return refuse(StatusCode::CONFLICT, "env_mismatch");
    }
    // Fail closed: the row's product must be this engine's product for the same key.
    let Some(key) = product_key.as_deref().and_then(engine_key) else {
        return refuse(StatusCode::CONFLICT, "product_mismatch");
    };
    let Some(pid) = product_id.clone().filter(|p| s.products.get(key) == Some(p)) else {
        return refuse(StatusCode::CONFLICT, "product_mismatch");
    };
    let guest = user_id.is_none();
    if guest && guest_token.as_deref().map_or(true, |t| t.len() < 8) {
        return refuse(StatusCode::CONFLICT, "intent_not_open");
    }

    // An intent that already has a checkout: never a second one while the first can still be paid.
    if let Some(cid) = checkout_id.filter(|c| id_ok(c)) {
        let got = s.http.get(format!("{base}/v1/checkouts/{cid}")).bearer_auth(&s.polar_token).timeout(std::time::Duration::from_secs(15)).send().await;
        let Ok(r) = got else { return refuse(StatusCode::BAD_GATEWAY, "polar_unreachable") };
        if !r.status().is_success() {
            return refuse(StatusCode::BAD_GATEWAY, "polar_rejected");
        }
        let d: Value = r.json().await.unwrap_or(Value::Null);
        // review fix: the answer must be about THIS checkout.
        if d.get("id").and_then(|v| v.as_str()) != Some(cid.as_str()) {
            return refuse(StatusCode::BAD_GATEWAY, "polar_rejected");
        }
        let status = d.get("status").and_then(|v| v.as_str()).unwrap_or("");
        return match existing_step(status) {
            Existing::Reuse => {
                let url = d.get("url").and_then(|v| v.as_str()).unwrap_or("");
                if !pcp::portal_url_ok(url) {
                    return refuse(StatusCode::BAD_GATEWAY, "polar_rejected");
                }
                let _ = tx.commit().await;
                answer(StatusCode::OK, json!({ "intent_id": id, "checkout_id": cid, "url": url, "reused": true }))
            }
            Existing::Expired => {
                // D2: Polar says expired -> the intent is abandoned (row kept, one chain line); the caller may open a new one.
                let _ = tx.commit().await;
                let _ = sqlx::query_scalar::<_, Value>("select public.billing_paid_abandon250($1::uuid, 'expired', true)").bind(&id).fetch_one(&s.db).await;
                refuse(StatusCode::CONFLICT, "checkout_expired")
            }
            Existing::Done => refuse(StatusCode::CONFLICT, "checkout_already_used"),
        };
    }

    let return_to = safe_return(b.return_to.as_deref(), if guest { "/auth" } else { "/app/billing" });
    let email = b.email.as_deref().and_then(email_ok).or_else(|| guest_email.as_deref().and_then(email_ok));
    let meta = metadata(&[
        ("anexomail_intent_id", id.clone()),
        ("anexomail_user_id", user_id.clone().unwrap_or_default()),
        // review fix: the visitor's claim token is a secret of this site; it is NOT sent to Polar (nothing reads it there).
        ("anexomail_guest", if guest { "yes".to_string() } else { String::new() }),
        ("seats", seats.max(1).to_string()),
        ("product_key", product_key.clone().unwrap_or_default()),
        ("kind", kind.clone()),
        ("plan", plan.clone().unwrap_or_default()),
        ("band", band.clone().unwrap_or_default()),
        ("amount_expected", amount.clone().unwrap_or_default()),
        ("currency", currency.clone()),
        ("polar_env", env.clone()),
    ]);
    let mut payload = json!({
        "products": [pid],
        "success_url": success_url(&s.app_url, &return_to),
        "metadata": meta,
    });
    if let Some(u) = user_id.as_ref() {
        payload["external_customer_id"] = json!(u);
    }
    if let Some(e) = email.as_ref() {
        payload["customer_email"] = json!(e);
    }

    let t_db = t0.elapsed().as_millis();
    let sent = s.http.post(format!("{base}/v1/checkouts/")).bearer_auth(&s.polar_token).json(&payload).timeout(std::time::Duration::from_secs(20)).send().await;
    let fail_line = |why: String| {
        let db = s.db.clone();
        let id = id.clone();
        async move {
            let _ = sqlx::query("select public.billing_sync_fail($1::uuid, $2)").bind(&id).bind(why).execute(&db).await;
        }
    };
    let r = match sent {
        Ok(r) => r,
        Err(_) => {
            drop(tx);
            fail_line("checkout_create_failed: polar_unreachable".into()).await;
            return refuse(StatusCode::BAD_GATEWAY, "polar_unreachable");
        }
    };
    let st = r.status();
    let d: Value = r.json().await.unwrap_or(Value::Null);
    let cid = d.get("id").and_then(|v| v.as_str()).unwrap_or("").to_string();
    let url = d.get("url").and_then(|v| v.as_str()).unwrap_or("").to_string();
    if !st.is_success() || !id_ok(&cid) || !pcp::portal_url_ok(&url) {
        drop(tx);
        fail_line(format!("checkout_create_failed: polar {}", st.as_u16())).await;
        tracing::warn!("intentcheckout: Polar refused or answered a bad shape ({})", st.as_u16());
        return refuse(StatusCode::BAD_GATEWAY, "polar_rejected");
    }
    let price = price_id_of(&d);
    let upd = sqlx::query(
        "update public.billing_intents set polar_checkout_id = coalesce(polar_checkout_id, $2), price_id = coalesce(price_id, $3), \
                polar_env = coalesce(polar_env, $4), updated_at = now() where id = $1::uuid",
    )
    .bind(&id)
    .bind(&cid)
    .bind(&price)
    .bind(&env)
    .execute(&mut *tx)
    .await;
    if upd.is_err() || tx.commit().await.is_err() {
        // The checkout exists at Polar but is not on the intent: P3 finds the order by the intent id in the metadata.
        return refuse(StatusCode::SERVICE_UNAVAILABLE, "database_unavailable");
    }
    eprintln!("intentcheckout timing: db_before_polar_ms={} polar_and_save_ms={} total_ms={}", t_db, t0.elapsed().as_millis() - t_db, t0.elapsed().as_millis());
    // GOLI SPEED (20 Dec 2026): the log row is written after the answer, so the person is not kept waiting for it.
    let db = s.db.clone();
    let (log_cid, log_pk, log_pid, log_uid, log_email, log_rt) = (cid.clone(), product_key.clone().unwrap_or_default(), pid.clone(), user_id.clone(), email.clone(), return_to.clone());
    let log_payload = json!({ "intent_id": id, "price_id": price, "polar_env": env });
    tokio::spawn(async move {
    let _ = sqlx::query(
        "insert into public.polar_checkout_log (checkout_id, product_key, product_id, user_id, email, return_to, payload) \
         values ($1,$2,$3,$4::uuid,$5,$6,$7) on conflict (checkout_id) do nothing",
    )
    .bind(&log_cid)
    .bind(&log_pk)
    .bind(&log_pid)
    .bind(&log_uid)
    .bind(&log_email)
    .bind(&log_rt)
    .bind(log_payload)
    .execute(&db)
    .await;
    });
    answer(StatusCode::OK, json!({ "intent_id": id, "checkout_id": cid, "url": url, "reused": false }))
}

#[cfg(test)]
mod tests {
    use super::*;
    #[test]
    fn keys_strip_the_prefix_and_refuse_odd_names() {
        assert_eq!(engine_key("POLAR_PRODUCT_PLAN_BASIC_MONTHLY"), Some("PLAN_BASIC_MONTHLY"));
        assert_eq!(engine_key("PLAN_PRO_YEARLY"), Some("PLAN_PRO_YEARLY"));
        assert_eq!(engine_key("POLAR_PRODUCT_"), None);
        assert_eq!(engine_key("plan;drop"), None);
    }
    #[test]
    fn return_paths_stay_on_this_site() {
        assert_eq!(safe_return(Some("/app/billing?x=1"), "/d"), "/app/billing?x=1");
        for bad in ["//evil.com", "/\\evil.com", "https://evil.com", "/a b", "javascript:x", "/x\u{0}y"] {
            assert_eq!(safe_return(Some(bad), "/d"), "/d", "{bad}");
        }
        assert_eq!(safe_return(None, "/auth"), "/auth");
        assert_eq!(safe_return(Some(&format!("/{}", "a".repeat(250))), "/d"), "/d");
    }
    #[test]
    fn success_url_cannot_gain_parameters() {
        let u = success_url("https://anexomail.com/", "/app?x=1&checkout_id=evil");
        assert_eq!(u, "https://anexomail.com/checkout/done?checkout_id={CHECKOUT_ID}&return_to=/app%3Fx%3D1%26checkout_id%3Devil");
        assert_eq!(u.matches("checkout_id=").count(), 1); // only our placeholder: the return text is encoded
        assert_eq!(u.matches('&').count(), 1);
    }
    #[test]
    fn email_and_ids() {
        assert_eq!(email_ok(" a@b.co "), Some("a@b.co".into()));
        for bad in ["", "a", "@b", "a@", "a@b@c", "a b@c.d", "a@\nb"] {
            assert_eq!(email_ok(bad), None, "{bad}");
        }
        assert!(id_ok("ckt_01ABC-x_y"));
        assert!(!id_ok("a/b") && !id_ok("") && !id_ok(&"a".repeat(81)));
    }
    #[test]
    fn metadata_drops_empty_values() {
        let m = metadata(&[("a", "1".into()), ("b", " ".into()), ("c", String::new())]);
        assert_eq!(m, json!({ "a": "1" }));
    }
    #[test]
    fn an_existing_checkout_is_never_doubled() {
        assert_eq!(existing_step("open"), Existing::Reuse);
        assert_eq!(existing_step("expired"), Existing::Expired);
        for s in ["confirmed", "succeeded", "failed", ""] {
            assert_eq!(existing_step(s), Existing::Done);
        }
    }
    #[test]
    fn price_id_from_every_answer_shape() {
        assert_eq!(price_id_of(&json!({ "product_price_id": "pp_1" })), Some("pp_1".into()));
        assert_eq!(price_id_of(&json!({ "product_price": { "id": "pp_2" } })), Some("pp_2".into()));
        assert_eq!(price_id_of(&json!({ "prices": [{ "id": "pp_3" }] })), Some("pp_3".into()));
        assert_eq!(price_id_of(&json!({ "product_price_id": "bad id" })), None);
        assert_eq!(price_id_of(&json!({})), None);
    }
}
