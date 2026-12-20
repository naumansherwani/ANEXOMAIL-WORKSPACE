// ============================================================================
// billx_glue — Batch C1: billing padhne/jodne wale 3 raaste, Rust PRIMARY (Tokio async; /rpc + /wt/rpc; Rule 52/56/57/59).
//   billing.state          AUTH {}                 -> {source_of_truth, entitlement, intents[20], log[20]}   (Bun GET /api/billing/state)
//   billing.stateHealth    AUTH FOUNDER {}         -> {health, gaps[50], alerts[50]}                          (Bun GET /api/billing/state-health)
//   billing.settle         AUTH {checkout_id}      -> {settled, state, verifying}  READ ONLY (B1, Bun POST /api/billing/settle)
//   billing.claimGuest     AUTH {guest_token}      -> {intent_id, claimed}                                    (Bun POST /api/billing/claim-guest)
//   billing.intent         AUTH {product_key, return_to?} -> {intent_id, checkout_id, url, reused}  (B3, Bun POST /api/billing/intent)
// LOOPHOLE FIX: Bun ka state-health har login wale ko poori company ke truth-gaps aur payment alerts dikhata tha;
// Rust mein sirf founder_accounts. Polar ko yahan koi call nahi. Paisa banane wale raaste (intent/change-plan/guest-intent/sync) C2.
// ============================================================================

use crate::billx_core as c;
use axum::{http::StatusCode, response::IntoResponse};
use serde_json::{json, Value};

type Resp = axum::response::Response;

pub fn owns(proc: &str) -> bool {
    c::owns_name(proc)
}

fn fail(s: StatusCode, code: &str, msg: &str) -> Resp {
    crate::err(s, code, msg).into_response()
}

fn enc(v: &str) -> String {
    v.bytes()
        .map(|b| if b.is_ascii_alphanumeric() || matches!(b, b'-' | b'_' | b'.' | b'~') { (b as char).to_string() } else { format!("%{:02X}", b) })
        .collect()
}

fn first(v: &Result<Value, String>) -> Option<Value> {
    v.as_ref().ok().and_then(|r| r.as_array().and_then(|a| a.first().cloned()))
}

fn rows(v: Result<Value, String>) -> Value {
    match v {
        Ok(x) if x.is_array() => x,
        _ => json!([]),
    }
}

pub async fn dispatch(proc: &str, token: &str, input: &Value) -> Resp {
    let (uid, email) = match crate::auth_user(token).await {
        Some(v) => v,
        None => return fail(StatusCode::UNAUTHORIZED, "unauthorized", "unauthorized"),
    };
    let u = enc(&uid);
    match proc {
        "billing.state" => {
            let q_ent = format!("entitlement_state?select=*&user_id=eq.{u}&limit=1");
            let q_int = format!("billing_intents?select=id,kind,plan,band,seats,state,amount_expected,amount_paid,currency,paid_at,created_at,last_error&user_id=eq.{u}&order=created_at.desc&limit=20");
            let q_log = format!("billing_state_log?select=to_state,reason,source,created_at&user_id=eq.{u}&order=created_at.desc&limit=20");
            let (ent, intents, log) = tokio::join!(crate::sb_select(&q_ent), crate::sb_select(&q_int), crate::sb_select(&q_log));
            let entitlement = first(&ent).unwrap_or(json!({
                "plan": null, "seats": 0, "movein_band": null, "support_active": false, "active_until": null, "revision": 0
            }));
            crate::ok(json!({
                "source_of_truth": "supabase",
                "entitlement": entitlement,
                "intents": rows(intents),
                "log": rows(log),
            }))
            .into_response()
        }
        "billing.stateHealth" => {
            let q_f = format!("founder_accounts?select=user_id&user_id=eq.{u}&limit=1");
            let is_founder = first(&crate::sb_select(&q_f).await).is_some();
            if !c::health_allowed(is_founder) {
                return fail(StatusCode::FORBIDDEN, "founder_only", "founder only");
            }
            let q_h = "billing_state_health?select=*&limit=1".to_string();
            let q_g = "billing_truth_gaps?select=*&limit=50".to_string();
            let q_a = "payment_alerts?select=id,severity,kind,message,created_at&resolved_at=is.null&order=created_at.desc&limit=50".to_string();
            let (h, g, a) = tokio::join!(crate::sb_select(&q_h), crate::sb_select(&q_g), crate::sb_select(&q_a));
            crate::ok(json!({
                "health": first(&h).unwrap_or(Value::Null),
                "gaps": rows(g),
                "alerts": rows(a),
            }))
            .into_response()
        }
        "billing.claimGuest" => {
            let raw = input.get("guest_token").and_then(|x| x.as_str()).unwrap_or("");
            if raw.trim().is_empty() {
                return fail(StatusCode::BAD_REQUEST, "guest_token_required", "guest_token required");
            }
            let tok = match c::guest_token_ok(raw) {
                Some(t) => t,
                None => return fail(StatusCode::BAD_REQUEST, "guest_token_invalid", "guest_token invalid"),
            };
            match crate::sb_rpc("billing_guest_intent_claim", json!({ "p_token": tok, "p_user": uid })).await {
                Ok(v) => {
                    let id = match &v {
                        Value::String(s) if !s.is_empty() => Some(s.clone()),
                        Value::Array(a) => a.first().and_then(|x| x.as_str()).map(|s| s.to_string()),
                        _ => None,
                    };
                    crate::ok(json!({ "intent_id": id, "claimed": id.is_some() })).into_response()
                }
                Err(e) => fail(StatusCode::INTERNAL_SERVER_ERROR, "claim_failed", &e),
            }
        }
        "billing.settle" => {
            // B1 (20 Dec 2026): READ ONLY. No billing_intent_confirm (the old door had none of the E250 checks), no Polar call,
            // no Bun fallback. The account is switched on only by the Polar engine (P1 signed message, P3 poll) through E250.
            let cid = match c::checkout_id_ok(input.get("checkout_id").and_then(|x| x.as_str()).unwrap_or("")) {
                Some(v) => v,
                None => return fail(StatusCode::BAD_REQUEST, "checkout_id_required", "checkout_id is required"),
            };
            let q = format!("billing_intents?select=state&polar_checkout_id=eq.{}&user_id=eq.{u}&limit=1", enc(&cid));
            let row = match crate::sb_select(&q).await {
                Ok(v) => v.as_array().and_then(|a| a.first()).cloned(),
                Err(e) => return fail(StatusCode::INTERNAL_SERVER_ERROR, "db_error", &e),
            };
            let row = match row {
                Some(r) => r,
                None => return fail(StatusCode::NOT_FOUND, "intent_not_found", "No such checkout for this account"),
            };
            let state = row.get("state").and_then(|x| x.as_str()).unwrap_or("").to_string();
            let (settled, verifying) = c::settle_view(&state);
            crate::ok(json!({ "settled": settled, "state": state, "verifying": verifying })).into_response()
        }
        "billing.intent" => {
            // B3 (20 Dec 2026, row 10 P7 AW-MIGRATE): the intent row FIRST (price book checked in SQL), then the Polar engine opens
            // Polar's checkout FOR that intent (signed door). After the intent exists no answer may send the browser on to Bun.
            let key = input.get("product_key").and_then(|x| x.as_str()).unwrap_or("");
            let prod = match c::product(key) {
                Some(p) => p,
                None => return fail(StatusCode::BAD_REQUEST, "product_required", "Please choose a plan."),
            };
            let return_to = input.get("return_to").and_then(|x| x.as_str()).map(str::to_string);
            // Two tries at most: an intent whose old checkout expired is abandoned by the engine (D2) and opened afresh once.
            for attempt in 0..2 {
                let opened = crate::sb_rpc("billing_intent_open", json!({
                    "p_user": uid, "p_kind": prod.kind, "p_plan": prod.plan, "p_band": prod.band,
                    "p_product_key": prod.key, "p_product_id": prod.product_id, "p_seats": 1,
                    "p_amount": prod.amount_gbp, "p_currency": "GBP", "p_billing_cycle": prod.cycle,
                })).await;
                let intent_id = match opened {
                    Ok(v) => v.as_str().map(str::to_string).or_else(|| v.as_array().and_then(|a| a.first()).and_then(|x| x.as_str()).map(str::to_string)).unwrap_or_default(),
                    Err(e) if e.contains("price_book_mismatch") => return fail(StatusCode::UNPROCESSABLE_ENTITY, "product_mismatch", "This plan cannot be bought right now. Please contact resolved@anexomail.com."),
                    Err(_) => return fail(StatusCode::INTERNAL_SERVER_ERROR, "checkout_unavailable", "Checkout is not available right now. Please try again later."),
                };
                if !is_uuid(&intent_id) {
                    return fail(StatusCode::INTERNAL_SERVER_ERROR, "checkout_unavailable", "Checkout is not available right now. Please try again later.");
                }
                match engine_checkout(&intent_id, return_to.as_deref(), Some(&email)).await {
                    Ok(v) => return crate::ok(v).into_response(),
                    Err((_, "checkout_expired", _)) if attempt == 0 => continue,
                    Err((st, code, msg)) => return fail(StatusCode::from_u16(c::never_fallback(st)).unwrap_or(StatusCode::INTERNAL_SERVER_ERROR), code, msg),
                }
            }
            fail(StatusCode::CONFLICT, "checkout_expired", "This checkout has expired. Please choose your plan again.")
        }
        _ => fail(StatusCode::NOT_FOUND, "unknown_proc", "unknown proc"),
    }
}

// ---------------------------------------------------------------------------
// B3 + B4: the one signed call to the Polar engine (same canonical text and key as b6 / pcp.rs).
// ---------------------------------------------------------------------------
static CTR: std::sync::atomic::AtomicU64 = std::sync::atomic::AtomicU64::new(1);

pub(crate) fn is_uuid(s: &str) -> bool {
    let b = s.as_bytes();
    b.len() == 36 && b.iter().enumerate().all(|(i, ch)| if matches!(i, 8 | 13 | 18 | 23) { *ch == b'-' } else { ch.is_ascii_hexdigit() })
}

fn pcp_key() -> Vec<u8> {
    let path = std::env::var("PCP_KEY_FILE").unwrap_or_else(|_| "/etc/anexomail/pcp.key".into());
    if let Ok(s) = std::fs::read_to_string(&path) {
        let t = s.trim();
        if !t.is_empty() {
            return t.as_bytes().to_vec();
        }
    }
    crate::env_var("PCP_KEY").trim().as_bytes().to_vec()
}

fn engine_url() -> String {
    let u = crate::env_var("POLAR_ENGINE_URL");
    let u = if u.trim().is_empty() { "http://127.0.0.1:3400".to_string() } else { u };
    u.trim_end_matches('/').to_string()
}

const UNAVAILABLE: (u16, &str, &str) = (500, "checkout_unavailable", "Checkout is not available right now. Please try again later.");

/// Ask the Polar engine to open (or give back) Polar's checkout for ONE intent. Err = (status, code, plain words), never a fallback status.
pub(crate) async fn engine_checkout(intent_id: &str, return_to: Option<&str>, email: Option<&str>) -> Result<Value, (u16, &'static str, &'static str)> {
    use hmac::{Hmac, Mac};
    use sha2::{Digest, Sha256};
    let key = pcp_key();
    if key.len() < 32 {
        return Err(UNAVAILABLE);
    }
    let body = json!({ "intent_id": intent_id, "return_to": return_to, "email": email }).to_string();
    let now = std::time::SystemTime::now().duration_since(std::time::UNIX_EPOCH).unwrap_or_default();
    let ts = now.as_secs() as i64;
    let nonce = c::nonce(now.as_nanos(), CTR.fetch_add(1, std::sync::atomic::Ordering::Relaxed));
    let canon = c::canonical("POST", c::INTENT_PATH, ts, &nonce, &c::hex(&Sha256::digest(body.as_bytes())));
    let Ok(mut mac) = Hmac::<Sha256>::new_from_slice(&key) else { return Err(UNAVAILABLE) };
    mac.update(canon.as_bytes());
    let sig = c::hex(&mac.finalize().into_bytes());
    let sent = crate::http()
        .post(format!("{}{}", engine_url(), c::INTENT_PATH))
        .header("content-type", "application/json")
        .header("x-pcp-ts", ts.to_string())
        .header("x-pcp-nonce", &nonce)
        .header("x-pcp-sig", sig)
        .body(body)
        .timeout(std::time::Duration::from_secs(45))
        .send()
        .await;
    let Ok(resp) = sent else { return Err(UNAVAILABLE) };
    let status = resp.status().as_u16();
    let j: Value = resp.json().await.unwrap_or(Value::Null);
    if status == 200 {
        let url = j.get("url").and_then(|v| v.as_str()).unwrap_or("");
        let cid = j.get("checkout_id").and_then(|v| v.as_str()).unwrap_or("");
        if !c::checkout_url_ok(url) || c::checkout_id_ok(cid).is_none() {
            return Err(UNAVAILABLE);
        }
        return Ok(json!({
            "intent_id": intent_id, "checkout_id": cid, "url": url,
            "reused": j.get("reused").and_then(|v| v.as_bool()).unwrap_or(false),
        }));
    }
    let code = j.get("error").and_then(|v| v.as_str()).unwrap_or("");
    Err(c::engine_refusal(code))
}
